# Shared helpers for the smoke test scripts. Dot-source this file.

Add-Type -AssemblyName System.IO.Compression.FileSystem

function Read-Lines([string]$Path) {
    if (-not $Path -or -not (Test-Path $Path)) { return @() }
    @(Get-Content $Path | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') })
}

function Get-ModIds([string]$ModsDir) {
    $ids = New-Object System.Collections.Generic.HashSet[string]
    foreach ($jar in Get-ChildItem -Path $ModsDir -Filter *.jar -ErrorAction SilentlyContinue) {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($jar.FullName)
        try {
            $entry = $zip.GetEntry('META-INF/neoforge.mods.toml')
            if (-not $entry) { continue }
            $reader = New-Object System.IO.StreamReader($entry.Open())
            try { $toml = $reader.ReadToEnd() } finally { $reader.Dispose() }
            # Only modId keys inside [[mods]] tables; dependency tables reference other mods.
            $inMods = $false
            foreach ($line in $toml -split "`r?`n") {
                $t = $line.Trim()
                if ($t.StartsWith('[')) { $inMods = $t -match '^\[\[\s*mods\s*\]\]'; continue }
                $m = [regex]::Match($t, '^modId\s*=\s*["'']([^"'']+)["'']')
                if ($inMods -and $m.Success) { [void]$ids.Add($m.Groups[1].Value.ToLowerInvariant()) }
            }
        } finally { $zip.Dispose() }
    }
    @($ids)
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
