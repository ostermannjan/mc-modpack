# Drives a copy of scripts/deploy-dathost.ps1 (plain FTP, fixed test password) against a local
# pyftpdlib server on port 2121. Needs exports/server (scripts/build-server.ps1) and pyftpdlib:
#   python -m pip install pyftpdlib
#   powershell -ExecutionPolicy Bypass -File tests/deploy-ftp.Tests.ps1 [-Python <python with pyftpdlib>]
param([string]$Python = 'python')
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$s = Join-Path ([IO.Path]::GetTempPath()) ("deploy-ftp-test-" + [guid]::NewGuid())
$root = Join-Path $s 'ftproot'
Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path (Join-Path $root 'world'), (Join-Path $root 'mods') | Out-Null
Set-Content (Join-Path $root 'server.properties') @('server-port=25599', 'motd=old') -Encoding ascii
Set-Content (Join-Path $root 'world\level.dat') 'x' -Encoding ascii
Set-Content (Join-Path $root 'mods\old-mod-1.0.jar') 'junk' -Encoding ascii

$code = Get-Content (Join-Path $repo 'scripts\deploy-dathost.ps1') -Raw
$code = $code.Replace('$secure = Read-Host "FTP password for $FtpUser@$FtpHost" -AsSecureString', '$secure = ConvertTo-SecureString ''test'' -AsPlainText -Force')
$code = $code.Replace("'--ssl-reqd', ", '').Replace('$repo = Split-Path -Parent $PSScriptRoot', "`$repo = '$repo'")
$code = $code.Replace(". (Join-Path `$PSScriptRoot 'modpack-lib.ps1')", ". '$repo\scripts\modpack-lib.ps1'")
$copy = Join-Path $s 'deploy-copy.ps1'
Set-Content $copy $code -Encoding utf8

$server = Start-Process $Python -ArgumentList "`"$(Join-Path $PSScriptRoot 'ftpserver.py')`" `"$root`"" -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 2
function Deploy([switch]$Dry) { $a = @('-ExecutionPolicy', 'Bypass', '-File', $copy, '-FtpHost', '127.0.0.1', '-FtpUser', 'test', '-FtpPort', '2121'); if ($Dry) { $a += '-DryRun' }; $out = & powershell @a; $out | Where-Object { $_ -notmatch '^\s+upload ' } | ForEach-Object { Write-Host $_ }; if ($LASTEXITCODE -ne 0) { throw "deploy failed" }; $out }
function Check($ok, $msg) { if ($ok) { Write-Host "PASS: $msg" } else { Write-Host "FAIL: $msg"; $script:fail = $true } }
$fail = $false
$bundle = Join-Path $repo 'exports\server'
try {
    Write-Host '--- dry run'
    $null = Deploy -Dry
    Check ((Get-ChildItem (Join-Path $root 'mods')).Count -eq 1) 'dry run changed nothing'
    Write-Host '--- first deploy'
    $null = Deploy
    $localMods = (Get-ChildItem (Join-Path $bundle 'mods') -File | ForEach-Object Name | Sort-Object) -join ','
    $remoteMods = (Get-ChildItem (Join-Path $root 'mods') -File | ForEach-Object Name | Sort-Object) -join ','
    Check ($localMods -eq $remoteMods) 'remote mods mirror the bundle (old jar removed)'
    $props = Get-Content (Join-Path $root 'server.properties')
    Check (($props -contains 'server-port=25599') -and ($props -contains 'white-list=true') -and -not ($props -contains 'motd=old')) 'server.properties: pack settings plus kept server-port'
    Check (Test-Path (Join-Path $root 'world\level.dat')) 'world untouched'
    Check (Test-Path (Join-Path $root 'kubejs\server_scripts\progression\gates.js')) 'kubejs uploaded'
    Check (Test-Path (Join-Path $root '.modpack-deploy.txt')) 'manifest written'

    Write-Host '--- repair deploy'
    $jar = Get-ChildItem (Join-Path $root 'mods') -File | Select-Object -First 1
    $bytes = [IO.File]::ReadAllBytes($jar.FullName); [IO.File]::WriteAllBytes($jar.FullName, $bytes[0..99])
    Set-Content (Join-Path $root 'config\stale-from-pack.toml') 'a' -Encoding ascii
    Add-Content (Join-Path $root '.modpack-deploy.txt') 'config/stale-from-pack.toml' -Encoding ascii
    Set-Content (Join-Path $root 'config\created-by-server.toml') 'b' -Encoding ascii
    $out = Deploy
    Check ((Get-Item $jar.FullName).Length -eq (Get-Item (Join-Path $bundle "mods\$($jar.Name)")).Length) 'truncated jar re-uploaded'
    Check (-not (Test-Path (Join-Path $root 'config\stale-from-pack.toml'))) 'file that left the pack deleted'
    Check (Test-Path (Join-Path $root 'config\created-by-server.toml')) 'server-created file kept'

    Write-Host '--- no-op deploy'
    $out = Deploy
    Check (($out -match 'mods: 0 to upload, 0 to delete').Count -eq 1) 'second deploy uploads no jars'
} finally {
    Stop-Process -Id $server.Id -Force
    Remove-Item $s -Recurse -Force -ErrorAction SilentlyContinue
}
if ($fail) { exit 1 }
Write-Host 'PASS: deploy FTP test'

