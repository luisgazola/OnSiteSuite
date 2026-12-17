<#
.SYNOPSIS
    OnSiteSuite - Diagnóstico de Field Service para Windows (versão no arquivo VERSION).
.DESCRIPTION
    Diagnóstico local e offline com relatórios JSON/TXT/HTML. Ordem de serviço opcional.
    Arquitetura MVC + Service Layer em src/windows (ver docs/ARCHITECTURE.md).
.EXAMPLE
    .\OnSiteSuite.ps1 -ListTests
.EXAMPLE
    .\OnSiteSuite.ps1 -Tests system,cpu,memory,storage,battery,usb -Ticket CH12345
.EXAMPLE
    .\OnSiteSuite.ps1 -TestProfile notebook -Ticket CH12345 -NonInteractive
.EXAMPLE
    .\OnSiteSuite.ps1 -TestProfile notebook -CompareWith .\Reports\2026\12\16\CH12345-101500-ab12cd\relatorio.json
.EXAMPLE
    .\OnSiteSuite.ps1 -History
.PARAMETER TestProfile
    Perfil de atendimento de config/profiles.json (rapido, notebook, pdv, rede, entrega). Use -ListProfiles.
.PARAMETER CompareWith
    relatorio.json anterior para comparar antes/depois do reparo (gera comparacao.json).
.PARAMETER History
    Lista os últimos laudos da pasta de saída.
.PARAMETER OpenLast
    Abre o laudo HTML mais recente.
#>
[CmdletBinding()]
param(
 [string]$Tests = '',
 [switch]$All,
 [string]$TestProfile = '',
 [switch]$ListProfiles,
 [switch]$History,
 [switch]$OpenLast,
 [string]$CompareWith = '',
 [switch]$ListTests,
 [switch]$InfoOnly,
 [switch]$ShowInfo,
 [switch]$Online,
 [string]$Client = '',
 [string]$Ticket = '',
 [string]$Technician = '',
 [string]$Serial = '',
 [string]$Symptom = '',
 [string]$Output = '',
 [switch]$NonInteractive,
 [switch]$UsbMonitor,
 [switch]$UsbMonitorWorker,
 [ValidateSet('Auto','PowerShell','CMD')][string]$UsbTerminal = 'Auto',
 [double]$UsbInterval = 1,
 [int]$UsbSamples = 0,
 [string]$UsbBaseline = '',
 [string]$PrintQueue = '',
 [int]$PrintCount = 1,
 [string]$PrintBrand = 'Não identificado',
 [string]$PrintModel = 'Não identificado',
 [switch]$EscPosRaw,
 [switch]$CutAfterEach,
 [ValidateSet('full','partial')][string]$CutMode = 'full',
 [switch]$YesPrint,
 [switch]$YesCut
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'src/windows/Runner.ps1')
# Só os parâmetros informados seguem para o Controller; os padrões ficam em Get-OnsWindowsDefaultOptions.
$values = @{}
foreach ($entry in $PSBoundParameters.GetEnumerator()) {
  if ($entry.Key -in [System.Management.Automation.PSCmdlet]::CommonParameters) { continue }
  $values[$entry.Key] = if ($entry.Value -is [switch]) { $entry.Value.IsPresent } else { $entry.Value }
}
$options = New-OnsWindowsSessionOptions -RootPath $PSScriptRoot -Values $values
Start-OnsWindows -Options $options -Dependencies (New-OnsWindowsDependencies)
