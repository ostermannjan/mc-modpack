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

    $ids = (@(Get-ModIds $dir) | Sort-Object) -join ','
    if ($ids -ne 'foo,qux') { throw "Get-ModIds returned '$ids', expected 'foo,qux'" }

    $fails = @(Test-ModSet @('foo') $null $null)
    if ($fails.Count -ne 0) { throw "Test-ModSet with null files should pass, got: $fails" }

    # Client-only check: a listed mod present on the server must be reported.
    $listFile = Join-Path $dir 'client-only.txt'
    Set-Content $listFile "# comment`nfoo" -Encoding ascii
    $fails = @(Test-ModSet @('foo', 'qux') $null $listFile)
    if (($fails -join ';') -ne 'forbidden mod foo') { throw "Test-ModSet forbidden check returned '$($fails -join ';')'" }

    Write-Host 'PASS: modpack-lib self-check'
} finally {
    Remove-Item $dir -Recurse -Force
}
