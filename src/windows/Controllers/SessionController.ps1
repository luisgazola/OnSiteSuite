# Controller: opções da sessão, validação das combinações e fluxo. Não implementa CIM nem renderiza laudos;
# Views, coletores e serviços chegam por $Dependencies (ver New-OnsWindowsDependencies no Bootstrap).

# Valores padrão de todas as opções públicas (fonte única; OnSiteSuite.ps1 só repassa o que recebeu).
function Get-OnsWindowsDefaultOptions {
  return [ordered]@{
    Tests = ''; All = $false; ListTests = $false; InfoOnly = $false; ShowInfo = $false; Online = $false
    Client = ''; Ticket = ''; Technician = ''; Serial = ''; Symptom = ''; Output = ''; NonInteractive = $false
    UsbMonitor = $false; UsbMonitorWorker = $false; UsbTerminal = 'Auto'; UsbInterval = [double]1; UsbSamples = 0; UsbBaseline = ''
    PrintQueue = ''; PrintCount = 1; PrintBrand = (Get-OnsNotIdentified); PrintModel = (Get-OnsNotIdentified)
    EscPosRaw = $false; CutAfterEach = $false; CutMode = 'full'; YesPrint = $false; YesCut = $false
  }
}

function New-OnsWindowsSessionOptions {
  param([string]$RootPath, [System.Collections.IDictionary]$Values = @{})
  $options = Get-OnsWindowsDefaultOptions
  foreach ($key in $Values.Keys) {
    if (-not $options.Contains($key)) { throw "Opção desconhecida: $key" }
    $options[$key] = $Values[$key]
  }
  $options['RootPath'] = $RootPath
  return [pscustomobject]$options
}

function Assert-OnsWindowsUsbOptions([object]$Options) {
  if (-not (Test-OnsUsbInterval $Options.UsbInterval) -or -not (Test-OnsUsbSamples $Options.UsbSamples)) {
    throw 'Intervalo / amostras USB fora do intervalo permitido.'
  }
  if (-not $Options.UsbBaseline) { return }
  if (-not (Test-Path -LiteralPath $Options.UsbBaseline -PathType Leaf)) { throw 'Arquivo de referência USB não encontrado.' }
  if (-not $Options.UsbMonitor) { throw 'Use -UsbBaseline apenas com -UsbMonitor.' }
  $Options.UsbBaseline = (Resolve-Path -LiteralPath $Options.UsbBaseline).ProviderPath
}

function Assert-OnsWindowsPrintOptions([object]$Options) {
  if (-not (Test-OnsPrintCount $Options.PrintCount)) { throw 'PrintCount deve estar entre 1 e 100.' }
  if ($Options.CutAfterEach -and (-not $Options.EscPosRaw -or -not $Options.YesCut)) { throw 'Corte requer -EscPosRaw -CutAfterEach -YesCut.' }
  if ($Options.CutAfterEach -and -not $Options.PrintQueue -and -not $Options.UsbMonitor) { throw 'Informe -PrintQueue para testar a guilhotina.' }
  if ($Options.EscPosRaw -and -not $Options.PrintQueue -and -not $Options.UsbMonitor) { throw 'Informe -PrintQueue para ESC/POS.' }
  if ($Options.PrintQueue -and -not (Test-OnsPrintQueueName $Options.PrintQueue)) { throw 'Nome da fila de impressão inválido.' }
  if ($Options.PrintQueue -and -not $Options.YesPrint) { throw 'Impressão física exige -YesPrint.' }
}

function Invoke-OnsWindowsUsbMode([object]$Options, [hashtable]$Dependencies) {
  if ($Options.UsbMonitorWorker) { & $Dependencies.UsbWorker $Options; return }
  & $Dependencies.UsbWindow $Options.RootPath $Options.Output $Options.UsbInterval $Options.UsbSamples $Options.UsbTerminal $Options.UsbBaseline
}

# Menu interativo. Retorna $true para seguir com a execução, $false quando não há laudo a gerar.
function Resolve-OnsWindowsInteractiveSelection([object]$Options, [object[]]$Catalog, [string]$Version, [hashtable]$Dependencies) {
  $selection = & $Dependencies.SelectTests $Catalog $Version
  if ($selection.Cancelled) { return $false }
  switch ($selection.Action) {
    'usb' {
      & $Dependencies.UsbWindow $Options.RootPath $Options.Output $Options.UsbInterval $Options.UsbSamples $Options.UsbTerminal $Options.UsbBaseline
      return $false
    }
    'print' {
      $chosen = & $Dependencies.PrintOptions
      if ($chosen.Cancelled) { return $false }
      $Options.PrintQueue = $chosen.Queue; $Options.PrintCount = $chosen.Count
      $Options.PrintBrand = $chosen.Brand; $Options.PrintModel = $chosen.Model
      $Options.EscPosRaw = $chosen.Raw; $Options.CutAfterEach = $chosen.Cut; $Options.YesCut = $chosen.Cut; $Options.YesPrint = $true
      $Options.Tests = 'printer'
    }
    default { $Options.Tests = $selection.Tests }
  }
  if ([string]::IsNullOrWhiteSpace($Options.Tests)) { throw 'Nenhum teste selecionado.' }
  return $true
}

# Executa diagnósticos, impressão opcional e grava os laudos.
function Invoke-OnsWindowsDiagnosticSession([object]$Options, [object[]]$Catalog, [string]$Version, [object]$Equipment, [hashtable]$Dependencies) {
  $ids = @(Resolve-OnsTests -Catalog $Catalog -Tests $Options.Tests -All $Options.All)
  $probeOptions = [pscustomobject]@{Online = $Options.Online; NonInteractive = $Options.NonInteractive; Symptom = $Options.Symptom; RootPath = $Options.RootPath}
  $results = @(Invoke-OnsDiagnostics -Ids $ids -Catalog $Catalog -Probe $Dependencies.Probe -Progress $Dependencies.Progress -Options $probeOptions)
  $receipt = ''
  if ($Options.PrintQueue) {
    $printOptions = [pscustomobject]@{
      Queue = $Options.PrintQueue; Count = $Options.PrintCount; Brand = $Options.PrintBrand; Model = $Options.PrintModel
      Raw = $Options.EscPosRaw; Cut = $Options.CutAfterEach; YesCut = $Options.YesCut; YesPrint = $Options.YesPrint
      CutMode = $Options.CutMode; RootPath = $Options.RootPath
    }
    $batch = & $Dependencies.PrintBatch $printOptions
    $results += @($batch.Result)
    $receipt = $batch.Receipts
  }
  $session = [pscustomobject]@{
    RootPath = $Options.RootPath; Output = $Options.Output; Version = $Version; Equipment = $Equipment
    Client = $Options.Client; Ticket = $Options.Ticket; Technician = $Options.Technician; Serial = $Options.Serial; Online = $Options.Online
  }
  $report = & $Dependencies.Report $session $results
  if ($Options.PrintQueue -and $receipt) {
    Set-Content -LiteralPath (Join-Path $report.Folder 'comprovante-impressao.txt') -Value $receipt -Encoding UTF8
  }
  & $Dependencies.Completed $report
}

function Start-OnsWindows {
  param([object]$Options, [hashtable]$Dependencies)
  Assert-OnsWindowsUsbOptions $Options
  Assert-OnsWindowsPrintOptions $Options
  if ($Options.UsbMonitor) { Invoke-OnsWindowsUsbMode $Options $Dependencies; return }

  $catalog = @(Get-OnsCatalog -RootPath $Options.RootPath)
  if ($Options.ListTests) { & $Dependencies.ShowCatalog $catalog; return }
  $version = (Get-Content -LiteralPath (Join-Path $Options.RootPath 'VERSION') -Raw).Trim()
  $noSelection = [string]::IsNullOrWhiteSpace($Options.Tests) -and -not $Options.All
  $equipment = & $Dependencies.Equipment
  if ($Options.InfoOnly -or $Options.ShowInfo -or ($noSelection -and -not $Options.NonInteractive)) {
    & $Dependencies.ShowEquipment $equipment $version
  }
  if ($Options.InfoOnly) { return }
  if ($Options.PrintQueue -and $noSelection) { $Options.Tests = 'printer'; $noSelection = $false }
  if ($noSelection -and -not $Options.NonInteractive) {
    if (-not (Resolve-OnsWindowsInteractiveSelection $Options $catalog $version $Dependencies)) { return }
  }
  Invoke-OnsWindowsDiagnosticSession $Options $catalog $version $equipment $Dependencies
}
