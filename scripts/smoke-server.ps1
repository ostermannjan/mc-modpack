# Server smoke test: installs the server side of the pack into .run/server from a local
# `packwiz serve`, boots a fresh world with -Xmx12G, runs tests/server-checks.txt and
# verifies the installed mod set. Exit code 0 = all checks passed.
param(
    [switch]$KeepRunning,
    [int]$TimeoutSec = 900,
    [string]$ChecksFile = 'tests/server-checks.txt'
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

$repo = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'modpack-lib.ps1')

$run = Join-Path $repo '.run'
$cache = Join-Path $run 'cache'
$serverDir = Join-Path $run 'server'
$logFile = Join-Path $run 'server-smoke.log'
$packUrl = 'http://localhost:8080/pack.toml'
New-Item -ItemType Directory -Force -Path $cache, $serverDir | Out-Null

$script:failed = $false
function Report([bool]$ok, [string]$msg) {
    if ($ok) { Write-Host "PASS: $msg" } else { Write-Host "FAIL: $msg"; $script:failed = $true }
}

function Get-CachedFile([string]$Url, [string]$Name) {
    $path = Join-Path $cache $Name
    if (-not (Test-Path $path)) { Invoke-WebRequest -Uri $Url -OutFile $path -UseBasicParsing }
    $path
}

$neoVersion = ([regex]::Match((Get-Content (Join-Path $repo 'pack.toml') -Raw), 'neoforge\s*=\s*"([^"]+)"')).Groups[1].Value
$winArgs = "libraries/net/neoforged/neoforge/$neoVersion/win_args.txt"

# ponytail: kills any stale packwiz from an aborted run; fine on a dev box, not on shared machines
Get-Process packwiz -ErrorAction SilentlyContinue | Stop-Process -Force
Push-Location $repo
& packwiz refresh | Out-Null
Pop-Location
$serve = Start-Process packwiz -ArgumentList 'serve' -WorkingDirectory $repo -PassThru -NoNewWindow `
    -RedirectStandardOutput (Join-Path $run 'packwiz-serve.log') -RedirectStandardError (Join-Path $run 'packwiz-serve.err.log')
$server = $null
try {
    $deadline = (Get-Date).AddSeconds(30)
    while ($true) {
        try { Invoke-WebRequest -Uri $packUrl -UseBasicParsing | Out-Null; break } catch {
            if ((Get-Date) -gt $deadline) { throw "packwiz serve did not answer at $packUrl" }
            Start-Sleep -Milliseconds 500
        }
    }

    $bootstrap = Get-CachedFile 'https://github.com/packwiz/packwiz-installer-bootstrap/releases/latest/download/packwiz-installer-bootstrap.jar' 'packwiz-installer-bootstrap.jar'
    if (-not (Test-Path (Join-Path $serverDir $winArgs))) {
        $installer = Get-CachedFile "https://maven.neoforged.net/releases/net/neoforged/neoforge/$neoVersion/neoforge-$neoVersion-installer.jar" "neoforge-$neoVersion-installer.jar"
        # Run from the cache dir: the installer drops its own .log in the working directory.
        Push-Location $cache
        & java -jar $installer --installServer $serverDir | Out-File (Join-Path $run 'neoforge-install.log')
        $neoExit = $LASTEXITCODE
        Pop-Location
        if ($neoExit -ne 0) { throw "NeoForge installer failed (see .run/neoforge-install.log)" }
    }

    Push-Location $serverDir
    & java -jar $bootstrap -g -s server $packUrl | Out-File (Join-Path $run 'packwiz-install.log')
    $installExit = $LASTEXITCODE
    Pop-Location
    if ($installExit -ne 0) { throw "packwiz-installer failed (see .run/packwiz-install.log)" }

    Set-Content (Join-Path $serverDir 'eula.txt') 'eula=true' -Encoding ascii
    Copy-Item (Join-Path $repo 'server/server.properties') (Join-Path $serverDir 'server.properties') -Force
    # Production template plus a fixed seed, so locate checks are reproducible.
    Add-Content (Join-Path $serverDir 'server.properties') @('level-seed=1234567890', 'white-list=false', 'enforce-whitelist=false') -Encoding ascii
    Set-Content (Join-Path $serverDir 'user_jvm_args.txt') '-Xmx12G' -Encoding ascii
    Remove-Item (Join-Path $serverDir 'world') -Recurse -Force -ErrorAction SilentlyContinue

    # Start the server with stdin for commands; stdout/stderr go to a synchronized list and the log file.
    $lines = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
    $writer = New-Object System.IO.StreamWriter($logFile, $false, [System.Text.Encoding]::UTF8)
    $writer.AutoFlush = $true
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'java'
    $psi.Arguments = "@user_jvm_args.txt @$winArgs nogui"
    $psi.WorkingDirectory = $serverDir
    $psi.UseShellExecute = $false
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    # Java's NIO selector binds an AF_UNIX socket in TEMP; long TEMP paths exceed the
    # socket path limit ("Unable to establish loopback connection"). Use a short one.
    $tmp = Join-Path $run 'tmp'
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    $psi.EnvironmentVariables['TEMP'] = $tmp
    $psi.EnvironmentVariables['TMP'] = $tmp
    $server = New-Object System.Diagnostics.Process
    $server.StartInfo = $psi
    $sink = @{ Lines = $lines; Writer = $writer }
    $onLine = { if ($null -ne $EventArgs.Data) { [void]$Event.MessageData.Lines.Add($EventArgs.Data); $Event.MessageData.Writer.WriteLine($EventArgs.Data) } }
    Register-ObjectEvent -InputObject $server -EventName OutputDataReceived -MessageData $sink -Action $onLine | Out-Null
    Register-ObjectEvent -InputObject $server -EventName ErrorDataReceived -MessageData $sink -Action $onLine | Out-Null
    [void]$server.Start()
    $server.BeginOutputReadLine()
    $server.BeginErrorReadLine()
    # .NET Framework writes a BOM to stdin at Process.Start when the console encoding is UTF-8.
    # Send an empty line first so the BOM lands in a throwaway line, not in the first check.
    $stdin = New-Object System.IO.StreamWriter($server.StandardInput.BaseStream, (New-Object System.Text.UTF8Encoding $false))
    $stdin.AutoFlush = $true
    $stdin.WriteLine('')

    function Wait-ForLine([string]$Needle, [int]$FromIndex, [int]$Seconds) {
        $until = (Get-Date).AddSeconds($Seconds)
        while ((Get-Date) -lt $until) {
            for ($i = $FromIndex; $i -lt $lines.Count; $i++) { if ($lines[$i].Contains($Needle)) { return $true } }
            if ($server.HasExited) { return $false }
            Start-Sleep -Milliseconds 500
        }
        $false
    }

    $booted = Wait-ForLine 'Done (' 0 $TimeoutSec
    Report $booted "server reached 'Done (' within $TimeoutSec s"

    if ($booted) {
        foreach ($check in Read-Lines (Join-Path $repo $ChecksFile)) {
            $parts = $check -split ' => ', 2
            $target = $parts[0].Trim(); $expected = $parts[1].Trim()
            # Optional per-check timeout suffix: `... => <expected> @<seconds>` (default 60).
            $wait = 60
            $m = [regex]::Match($expected, '\s@(\d+)$')
            if ($m.Success) { $wait = [int]$m.Groups[1].Value; $expected = $expected.Substring(0, $m.Index).Trim() }
            if ($target.StartsWith('@file ')) {
                $path = Join-Path $serverDir $target.Substring(6).Trim()
                # `=> !text` asserts the file does NOT contain text.
                $negate = $expected.StartsWith('!')
                $text = if ($negate) { $expected.Substring(1) } else { $expected }
                $ok = (Test-Path $path) -and ((Get-Content $path -Raw).Contains($text) -ne $negate)
                Report $ok "$target $(if ($negate) { 'lacks' } else { 'contains' }) '$text'"
            } else {
                $from = $lines.Count
                $stdin.WriteLine($target)
                Report (Wait-ForLine $expected $from $wait) "'$target' printed '$expected'"
            }
        }
    }

    $installed = Get-ModIds (Join-Path $serverDir 'mods')
    $modFailures = @(Test-ModSet $installed (Join-Path $repo 'tests/expected-mods.txt') (Join-Path $repo 'tests/forbidden-mods.txt'))
    foreach ($f in $modFailures) { Report $false $f }
    if ($modFailures.Count -eq 0) { Report $true "mod set ($($installed.Count) mod ids installed)" }

    $clientOnly = @(Test-ModSet $installed $null (Join-Path $repo 'tests/client-only-mods.txt'))
    foreach ($f in $clientOnly) { Report $false "client-only check: $f" }
    if ($clientOnly.Count -eq 0) { Report $true 'no client-only mods on the server' }

    if ($KeepRunning -and -not $server.HasExited) {
        # Create .run/stop (e.g. from smoke-client.ps1) to shut the server down cleanly.
        $stopFile = Join-Path $run 'stop'
        Remove-Item $stopFile -ErrorAction SilentlyContinue
        Write-Host "Server running (KeepRunning). Create .run/stop to shut it down."
        while (-not $server.HasExited) {
            if (Test-Path $stopFile) { Remove-Item $stopFile; $stdin.WriteLine('stop') }
            Start-Sleep -Seconds 1
        }
    } elseif (-not $server.HasExited) {
        $stdin.WriteLine('stop')
        if (-not $server.WaitForExit(120000)) { $server.Kill() }
    }
} catch {
    Report $false $_.Exception.Message
} finally {
    if ($server -and -not $server.HasExited) { $server.Kill() }
    Get-EventSubscriber | Unregister-Event
    if ($writer) { $writer.Dispose() }
    if ($serve -and -not $serve.HasExited) { Stop-Process -Id $serve.Id -Force }
}

if ($script:failed) { exit 1 }
exit 0
