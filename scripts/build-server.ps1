# Builds the server file set for the DatHost server (which cannot run a pre-start updater):
# exports/server/ (mods, config, kubejs, defaultconfigs, server.properties) and exports/server.zip.
# DatHost installs NeoForge itself; world, logs and NeoForge libraries are not part of the set.
# -PackUrl: defaults to a local `packwiz serve`; pass the public GitHub URL to build from it.
param([string]$PackUrl = '')

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

$repo = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'modpack-lib.ps1')
$exports = Join-Path $repo 'exports'
$out = Join-Path $exports 'server'
$cache = Join-Path $repo '.run\cache'
New-Item -ItemType Directory -Force -Path $exports, $cache | Out-Null

$serve = $null
try {
    if (-not $PackUrl) {
        Push-Location $repo; & packwiz refresh | Out-Null; Pop-Location
        $serve = Start-Process packwiz -ArgumentList 'serve' -WorkingDirectory $repo -PassThru -NoNewWindow `
            -RedirectStandardOutput (Join-Path $exports 'packwiz-serve.log') -RedirectStandardError (Join-Path $exports 'packwiz-serve.err.log')
        $PackUrl = 'http://localhost:8080/pack.toml'
        $deadline = (Get-Date).AddSeconds(30)
        while ($true) {
            try { Invoke-WebRequest -Uri $PackUrl -UseBasicParsing | Out-Null; break } catch {
                if ((Get-Date) -gt $deadline) { throw "packwiz serve did not answer" }; Start-Sleep -Milliseconds 500
            }
        }
    }
    $bootstrap = Join-Path $cache 'packwiz-installer-bootstrap.jar'
    if (-not (Test-Path $bootstrap)) {
        Invoke-WebRequest -UseBasicParsing -OutFile $bootstrap -Uri 'https://github.com/packwiz/packwiz-installer-bootstrap/releases/latest/download/packwiz-installer-bootstrap.jar'
    }

    Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Force -Path $out | Out-Null
    Push-Location $out
    & java -jar $bootstrap -g -s server $PackUrl | Out-File (Join-Path $exports 'build-server.log')
    $code = $LASTEXITCODE
    Pop-Location
    if ($code -ne 0) { throw "packwiz-installer failed (see exports/build-server.log)" }
    Remove-Item (Join-Path $out 'packwiz-installer.jar'), (Join-Path $out 'packwiz.json') -ErrorAction SilentlyContinue

    Copy-Item (Join-Path $repo 'server/server.properties') (Join-Path $out 'server.properties')
    # The shared server CPU also runs the game tick: cap Distant Horizons' worker threads there.
    $dhConfig = Join-Path $out 'config/DistantHorizons.toml'
    if ((Get-Content $dhConfig -Raw) -match '\[common\.multiThreading\]') { throw 'DistantHorizons.toml already has [common.multiThreading]: set numberOfThreads there' }
    Add-Content $dhConfig "`n[common.multiThreading]`n`tnumberOfThreads = 4" -Encoding utf8

    # Self-check: the set must carry the whole server mod list and no client-only mods.
    $ids = Get-ModIds (Join-Path $out 'mods')
    $fails = @(Test-ModSet $ids (Join-Path $repo 'tests/expected-mods.txt') (Join-Path $repo 'tests/client-only-mods.txt'))
    if (-not (Test-Path (Join-Path $out 'kubejs/server_scripts'))) { $fails += 'kubejs/server_scripts missing' }
    if ($fails.Count) { $fails | ForEach-Object { Write-Host "FAIL: $_" }; exit 1 }

    $zip = Join-Path $exports 'server.zip'
    New-Zip $out $zip
    $mb = [math]::Round((Get-Item $zip).Length / 1MB, 1)
    Write-Host "PASS: server set built ($($ids.Count) mod ids, $mb MB) -> exports/server, exports/server.zip"
} finally {
    if ($serve -and -not $serve.HasExited) { Stop-Process -Id $serve.Id -Force }
}
