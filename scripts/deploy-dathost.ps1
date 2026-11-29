# Syncs exports/server (from build-server.ps1) to the DatHost server over FTPS.
# Run it yourself; it asks for the FTP password (DatHost panel -> Files -> FTP details) and
# keeps it only in a temporary netrc file that is deleted afterwards.
#   powershell -ExecutionPolicy Bypass -File scripts/deploy-dathost.ps1 -FtpHost <host> -FtpUser <user> [-FtpPort 21] [-DryRun]
# Stop the server in the DatHost panel before deploying, start it afterwards.
# Safe to re-run: an interrupted deploy is repaired by the next one.
param(
    [Parameter(Mandatory = $true)][string]$FtpHost,
    [Parameter(Mandatory = $true)][string]$FtpUser,
    [int]$FtpPort = 21,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'modpack-lib.ps1')
$bundle = (Resolve-Path (Join-Path $repo 'exports\server') -ErrorAction SilentlyContinue).Path
if (-not $bundle -or -not (Test-Path (Join-Path $bundle 'mods'))) { throw 'exports/server missing: run scripts/build-server.ps1 first' }

$secure = Read-Host "FTP password for $FtpUser@$FtpHost" -AsSecureString
$plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("dathost-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
$netrc = Join-Path $tmp 'netrc'
Set-Content $netrc "machine $FtpHost login $FtpUser password $plain" -Encoding ascii
$plain = $null
$base = "ftp://${FtpHost}:$FtpPort"
# --ssl-reqd: never fall back to plain FTP, which would send the password in clear text.
# --globoff: jar names such as "[neoforge]ctov-....jar" are not curl glob patterns.
$curlArgs = @('--silent', '--show-error', '--globoff', '--ssl-reqd', '--netrc-file', $netrc)
# Lists every non-jar file the last deploy uploaded, so files that left the pack can be removed
# without touching files the server created itself.
$manifestName = '.modpack-deploy.txt'
# Network keys DatHost manages in the live server.properties; the deploy keeps them.
$panelKeys = '^(server-ip|server-port|query\.port|enable-query|enable-rcon|rcon\.port|rcon\.password)='

function Invoke-Ftp([string[]]$More) {
    $output = & curl.exe @curlArgs @More
    if ($LASTEXITCODE -ne 0) { throw "curl failed ($LASTEXITCODE): $($More -join ' ')" }
    $output
}
function Get-FtpUrl([string]$Rel) { "$base/" + ((($Rel -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/') }
# Downloads a remote file into $tmp; $null when it does not exist.
function Get-FtpFile([string]$Rel) {
    $ErrorActionPreference = 'Continue'
    $dest = Join-Path $tmp ([guid]::NewGuid())
    & curl.exe @curlArgs -o $dest (Get-FtpUrl $Rel) 2>$null
    if ($LASTEXITCODE -eq 0 -and (Test-Path $dest)) { $dest } else { $null }
}

try {
    # Mods: mirror the folder (remove jars that left the pack, upload new versions).
    $local = @(Get-ChildItem (Join-Path $bundle 'mods') -File | ForEach-Object { $_.Name })
    $listing = @(try { Invoke-Ftp @('--list-only', "$base/mods/") } catch { Write-Host 'mods/ not on the server yet: uploading all jars'; @() })
    $remote = @($listing | Where-Object { $_ -like '*.jar' })
    $plan = Get-DeployPlan $local $remote
    # Same name, different size: an interrupted upload left a truncated jar there.
    $same = @($local | Where-Object { $remote -contains $_ })
    Write-Host "mods: checking the size of $($same.Count) jars already on the server"
    foreach ($name in $same) {
        $head = (Invoke-Ftp @('--head', (Get-FtpUrl "mods/$name"))) -join "`n"
        $size = [regex]::Match($head, 'Content-Length:\s*(\d+)').Groups[1].Value
        if ($size -ne [string](Get-Item -LiteralPath (Join-Path $bundle "mods\$name")).Length) { $plan.Upload += $name }
    }
    Write-Host "mods: $($plan.Upload.Count) to upload, $($plan.Delete.Count) to delete"
    foreach ($name in $plan.Delete) {
        Write-Host "  delete mods/$name"
        if (-not $DryRun) { Invoke-Ftp @('-Q', "DELE mods/$name", "$base/") | Out-Null }
    }
    foreach ($name in $plan.Upload) {
        Write-Host "  upload mods/$name"
        if (-not $DryRun) { Invoke-Ftp @('--ftp-create-dirs', '-T', (Join-Path $bundle "mods\$name"), (Get-FtpUrl "mods/$name")) | Out-Null }
    }

    # Everything else is small: upload (overwrite) all files, delete files that left the pack.
    $others = @(Get-ChildItem $bundle -Recurse -File | ForEach-Object { $_.FullName.Substring($bundle.Length + 1).Replace('\', '/') } |
        Where-Object { $_ -notlike 'mods/*' })
    $previousFile = Get-FtpFile $manifestName
    $previous = @(if ($previousFile) { Get-Content $previousFile })
    $stale = @((Get-DeployPlan $others $previous).Delete)
    Write-Host "other files: $($others.Count) to upload, $($stale.Count) to delete (config, kubejs, defaultconfigs, server.properties)"
    foreach ($rel in $stale) {
        Write-Host "  delete $rel"
        if (-not $DryRun) { try { Invoke-Ftp @('-Q', "DELE $rel", "$base/") | Out-Null } catch { Write-Host "  (already gone)" } }
    }

    $properties = Join-Path $bundle 'server.properties'
    $liveProperties = Get-FtpFile 'server.properties'
    if ($liveProperties) {
        $kept = @(Get-Content $liveProperties | Where-Object { $_ -match $panelKeys })
        Write-Host "server.properties: keeping $((@($kept | ForEach-Object { ($_ -split '=')[0] })) -join ', ') from the live server"
        $properties = Join-Path $tmp 'server.properties'
        Set-Content $properties (@(Get-Content (Join-Path $bundle 'server.properties') | Where-Object { $_ -notmatch $panelKeys }) + $kept) -Encoding ascii
    }
    if (-not $DryRun) {
        foreach ($rel in $others) {
            $source = if ($rel -eq 'server.properties') { $properties } else { Join-Path $bundle $rel }
            Invoke-Ftp @('--ftp-create-dirs', '-T', $source, (Get-FtpUrl $rel)) | Out-Null
        }
        $manifest = Join-Path $tmp 'manifest.txt'
        Set-Content $manifest $others -Encoding ascii
        Invoke-Ftp @('-T', $manifest, (Get-FtpUrl $manifestName)) | Out-Null
    }
    Write-Host ($(if ($DryRun) { 'DRY RUN: nothing changed' } else { 'PASS: deployed. Start the server in the DatHost panel.' }))
} finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
