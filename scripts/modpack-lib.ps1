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
            # Only modIds of the mods themselves: [[mods]] tables or an inline `mods = [ {...} ]`
            # array. Dependency tables also contain modId keys, but reference other mods.
            $inMods = $false; $inArray = $false
            foreach ($line in $toml -split "`r?`n") {
                $t = $line.Trim()
                if (-not $inArray -and $t.StartsWith('[')) { $inMods = $t -match '^\[\[\s*mods\s*\]\]'; continue }
                if ($t -match '^mods\s*=\s*\[') { $inArray = $true }
                if ($inMods -or $inArray) {
                    foreach ($m in [regex]::Matches($t, 'modId\s*=\s*["'']([^"'']+)["'']')) {
                        [void]$ids.Add($m.Groups[1].Value.ToLowerInvariant())
                    }
                }
                if ($inArray -and $t -match '\]\s*$' -and $t -notmatch '^mods\s*=\s*\[\s*$') { $inArray = $false }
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
