# Suíte Windows: PSScriptAnalyzer (opcional localmente) + testes Pester em tests/windows.
# Roda no Windows e também com pwsh no Linux; os testes usam dublês e não acessam hardware.
[CmdletBinding()]
param([string]$ResultPath = '')
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$requiredPester = [version]'6.2.0'
$previous = $env:ONS_LINT_OPTIONAL
try { $env:ONS_LINT_OPTIONAL = '1'; & (Join-Path $PSScriptRoot 'lint-windows.ps1') } finally { $env:ONS_LINT_OPTIONAL = $previous }
$pester = Get-Module -ListAvailable Pester | Where-Object Version -EQ $requiredPester | Select-Object -First 1
if (-not $pester) {
  throw "Pester $requiredPester não instalado (Install-PSResource Pester -Version $requiredPester -Scope CurrentUser)."
}
Import-Module $pester -Force
$configuration = New-PesterConfiguration
$configuration.Run.Path = Join-Path $PSScriptRoot 'windows'
$configuration.Run.PassThru = $true
$configuration.Output.Verbosity = 'Normal'
if ($ResultPath) {
  $configuration.TestResult.Enabled = $true
  $configuration.TestResult.OutputFormat = 'JUnitXml'
  $configuration.TestResult.OutputPath = $ResultPath
}
$result = Invoke-Pester -Configuration $configuration
if ($result.FailedCount -gt 0 -or $result.Result -ne 'Passed') {
  throw "Pester: $($result.FailedCount) teste(s) falharam de $($result.TotalCount)."
}
Write-Host "OK: bateria de testes PowerShell ($($result.PassedCount) testes Pester). Homologação física ainda é separada." -ForegroundColor Green
