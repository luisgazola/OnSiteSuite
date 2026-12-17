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
    TestProfile = ''; ListProfiles = $false; History = $false; OpenLast = $false; CompareWith = ''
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

# Técnico e pasta de saída vêm das preferências locais quando não foram informados.
function Set-OnsWindowsLocalDefaults([object]$Options) {
  if (-not $Options.Technician) { $Options.Technician = Get-OnsConfigValue 'technician' }
  if (-not $Options.Output) { $Options.Output = Get-OnsConfigValue 'output' }
}

function Get-OnsWindowsOutputRoot([object]$Options) {
  if ($Options.Output) { return $Options.Output }
  return (Join-Path $Options.RootPath 'Reports')
}

# Perfil, dados do atendimento e laudo de referência.
function Assert-OnsWindowsSessionOptions([object]$Options, [object[]]$Profiles) {
  foreach ($name in 'Client', 'Ticket', 'Technician', 'Serial') {
    if (-not (Test-OnsSessionText ([string]$Options.$name))) { throw "Valor inválido em -${name}: até 200 caracteres, sem caracteres de controle." }
  }
  if ($Options.TestProfile) {
    if (-not (Test-OnsProfileId $Options.TestProfile)) { throw 'Perfil inválido (use -ListProfiles).' }
    if ($null -eq (Get-OnsProfileTests -Profiles $Profiles -Id $Options.TestProfile)) { throw "Perfil desconhecido: $($Options.TestProfile) (use -ListProfiles)." }
    if ($Options.Tests -or $Options.All) { throw 'Use -TestProfile sem -Tests ou -All.' }
  }
  if (-not $Options.CompareWith) { return }
  if (-not (Test-Path -LiteralPath $Options.CompareWith -PathType Leaf)) { throw "Laudo de referência não encontrado: $($Options.CompareWith)" }
  if ($null -eq (Read-OnsReportReference $Options.CompareWith)) { throw "Laudo de referência inválido (esperado relatorio.json do OnSiteSuite 2.x): $($Options.CompareWith)" }
  $Options.CompareWith = (Resolve-Path -LiteralPath $Options.CompareWith).ProviderPath
}

# -History e -OpenLast: consultas à pasta de saída, sem diagnóstico.
function Invoke-OnsWindowsHistoryMode([object]$Options, [hashtable]$Dependencies) {
  $output = Get-OnsWindowsOutputRoot $Options
  if ($Options.History) { & $Dependencies.ShowHistory $output @(Get-OnsReportHistory -Output $output); return }
  $latest = @(Get-OnsReportHistory -Output $output -Limit 1)
  if ($latest.Count -eq 0) { throw "Nenhum laudo encontrado em $output." }
  $page = Join-Path $latest[0].Folder 'relatorio.html'
  if (& $Dependencies.OpenFile $page) { & $Dependencies.Notify "Abrindo: $page" } else { & $Dependencies.Notify "Laudo mais recente: $page" }
}

# Dados do atendimento pelo menu; salva o técnico padrão quando pedido.
function Update-OnsWindowsSessionDetails([object]$Options, [hashtable]$Dependencies) {
  $details = & $Dependencies.SessionDetails $Options
  $Options.Client = $details.Client; $Options.Ticket = $details.Ticket
  $Options.Technician = $details.Technician; $Options.Serial = $details.Serial
  if (-not $details.SaveTechnician) { return }
  try {
    Set-OnsConfigValue 'technician' $details.Technician
    & $Dependencies.Notify "Técnico padrão salvo em $(Get-OnsConfigFile)."
  } catch {
    & $Dependencies.Notify "Não foi possível salvar o técnico padrão: $($_.Exception.Message)"
  }
}

# Menu interativo. Retorna $true para seguir com a execução, $false quando não há laudo a gerar.
function Resolve-OnsWindowsInteractiveSelection([object]$Options, [object[]]$Catalog, [string]$Version, [hashtable]$Dependencies) {
  $profiles = @(Get-OnsProfiles -RootPath $Options.RootPath)
  while ($true) {
    & $Dependencies.ShowSessionDetails $Options
    $selection = & $Dependencies.SelectTests $Catalog $Version $profiles $Options.Tests $Options.TestProfile
    if ($selection.Cancelled) { return $false }
    $Options.Tests = [string](Get-OnsMember $selection 'Tests')
    $Options.TestProfile = [string](Get-OnsMember $selection 'Profile')
    $action = [string](Get-OnsMember $selection 'Action')
    if ($action -eq 'details') { Update-OnsWindowsSessionDetails $Options $Dependencies; continue }
    if ($action -eq 'history') {
      $output = Get-OnsWindowsOutputRoot $Options
      & $Dependencies.ShowHistory $output @(Get-OnsReportHistory -Output $output)
      continue
    }
    if ($action -eq 'usb') {
      & $Dependencies.UsbWindow $Options.RootPath $Options.Output $Options.UsbInterval $Options.UsbSamples $Options.UsbTerminal $Options.UsbBaseline
      return $false
    }
    if ($action -eq 'print') {
      $chosen = & $Dependencies.PrintOptions
      if ($chosen.Cancelled) { return $false }
      $Options.PrintQueue = $chosen.Queue; $Options.PrintCount = $chosen.Count
      $Options.PrintBrand = $chosen.Brand; $Options.PrintModel = $chosen.Model
      $Options.EscPosRaw = $chosen.Raw; $Options.CutAfterEach = $chosen.Cut; $Options.YesCut = $chosen.Cut; $Options.YesPrint = $true
      $Options.Tests = 'printer'; $Options.TestProfile = ''
      return $true
    }
    if ([string]::IsNullOrWhiteSpace($Options.Tests)) { & $Dependencies.Notify 'Nenhum teste selecionado.'; continue }
    if ((",$($Options.Tests)," -like '*,troubleshooting,*') -and -not $Options.Symptom) {
      $Options.Symptom = [string](& $Dependencies.Symptom $Options.RootPath)
    }
    return $true
  }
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
    Profile = $Options.TestProfile; CompareWith = $Options.CompareWith
  }
  $report = & $Dependencies.Report $session $results
  if ($Options.PrintQueue -and $receipt) {
    Set-Content -LiteralPath (Join-Path $report.Folder 'comprovante-impressao.txt') -Value $receipt -Encoding UTF8
  }
  & $Dependencies.Completed $report
}

function Start-OnsWindows {
  param([object]$Options, [hashtable]$Dependencies)
  Set-OnsWindowsLocalDefaults $Options
  Assert-OnsWindowsUsbOptions $Options
  Assert-OnsWindowsPrintOptions $Options
  if ($Options.UsbMonitor) { Invoke-OnsWindowsUsbMode $Options $Dependencies; return }

  $catalog = @(Get-OnsCatalog -RootPath $Options.RootPath)
  if ($Options.ListTests) { & $Dependencies.ShowCatalog $catalog; return }
  $profiles = @(Get-OnsProfiles -RootPath $Options.RootPath)
  if ($Options.ListProfiles) { & $Dependencies.ShowProfiles $profiles; return }
  if ($Options.History -or $Options.OpenLast) { Invoke-OnsWindowsHistoryMode $Options $Dependencies; return }
  Assert-OnsWindowsSessionOptions $Options $profiles
  if ($Options.TestProfile) { $Options.Tests = Get-OnsProfileTests -Profiles $profiles -Id $Options.TestProfile }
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
