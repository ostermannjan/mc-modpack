# Client join test: ensures the Prism Launcher instance exists, launches it against the
# running smoke server and passes when the server log shows the player joining.
# Prerequisites: Prism started once with a Microsoft account signed in, and
# `scripts/smoke-server.ps1 -KeepRunning` running in another shell.
# -FromZip: import an exported instance zip (scripts/export-instance.ps1) instead of building one,
# e.g. -FromZip 'exports/Create Modpack.zip' -Instance create-modpack-release to test the release.
param(
    [int]$TimeoutSec = 1200,
    [string]$Instance = 'create-modpack-dev',
    [string]$FromZip = ''
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$repo = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'modpack-lib.ps1')
$run = Join-Path $repo '.run'
$serverLog = Join-Path $run 'server-smoke.log'
$packUrl = 'http://localhost:8080/pack.toml'

function Fail([string]$msg) { Write-Host "FAIL: $msg"; exit 1 }

$prism = Join-Path $env:LOCALAPPDATA 'Programs\PrismLauncher\prismlauncher.exe'
if (-not (Test-Path $prism)) { Fail "Prism Launcher not found at $prism" }
$dataDir = Join-Path $env:APPDATA 'PrismLauncher'
$accounts = Join-Path $dataDir 'accounts.json'
if (-not (Test-Path $accounts) -or -not ((Get-Content $accounts -Raw) -match '"type"\s*:\s*"MSA"')) {
    Fail 'No Microsoft account in Prism. Start Prism once and sign in first.'
}

# Wait for a freshly started smoke server to finish booting.
$bootDeadline = (Get-Date).AddSeconds(900)
while ($true) {
    $up = $false
    try { Invoke-WebRequest -Uri $packUrl -UseBasicParsing | Out-Null; $up = $true } catch {}
    if ($up -and (Test-Path $serverLog) -and ((Get-Content $serverLog -Raw) -match 'Done \(')) { break }
    if ((Get-Date) -gt $bootDeadline) { Fail 'Smoke server not running or not booted. Start scripts/smoke-server.ps1 -KeepRunning first.' }
    Start-Sleep -Seconds 5
}

$neoVersion = ([regex]::Match((Get-Content (Join-Path $repo 'pack.toml') -Raw), 'neoforge\s*=\s*"([^"]+)"')).Groups[1].Value
$instDir = Join-Path $dataDir "instances\$Instance"
$mcDir = Join-Path $instDir 'minecraft'
if (-not (Test-Path $instDir)) {
    # Build the instance outside instances/ and move it in at once: a running Prism rescans
    # on folder creation and skips a half-written instance for good.
    $buildDir = Join-Path $dataDir "build-$Instance"
    Remove-Item $buildDir -Recurse -Force -ErrorAction SilentlyContinue
    if ($FromZip) { Expand-Archive (Resolve-Path $FromZip) $buildDir; Move-Item $buildDir $instDir }
}
if (-not (Test-Path $instDir)) {
    $buildDir = Join-Path $dataDir "build-$Instance"
    New-Item -ItemType Directory -Force -Path (Join-Path $buildDir 'minecraft') | Out-Null
    Copy-Item (Join-Path $run 'cache\packwiz-installer-bootstrap.jar') (Join-Path $buildDir 'minecraft')
    $cfg = @(
        '[General]'
        'InstanceType=OneSix'
        "name=$Instance"
        'OverrideCommands=true'
        # Prism's INI format escapes quotes as \" and does not strip surrounding quotes.
        "PreLaunchCommand=\`"`$INST_JAVA\`" -jar packwiz-installer-bootstrap.jar $packUrl"
        'OverrideMemory=true'
        'MinMemAlloc=2048'
        'MaxMemAlloc=8192'
    )
    Set-Content (Join-Path $buildDir 'instance.cfg') $cfg -Encoding ascii
    $pack = @{ formatVersion = 1; components = @(
        @{ uid = 'net.minecraft'; version = '1.21.1'; important = $true },
        @{ uid = 'net.neoforged'; version = $neoVersion }
    ) }
    Set-Content (Join-Path $buildDir 'mmc-pack.json') ($pack | ConvertTo-Json -Depth 4) -Encoding ascii
    Move-Item $buildDir $instDir
    Write-Host "Created Prism instance '$Instance'"
}

$crashDir = Join-Path $mcDir 'crash-reports'
$crashesBefore = @(Get-ChildItem $crashDir -ErrorAction SilentlyContinue).Count
$logStart = @(Get-Content $serverLog).Count

# Same AF_UNIX TEMP path limit as the server (see smoke-server.ps1); Prism and the game inherit this.
$env:TEMP = Join-Path $run 'tmp'; $env:TMP = $env:TEMP
New-Item -ItemType Directory -Force -Path $env:TEMP | Out-Null
& $prism --launch $Instance --server 127.0.0.1:25565

$deadline = (Get-Date).AddSeconds($TimeoutSec)
while ((Get-Date) -lt $deadline) {
    $newLines = @(Get-Content $serverLog | Select-Object -Skip $logStart)
    if ($newLines -match 'joined the game') {
        # Joining is not enough: render-side crashes (e.g. mixin conflicts) hit right after the world loads.
        Start-Sleep -Seconds 30
        $after = @(Get-Content $serverLog | Select-Object -Skip $logStart)
        if ($after -match 'lost connection') { Fail "client joined but disconnected: $(($after -match 'lost connection') | Select-Object -Last 1)" }
        if (@(Get-ChildItem $crashDir -ErrorAction SilentlyContinue).Count -gt $crashesBefore) { Fail "client joined but crashed (see $crashDir)" }
        Write-Host 'PASS: client joined the smoke server and stayed connected for 30 s'
        $serverOnly = @(Test-ModSet (Get-ModIds (Join-Path $mcDir 'mods')) $null (Join-Path $repo 'tests/server-only-mods.txt'))
        foreach ($f in $serverOnly) { Fail "server-only check: $f installed on the client" }
        Write-Host 'PASS: no server-only mods on the client'; exit 0
    }
    if (@(Get-ChildItem $crashDir -ErrorAction SilentlyContinue).Count -gt $crashesBefore) { Fail "client crashed (see $crashDir)" }
    if ($newLines -match 'lost connection') { Fail "client was disconnected: $(($newLines -match 'lost connection') | Select-Object -Last 1)" }
    Start-Sleep -Seconds 5
}
Fail "client did not join within $TimeoutSec s"
