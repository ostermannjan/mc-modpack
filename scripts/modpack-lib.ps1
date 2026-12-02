# Shared helpers for the smoke test scripts. Dot-source this file.

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

function Read-Lines([string]$Path) {
    if (-not $Path -or -not (Test-Path $Path)) { return @() }
    @(Get-Content $Path | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') })
}

# Adds the modIds declared by one jar (and the jars bundled inside it) to $Ids.
function Add-ZipModIds([System.IO.Compression.ZipArchive]$Zip, $Ids) {
    $entry = $Zip.GetEntry('META-INF/neoforge.mods.toml')
    if ($entry) {
        $reader = New-Object System.IO.StreamReader($entry.Open())
        try { $toml = $reader.ReadToEnd() } finally { $reader.Dispose() }
        # Only modIds of the mods themselves: [[mods]] tables or an inline `mods = [ {...} ]`
        # array. Dependency tables also contain modId keys, but reference other mods.
        $inMods = $false; $inArray = $false
        foreach ($line in $toml -split "`r?`n") {
            $t = $line.Trim()
            if (-not $inArray -and $t.StartsWith('[')) { $inMods = $t -match '^\[\[\s*mods\s*\]\]'; continue }
            if ($t -match '^mods\s*=\s*\[') { $inArray = $true }
            if ($inMods -or $inArray) {
                foreach ($m in [regex]::Matches($t, 'modId\s*=\s*["'']([^"'']+)["'']')) {
                    [void]$Ids.Add($m.Groups[1].Value.ToLowerInvariant())
                }
            }
            if ($inArray -and $t -match '\]\s*$' -and $t -notmatch '^mods\s*=\s*\[\s*$') { $inArray = $false }
        }
    }
    # Jar-in-jar: a forbidden or client-only mod can hide inside an allowed one.
    foreach ($nested in @($Zip.Entries | Where-Object { $_.FullName -like 'META-INF/jarjar/*.jar' })) {
        $buffer = New-Object System.IO.MemoryStream
        $source = $nested.Open()
        try { $source.CopyTo($buffer) } finally { $source.Dispose() }
        $buffer.Position = 0
        $inner = New-Object System.IO.Compression.ZipArchive($buffer, [System.IO.Compression.ZipArchiveMode]::Read)
        try { Add-ZipModIds $inner $Ids } finally { $inner.Dispose() }
    }
}

function Get-ModIds([string]$ModsDir) {
    $ids = New-Object System.Collections.Generic.HashSet[string]
    foreach ($jar in Get-ChildItem -Path $ModsDir -Filter *.jar -ErrorAction SilentlyContinue) {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($jar.FullName)
        try { Add-ZipModIds $zip $ids } finally { $zip.Dispose() }
    }
    @($ids)
}

# Deploy plan for a remote folder that should mirror a local one: remote files missing
# locally are deleted, local files missing remotely are uploaded (mod jar names carry versions).
function Get-DeployPlan([string[]]$Local, [string[]]$Remote) {
    $Local = @($Local | Where-Object { $_ }); $Remote = @($Remote | Where-Object { $_ })
    @{
        Delete = @($Remote | Where-Object { $Local -notcontains $_ } | Sort-Object)
        Upload = @($Local | Where-Object { $Remote -notcontains $_ } | Sort-Object)
    }
}

# Zips a folder's contents with '/' entry names (Compress-Archive in PowerShell 5.1 writes '\',
# which Linux/macOS unzip and Prism there treat as part of the file name).
function New-Zip([string]$Dir, [string]$Zip) {
    Remove-Item $Zip -ErrorAction SilentlyContinue
    $root = (Resolve-Path $Dir).Path.TrimEnd('\') + '\'
    $archive = [System.IO.Compression.ZipFile]::Open($Zip, 'Create')
    try {
        foreach ($file in Get-ChildItem $Dir -Recurse -File) {
            $entry = $file.FullName.Substring($root.Length).Replace('\', '/')
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $entry) | Out-Null
        }
    } finally { $archive.Dispose() }
}

# `@file` check of the smoke test: the file contains Expected. A leading `!` negates it;
# `\!` is a literal leading '!'. A missing file never passes.
function Test-FileCheck([string]$Path, [string]$Expected) {
    if (-not (Test-Path $Path)) { return $false }
    $text = $Expected -replace '^(!|\\(?=!))', ''
    (Get-Content $Path -Raw).Contains($text) -ne $Expected.StartsWith('!')
}

function Test-ModSet([string[]]$Installed, [string]$ExpectedFile, [string]$ForbiddenFile) {
    $failures = @()
    foreach ($id in Read-Lines $ExpectedFile) {
        if ($Installed -notcontains $id.ToLowerInvariant()) { $failures += "missing mod $id" }
    }
    foreach ($id in Read-Lines $ForbiddenFile) {
        if ($Installed -contains $id.ToLowerInvariant()) { $failures += "forbidden mod $id" }
    }
    $failures
}
