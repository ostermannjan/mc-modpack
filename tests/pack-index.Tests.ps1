# Checks that pack.toml and index.toml match the files (i.e. `packwiz refresh` ran and its output is
# committed). A stale hash makes packwiz-installer refuse the pack for every player and the server.
# Run: powershell -File tests/pack-index.Tests.ps1   (before every push)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
function Get-Sha256([string]$Path) { (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash.ToLowerInvariant() }

$fails = @()
$packHash = [regex]::Match((Get-Content (Join-Path $repo 'pack.toml') -Raw), '(?m)^hash\s*=\s*"([0-9a-f]+)"').Groups[1].Value
if ($packHash -ne (Get-Sha256 (Join-Path $repo 'index.toml'))) { $fails += 'pack.toml: index hash does not match index.toml' }

$entries = [regex]::Matches((Get-Content (Join-Path $repo 'index.toml') -Raw), '(?s)\[\[files\]\]\s*file\s*=\s*"([^"]+)"\s*hash\s*=\s*"([0-9a-f]+)"')
foreach ($e in $entries) {
    $path = Join-Path $repo $e.Groups[1].Value
    if (-not (Test-Path -LiteralPath $path)) { $fails += "index.toml: missing file $($e.Groups[1].Value)" }
    elseif ((Get-Sha256 $path) -ne $e.Groups[2].Value) { $fails += "index.toml: stale hash for $($e.Groups[1].Value)" }
}
if ($entries.Count -lt 100) { $fails += "index.toml: only $($entries.Count) entries parsed" }

if ($fails.Count) { $fails | ForEach-Object { Write-Host "FAIL: $_" }; exit 1 }
Write-Host "PASS: pack index matches $($entries.Count) files"
