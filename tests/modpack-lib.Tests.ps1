# Self-check for scripts/modpack-lib.ps1. Run: powershell -File tests/modpack-lib.Tests.ps1
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\scripts\modpack-lib.ps1')

$dir = Join-Path ([System.IO.Path]::GetTempPath()) ("modpack-lib-test-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $dir | Out-Null
try {
    # Fake mod jar: one [[mods]] entry plus dependency tables that also contain modId keys.
    $toml = @'
modLoader = "javafml"
[[mods]] #mandatory
modId = "foo"
version = "1.0"
[[dependencies.foo]]
modId = "bar"
type = "required"
[[dependencies.foo]]
modId='baz'
'@
    # Second fake jar uses the inline-array form (as Dungeons and Taverns does).
    $inline = @'
modLoader = 'javafml'
mods = [
	{ modId = 'qux', version = '1' },
]
[[dependencies.qux]]
modId = 'zap'
'@
    foreach ($jar in @(@('foo.jar', $toml), @('qux.jar', $inline))) {
        $zip = [System.IO.Compression.ZipFile]::Open((Join-Path $dir $jar[0]), 'Create')
        $writer = New-Object System.IO.StreamWriter($zip.CreateEntry('META-INF/neoforge.mods.toml').Open())
        $writer.Write($jar[1]); $writer.Dispose(); $zip.Dispose()
    }

    # foo.jar also bundles a mod jar-in-jar (as Aeronautics bundles Simulated).
    $innerBytes = New-Object System.IO.MemoryStream
    $inner = New-Object System.IO.Compression.ZipArchive($innerBytes, [System.IO.Compression.ZipArchiveMode]::Create, $true)
    $writer = New-Object System.IO.StreamWriter($inner.CreateEntry('META-INF/neoforge.mods.toml').Open())
    $writer.Write("[[mods]]`nmodId = `"inner`""); $writer.Dispose(); $inner.Dispose()
    $zip = [System.IO.Compression.ZipFile]::Open((Join-Path $dir 'foo.jar'), 'Update')
    $stream = $zip.CreateEntry('META-INF/jarjar/inner.jar').Open()
    $innerBytes.Position = 0; $innerBytes.CopyTo($stream); $stream.Dispose(); $zip.Dispose()

    $ids = (@(Get-ModIds $dir) | Sort-Object) -join ','
    if ($ids -ne 'foo,inner,qux') { throw "Get-ModIds returned '$ids', expected 'foo,inner,qux'" }

    $fails = @(Test-ModSet @('foo') $null $null)
    if ($fails.Count -ne 0) { throw "Test-ModSet with null files should pass, got: $fails" }

    # Client-only check: a listed mod present on the server must be reported.
    $listFile = Join-Path $dir 'client-only.txt'
    Set-Content $listFile "# comment`nfoo" -Encoding ascii
    $fails = @(Test-ModSet @('foo', 'qux') $null $listFile)
    if (($fails -join ';') -ne 'forbidden mod foo') { throw "Test-ModSet forbidden check returned '$($fails -join ';')'" }

    # New-Zip: nested entries use '/' separators.
    $zipDir = Join-Path $dir 'zipme'
    New-Item -ItemType Directory -Force -Path (Join-Path $zipDir 'minecraft') | Out-Null
    Set-Content (Join-Path $zipDir 'minecraft/a.txt') 'a' -Encoding ascii
    New-Zip $zipDir (Join-Path $dir 'out.zip')
    $zip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $dir 'out.zip'))
    $entries = ($zip.Entries | ForEach-Object { $_.FullName }) -join ','; $zip.Dispose()
    if ($entries -ne 'minecraft/a.txt') { throw "New-Zip entries were '$entries'" }

    # Test-FileCheck: contains, `!` negates, `\!` is a literal leading '!'; a missing file never passes.
    $checked = Join-Path $dir 'checked.txt'
    Set-Content $checked '!important log' -Encoding ascii
    foreach ($case in @(@('log', $true), @('ore', $false), @('!ore', $true), @('!log', $false),
            @('\!important', $true), @('\!missing', $false), @('!!important', $false), @('!!missing', $true))) {
        if ((Test-FileCheck $checked $case[0]) -ne $case[1]) { throw "Test-FileCheck '$($case[0])' should be $($case[1])" }
    }
    if (Test-FileCheck (Join-Path $dir 'absent.txt') '!log') { throw 'Test-FileCheck passed for a missing file' }

    Write-Host 'PASS: modpack-lib self-check'
} finally {
    Remove-Item $dir -Recurse -Force
}
