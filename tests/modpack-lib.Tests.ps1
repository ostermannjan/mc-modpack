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
    $zip = [System.IO.Compression.ZipFile]::Open((Join-Path $dir 'foo.jar'), 'Create')
    $writer = New-Object System.IO.StreamWriter($zip.CreateEntry('META-INF/neoforge.mods.toml').Open())
    $writer.Write($toml); $writer.Dispose(); $zip.Dispose()

    $ids = @(Get-ModIds $dir)
    if ($ids.Count -ne 1 -or $ids[0] -ne 'foo') { throw "Get-ModIds returned '$($ids -join ',')', expected 'foo' only" }

    $fails = @(Test-ModSet @('foo') $null $null)
    if ($fails.Count -ne 0) { throw "Test-ModSet with null files should pass, got: $fails" }

    Write-Host 'PASS: modpack-lib self-check'
} finally {
    Remove-Item $dir -Recurse -Force
}
