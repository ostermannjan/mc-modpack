# Self-check for Get-DeployPlan. Run: powershell -File tests/deploy-plan.Tests.ps1
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\scripts\modpack-lib.ps1')

$plan = Get-DeployPlan @('create-6.0.10.jar', 'jei-2.jar', 'new-mod.jar') @('create-6.0.10.jar', 'jei-1.jar', 'removed.jar')
if (($plan.Delete -join ',') -ne 'jei-1.jar,removed.jar') { throw "Delete was '$($plan.Delete -join ',')'" }
if (($plan.Upload -join ',') -ne 'jei-2.jar,new-mod.jar') { throw "Upload was '$($plan.Upload -join ',')'" }

$empty = Get-DeployPlan @('a.jar') @()
if (($empty.Upload -join ',') -ne 'a.jar' -or $empty.Delete.Count -ne 0) { throw 'first deploy should upload everything and delete nothing' }

Write-Host 'PASS: deploy plan self-check'
