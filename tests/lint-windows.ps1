# Análise estática do PowerShell com PSScriptAnalyzer (configuração em PSScriptAnalyzerSettings.psd1).
# Nos testes também são aceitos dublês que repetem a assinatura de cmdlets nativos.
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$module = Get-Module -ListAvailable PSScriptAnalyzer | Sort-Object Version -Descending | Select-Object -First 1
if (-not $module) {
  if ($env:ONS_LINT_OPTIONAL -eq '1') { Write-Host 'AVISO: PSScriptAnalyzer ausente; lint ignorado.'; return }
  throw 'PSScriptAnalyzer não instalado (Install-PSResource PSScriptAnalyzer -Version 1.25.0 -Scope CurrentUser).'
}
Import-Module $module
$settings = Join-Path $root 'PSScriptAnalyzerSettings.psd1'
$codeFiles = @(Get-ChildItem -Path (Join-Path $root 'src/windows') -Recurse -Filter '*.ps1') + @(Get-Item (Join-Path $root 'OnSiteSuite.ps1'))
$testFiles = @(Get-ChildItem -Path (Join-Path $root 'tests') -Recurse -Filter '*.ps1')
$findings = @($codeFiles | ForEach-Object { Invoke-ScriptAnalyzer -Path $_.FullName -Settings $settings })
# Dublês: mesma assinatura do cmdlet original (parâmetros sem uso) e substituição de cmdlets nativos.
$testSettings = Import-PowerShellDataFile $settings
$testSettings.ExcludeRules += @('PSReviewUnusedParameter', 'PSAvoidOverwritingBuiltInCmdlets')
$findings += @($testFiles | ForEach-Object { Invoke-ScriptAnalyzer -Path $_.FullName -Settings $testSettings })
if ($findings.Count -gt 0) {
  $findings | ForEach-Object {
    $relative = [IO.Path]::GetRelativePath($root, $_.ScriptPath)
    Write-Host ("{0}:{1}: [{2}] {3}" -f $relative, $_.Line, $_.RuleName, $_.Message) -ForegroundColor Red
  }
  throw "PSScriptAnalyzer: $($findings.Count) achado(s)."
}
Write-Host ("OK: PSScriptAnalyzer {0} sem achados em {1} scripts." -f $module.Version, ($codeFiles.Count + $testFiles.Count)) -ForegroundColor Green
