# Builds exports/<Name>.zip: a Prism Launcher instance that installs and updates the pack from
# the public pack URL before every launch (packwiz-installer-bootstrap as pre-launch command).
# Players import it once: Prism -> Add Instance -> Import -> the zip.
param(
    [Parameter(Mandatory = $true)][string]$PackUrl,
    [string]$Name = 'Create Modpack'
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$repo = Split-Path -Parent $PSScriptRoot
$exports = Join-Path $repo 'exports'
$cache = Join-Path $repo '.run\cache'
New-Item -ItemType Directory -Force -Path $exports, $cache | Out-Null

$neoVersion = ([regex]::Match((Get-Content (Join-Path $repo 'pack.toml') -Raw), 'neoforge\s*=\s*"([^"]+)"')).Groups[1].Value
$bootstrap = Join-Path $cache 'packwiz-installer-bootstrap.jar'
if (-not (Test-Path $bootstrap)) {
    Invoke-WebRequest -UseBasicParsing -OutFile $bootstrap -Uri 'https://github.com/packwiz/packwiz-installer-bootstrap/releases/latest/download/packwiz-installer-bootstrap.jar'
}

$stage = Join-Path $exports 'instance'
Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path (Join-Path $stage 'minecraft') | Out-Null
Copy-Item $bootstrap (Join-Path $stage 'minecraft')
# Prism's INI format escapes quotes as \" and does not strip surrounding quotes.
Set-Content (Join-Path $stage 'instance.cfg') -Encoding ascii -Value @(
    '[General]'
    'InstanceType=OneSix'
    "name=$Name"
    'OverrideCommands=true'
    "PreLaunchCommand=\`"`$INST_JAVA\`" -jar packwiz-installer-bootstrap.jar $PackUrl"
    'OverrideMemory=true'
    'MinMemAlloc=2048'
    'MaxMemAlloc=8192'
)
$pack = @{ formatVersion = 1; components = @(
    @{ uid = 'net.minecraft'; version = '1.21.1'; important = $true },
    @{ uid = 'net.neoforged'; version = $neoVersion }
) }
Set-Content (Join-Path $stage 'mmc-pack.json') ($pack | ConvertTo-Json -Depth 4) -Encoding ascii

$zip = Join-Path $exports "$Name.zip"
Remove-Item $zip -ErrorAction SilentlyContinue
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip
Write-Host "PASS: Prism instance -> $zip (pack URL $PackUrl, NeoForge $neoVersion)"
