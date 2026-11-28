# SessionController Windows: opções, validação de combinações e roteamento, com dependências falsas.
BeforeAll {
  Set-StrictMode -Version Latest
  $script:root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
  . (Join-Path $script:root 'src/windows/App/Bootstrap.ps1')

  # Dependências falsas que registram as chamadas em $script:calls.
  function New-FakeDependencies {
    $script:calls = [System.Collections.Generic.List[string]]::new()
    $script:lastReportResults = @()
    return @{
      Equipment     = { $script:calls.Add('Equipment'); [pscustomobject]@{marca='Fake'} }
      Probe         = { param($id, $title, $opt) $script:calls.Add("Probe:$id"); New-OnsWindowsResult -Id $id -Title $title -Status 'OK' -Summary 'fake' }
      Report        = { param($session, $results) $script:calls.Add('Report'); $script:lastReportResults = @($results); [pscustomobject]@{Folder=$TestDrive; Summary=@{total=@($results).Count}} }
      Progress      = { param($id, $title) }
      Completed     = { param($report) $script:calls.Add('Completed') }
      UsbSnapshot   = { @{} }
      UsbWindow     = { param($root, $out, $interval, $samples, $terminal, $baseline) $script:calls.Add("UsbWindow:$terminal") }
      UsbWorker     = { param($options) $script:calls.Add('UsbWorker') }
      PrintBatch    = { param($opt) $script:calls.Add("PrintBatch:$($opt.Queue):$($opt.Count)"); [pscustomobject]@{Result=(New-OnsWindowsResult 'print_batch' 'Impressão' 'INCONCLUSIVO' 'fake'); Receipts='recibo'} }
      ShowEquipment = { param($info, $version) $script:calls.Add('ShowEquipment') }
      ShowCatalog   = { param($catalog) $script:calls.Add('ShowCatalog') }
      SelectTests   = { param($catalog, $version) $script:calls.Add('SelectTests'); $script:nextSelection }
      PrintOptions  = { $script:calls.Add('PrintOptions'); $script:nextPrintOptions }
    }
  }
  function Invoke-Session([hashtable]$Values) {
    $options = New-OnsWindowsSessionOptions -RootPath $script:root -Values $Values
    Start-OnsWindows -Options $options -Dependencies (New-FakeDependencies)
  }
}

Describe 'New-OnsWindowsSessionOptions' {
  It 'aplica os valores padrão' {
    $o = New-OnsWindowsSessionOptions -RootPath $script:root -Values @{}
    $o.UsbInterval | Should -Be 1
    $o.PrintCount | Should -Be 1
    $o.CutMode | Should -Be 'full'
    $o.UsbTerminal | Should -Be 'Auto'
    $o.PrintBrand | Should -Be 'Não identificado'
    $o.RootPath | Should -Be $script:root
  }
  It 'recusa opção desconhecida' {
    { New-OnsWindowsSessionOptions -RootPath $script:root -Values @{Inexistente=1} } | Should -Throw '*Opção desconhecida*'
  }
}

Describe 'validação de combinações' {
  It 'recusa <Description>' -ForEach @(
    @{Description='intervalo USB fora do limite'; Values=@{UsbInterval=0.1}; Message='*Intervalo*'},
    @{Description='quantidade de impressão 101'; Values=@{PrintQueue='F'; YesPrint=$true; PrintCount=101}; Message='*PrintCount*'},
    @{Description='corte sem RAW'; Values=@{PrintQueue='F'; YesPrint=$true; CutAfterEach=$true; YesCut=$true}; Message='*Corte requer*'},
    @{Description='RAW sem fila'; Values=@{EscPosRaw=$true}; Message='*PrintQueue*'},
    @{Description='impressão sem -YesPrint'; Values=@{PrintQueue='F'}; Message='*YesPrint*'},
    @{Description='nome de fila inválido'; Values=@{PrintQueue='fila;rm'; YesPrint=$true}; Message='*fila*inválido*'},
    @{Description='baseline sem monitor'; Values=@{UsbBaseline=$PSCommandPath}; Message='*UsbBaseline apenas*'},
    @{Description='baseline inexistente'; Values=@{UsbMonitor=$true; UsbBaseline='/nao/existe.json'}; Message='*não encontrado*'}) {
    { Invoke-Session $Values } | Should -Throw $Message
  }
}

Describe 'roteamento' {
  It '-UsbMonitor abre a janela do monitor e não roda diagnósticos' {
    Invoke-Session @{UsbMonitor=$true; UsbTerminal='CMD'}
    $script:calls | Should -Be @('UsbWindow:CMD')
  }
  It '-UsbMonitorWorker roda o monitor no processo atual' {
    Invoke-Session @{UsbMonitor=$true; UsbMonitorWorker=$true}
    $script:calls | Should -Be @('UsbWorker')
  }
  It '-ListTests mostra o catálogo e sai' {
    Invoke-Session @{ListTests=$true}
    $script:calls | Should -Be @('ShowCatalog')
  }
  It '-InfoOnly mostra o painel e sai' {
    Invoke-Session @{InfoOnly=$true}
    $script:calls | Should -Be @('Equipment', 'ShowEquipment')
  }
  It '-Tests -NonInteractive executa só a seleção, sem painel nem menu' {
    Invoke-Session @{Tests='system,memory'; NonInteractive=$true}
    $script:calls | Should -Be @('Equipment', 'Probe:system', 'Probe:memory', 'Report', 'Completed')
  }
  It '-All executa as sondagens passivas do catálogo' {
    Invoke-Session @{All=$true; NonInteractive=$true}
    $passive = @((Get-OnsCatalog -RootPath $script:root) | Where-Object kind -EQ 'read-only' | ForEach-Object { "Probe:$($_.id)" })
    @($script:calls | Where-Object { $_ -like 'Probe:*' }) | Should -Be $passive
  }
  It '-PrintQueue sem -Tests roda printer e o lote de impressão' {
    Invoke-Session @{PrintQueue='FILA'; YesPrint=$true; PrintCount=3; NonInteractive=$true}
    $script:calls | Should -Contain 'Probe:printer'
    $script:calls | Should -Contain 'PrintBatch:FILA:3'
    @($script:lastReportResults.id) | Should -Be @('printer', 'print_batch')
  }
}

Describe 'menu interativo' {
  It 'executa os testes escolhidos no menu' {
    $script:nextSelection = [pscustomobject]@{Cancelled=$false; Action='tests'; Tests='cpu'}
    Invoke-Session @{}
    $script:calls | Should -Be @('Equipment', 'ShowEquipment', 'SelectTests', 'Probe:cpu', 'Report', 'Completed')
  }
  It 'sai sem laudo quando o técnico cancela' {
    $script:nextSelection = [pscustomobject]@{Cancelled=$true; Action=''; Tests=''}
    Invoke-Session @{}
    $script:calls | Should -Not -Contain 'Report'
  }
  It 'abre o monitor USB pela opção u' {
    $script:nextSelection = [pscustomobject]@{Cancelled=$false; Action='usb'; Tests=''}
    Invoke-Session @{}
    $script:calls | Should -Contain 'UsbWindow:Auto'
    $script:calls | Should -Not -Contain 'Report'
  }
  It 'usa as respostas do assistente de impressão' {
    $script:nextSelection = [pscustomobject]@{Cancelled=$false; Action='print'; Tests=''}
    $script:nextPrintOptions = [pscustomobject]@{Cancelled=$false; Queue='FILA'; Count=5; Brand='Epson'; Model='TM'; Raw=$false; Cut=$false}
    Invoke-Session @{}
    $script:calls | Should -Contain 'PrintOptions'
    $script:calls | Should -Contain 'PrintBatch:FILA:5'
  }
}
