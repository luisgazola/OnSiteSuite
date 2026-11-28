# Execute com PowerShell 7 no Windows, na pasta do OnSiteSuite.
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
# Lint opcional localmente (a CI roda o lint obrigatório em passo próprio).
$previous=$env:ONS_LINT_OPTIONAL
try { $env:ONS_LINT_OPTIONAL='1'; & (Join-Path $PSScriptRoot 'lint-windows.ps1') } finally { $env:ONS_LINT_OPTIONAL=$previous }
$tests=@('validation-windows.ps1','architecture-windows.ps1','adapters-windows.ps1','advanced-windows.ps1','terminal-windows.ps1','usb-analysis-windows.ps1')
foreach($test in $tests) {
 Write-Host "Executando $test..." -ForegroundColor Cyan
 & (Join-Path $PSScriptRoot $test)
 if (-not $?) { throw "Falha no teste $test" }
}
Write-Host 'OK: bateria de testes PowerShell. Homologação física ainda é separada.' -ForegroundColor Green
