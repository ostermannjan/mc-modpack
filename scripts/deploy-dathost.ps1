# Syncs exports/server (from build-server.ps1) to the DatHost server over FTP.
# Run it yourself; it asks for the FTP password (DatHost panel -> Files -> FTP details) and
# keeps it only in a temporary netrc file that is deleted afterwards.
#   powershell -ExecutionPolicy Bypass -File scripts/deploy-dathost.ps1 -FtpHost <host> -FtpUser <user> [-FtpPort 21] [-DryRun]
# Stop the server in the DatHost panel before deploying, start it afterwards.
param(
    [Parameter(Mandatory = $true)][string]$FtpHost,
    [Parameter(Mandatory = $true)][string]$FtpUser,
    [int]$FtpPort = 21,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'modpack-lib.ps1')
$bundle = Join-Path $repo 'exports/server'
if (-not (Test-Path (Join-Path $bundle 'mods'))) { throw 'exports/server missing: run scripts/build-server.ps1 first' }

$secure = Read-Host "FTP password for $FtpUser@$FtpHost" -AsSecureString
$plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
$netrc = Join-Path ([IO.Path]::GetTempPath()) ("dathost-" + [guid]::NewGuid() + ".netrc")
Set-Content $netrc "machine $FtpHost login $FtpUser password $plain" -Encoding ascii
$plain = $null
$base = "ftp://${FtpHost}:$FtpPort"
$curlArgs = @('--silent', '--show-error', '--ssl', '--netrc-file', $netrc)

function Invoke-Ftp([string[]]$More) {
    $output = & curl.exe @curlArgs @More
    if ($LASTEXITCODE -ne 0) { throw "curl failed ($LASTEXITCODE): $($More -join ' ')" }
    $output
}

try {
    # Mods: mirror the folder (remove jars that left the pack, upload new versions).
    $local = @(Get-ChildItem (Join-Path $bundle 'mods') -File | ForEach-Object { $_.Name })
    $remote = @(Invoke-Ftp @('--list-only', "$base/mods/") | Where-Object { $_ -like '*.jar' })
    $plan = Get-DeployPlan $local $remote
    Write-Host "mods: $($plan.Upload.Count) to upload, $($plan.Delete.Count) to delete, $($local.Count - $plan.Upload.Count) unchanged"
    foreach ($name in $plan.Delete) {
        Write-Host "  delete mods/$name"
        if (-not $DryRun) { Invoke-Ftp @('-Q', "DELE mods/$name", "$base/") | Out-Null }
    }
    foreach ($name in $plan.Upload) {
        Write-Host "  upload mods/$name"
        if (-not $DryRun) { Invoke-Ftp @('--ftp-create-dirs', '-T', (Join-Path $bundle "mods/$name"), "$base/mods/$([uri]::EscapeDataString($name))") | Out-Null }
    }
    # Everything else is small: upload (overwrite) all files.
    $others = Get-ChildItem $bundle -Recurse -File | Where-Object { $_.FullName -notlike "*\mods\*" }
    Write-Host "other files: $($others.Count) to upload (config, kubejs, defaultconfigs, server.properties, ...)"
    foreach ($file in $others) {
        $rel = $file.FullName.Substring($bundle.Length + 1).Replace('\', '/')
        if (-not $DryRun) {
            $url = "$base/" + ((($rel -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/')
            Invoke-Ftp @('--ftp-create-dirs', '-T', $file.FullName, $url) | Out-Null
        }
    }
    Write-Host ($(if ($DryRun) { 'DRY RUN: nothing changed' } else { 'PASS: deployed. Start the server in the DatHost panel.' }))
} finally {
    Remove-Item $netrc -Force -ErrorAction SilentlyContinue
}
