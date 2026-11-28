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
#>
[CmdletBinding()]
param(
 [string]$Tests = '',
 [switch]$All,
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
