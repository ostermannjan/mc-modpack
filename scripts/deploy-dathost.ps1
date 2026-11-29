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

# Single FTP commands; retried, as the server drops a TLS connection now and then.
function Invoke-Ftp([string[]]$More) {
    for ($try = 1; ; $try++) {
        $output = & curl.exe @curlArgs @More
        if ($LASTEXITCODE -eq 0) { return $output }
        if ($try -ge 3) { throw "curl failed ($LASTEXITCODE): $($More -join ' ')" }
        Write-Host "  retrying (curl exit $LASTEXITCODE)"
        Start-Sleep -Seconds 3
    }
}
function Get-FtpUrl([string]$Rel) { "$base/" + ((($Rel -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/') }
# Downloads a remote file into $tmp; $null when it does not exist.
function Get-FtpFile([string]$Rel) {
    $ErrorActionPreference = 'Continue'
    $dest = Join-Path $tmp ([guid]::NewGuid())
    & curl.exe @curlArgs -o $dest (Get-FtpUrl $Rel) 2>$null
    if ($LASTEXITCODE -eq 0 -and (Test-Path $dest)) { $dest } else { $null }
}
# Sizes of the files in a remote folder from one MLSD listing; $null when the folder is missing
# or the server cannot list it that way.
function Get-RemoteSizes([string]$Dir) {
    $ErrorActionPreference = 'Continue'
    $lines = & curl.exe @curlArgs -X MLSD "$base/$Dir/" 2>$null
    if ($LASTEXITCODE -ne 0) { return $null }
    $sizes = @{}
    foreach ($line in $lines) {
        $facts, $name = $line -split ' ', 2
        $size = [regex]::Match($facts, '(?i)(^|;)size=(\d+)')
        if ($name -and $facts -match '(?i)(^|;)type=file;' -and $size.Success) { $sizes[$name] = [long]$size.Groups[2].Value }
    }
    $sizes
}
# Uploads many files with ONE curl process, which reuses its connection: DatHost's FTP server
# drops connections after a burst of ~60 new ones, so one connection per file fails.
# Returns curl's exit code (0: every transfer succeeded).
function Send-Files([string[]]$Rels, [hashtable]$Sources) {
    $config = Join-Path $tmp ('upload-' + [guid]::NewGuid() + '.txt')
    $lines = foreach ($rel in $Rels) {
        $source = if ($Sources.ContainsKey($rel)) { $Sources[$rel] } else { Join-Path $bundle $rel }
        'upload-file = "' + $source.Replace('\', '/') + '"'
        'url = "' + (Get-FtpUrl $rel) + '"'
    }
    [IO.File]::WriteAllLines($config, [string[]]$lines)
    $ErrorActionPreference = 'Continue'
    & curl.exe @curlArgs --ftp-create-dirs --config $config | Out-Null
    $LASTEXITCODE
}
function Get-LocalSize([string]$Rel) { (Get-Item -LiteralPath (Join-Path $bundle $Rel)).Length }

try {
    # Mods: mirror the folder (remove jars that left the pack, upload new or changed jars).
    $local = @(Get-ChildItem (Join-Path $bundle 'mods') -File | ForEach-Object { $_.Name })
    $remoteSizes = Get-RemoteSizes 'mods'
    if ($null -ne $remoteSizes) {
        $remote = @($remoteSizes.Keys | Where-Object { $_ -like '*.jar' })
    } else {
        Write-Host 'mods: no size listing (folder missing or no MLSD support): comparing names only'
        $remote = @(@(try { Invoke-Ftp @('--list-only', "$base/mods/") } catch { @() }) | Where-Object { $_ -like '*.jar' })
    }
    $plan = Get-DeployPlan $local $remote
    # Same name, different size: an interrupted upload left a truncated jar there.
    if ($null -ne $remoteSizes) {
        $plan.Upload += @($local | Where-Object { $remoteSizes.ContainsKey($_) -and $remoteSizes[$_] -ne (Get-LocalSize "mods/$_") })
    }
    Write-Host "mods: $($plan.Upload.Count) to upload, $($plan.Delete.Count) to delete, $($local.Count - $plan.Upload.Count) unchanged"
    foreach ($name in $plan.Delete) {
        Write-Host "  delete mods/$name"
        if (-not $DryRun) { Invoke-Ftp @('-Q', "DELE mods/$name", "$base/") | Out-Null }
    }
    $plan.Upload | ForEach-Object { Write-Host "  upload mods/$_" }
    $pending = @($plan.Upload)
    for ($round = 1; $pending.Count -and -not $DryRun; $round++) {
        if ($round -gt 4) { throw "mods still incomplete after 4 rounds: $($pending -join ', ')" }
        if ($round -gt 1) { Write-Host "  $($pending.Count) jars incomplete, uploading them again (round $round)"; Start-Sleep -Seconds 10 }
        $code = Send-Files @($pending | ForEach-Object { "mods/$_" }) @{}
        $after = Get-RemoteSizes 'mods'
        if ($null -eq $after) { if ($code -eq 0) { $pending = @() }; continue }  # no MLSD: trust curl
        $pending = @($pending | Where-Object { $after[$_] -ne (Get-LocalSize "mods/$_") })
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

    $sources = @{}
    $liveProperties = Get-FtpFile 'server.properties'
    if ($liveProperties) {
        $kept = @(Get-Content $liveProperties | Where-Object { $_ -match $panelKeys })
        Write-Host "server.properties: keeping $((@($kept | ForEach-Object { ($_ -split '=')[0] })) -join ', ') from the live server"
        $sources['server.properties'] = Join-Path $tmp 'server.properties'
        Set-Content $sources['server.properties'] (@(Get-Content (Join-Path $bundle 'server.properties') | Where-Object { $_ -notmatch $panelKeys }) + $kept) -Encoding ascii
    }
    if (-not $DryRun) {
        for ($round = 1; ; $round++) {
            if ((Send-Files $others $sources) -eq 0) { break }
            if ($round -ge 3) { throw 'uploading config/kubejs files failed 3 times: run the deploy again' }
            Write-Host "  some files failed, uploading again (round $($round + 1))"; Start-Sleep -Seconds 10
        }
        $manifest = Join-Path $tmp 'manifest.txt'
        Set-Content $manifest $others -Encoding ascii
        Invoke-Ftp @('-T', $manifest, (Get-FtpUrl $manifestName)) | Out-Null
    }
    Write-Host ($(if ($DryRun) { 'DRY RUN: nothing changed' } else { 'PASS: deployed. Start the server in the DatHost panel.' }))
} finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
