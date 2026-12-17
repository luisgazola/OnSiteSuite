# SessionController Windows: opções, validação de combinações e roteamento, com dependências falsas.
BeforeAll {
  Set-StrictMode -Version Latest
  $script:root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
  . (Join-Path $script:root 'src/windows/App/Bootstrap.ps1')
  # Preferências locais isoladas do perfil do usuário que roda os testes.
  $script:previousConfigHome = $env:ONS_CONFIG_HOME
  $env:ONS_CONFIG_HOME = Join-Path ([IO.Path]::GetTempPath()) ('ons-config-' + [guid]::NewGuid().ToString('N'))

  # Dependências falsas que registram as chamadas em $script:calls.
  function New-FakeDependencies {
    $script:calls = [System.Collections.Generic.List[string]]::new()
    $script:messages = [System.Collections.Generic.List[string]]::new()
    if (-not (Get-Variable selectionQueue -Scope Script -ErrorAction SilentlyContinue)) { $script:selectionQueue = [System.Collections.Generic.Queue[object]]::new() }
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
      SelectTests   = { param($catalog, $version, $profiles, $current, $currentProfile)
                        $script:calls.Add('SelectTests')
                        if ($script:selectionQueue.Count -gt 0) { $script:selectionQueue.Dequeue() } else { $script:nextSelection } }
      PrintOptions  = { $script:calls.Add('PrintOptions'); $script:nextPrintOptions }
      ShowProfiles  = { param($profiles) $script:calls.Add('ShowProfiles') }
      ShowHistory   = { param($output, $entries) $script:calls.Add("ShowHistory:$(@($entries).Count)") }
      ShowSessionDetails = { param($options) }
      SessionDetails = { param($options) $script:calls.Add('SessionDetails'); $script:nextDetails }
      Symptom       = { param($root) $script:calls.Add('Symptom'); $script:nextSymptom }
      Notify        = { param($message) $script:messages.Add($message) }
      OpenFile      = { param($path) $script:calls.Add("OpenFile:$(Split-Path -Leaf $path)"); $script:openResult }
    }
  }
  function Invoke-Session([hashtable]$Values) {
    $options = New-OnsWindowsSessionOptions -RootPath $script:root -Values $Values
    Start-OnsWindows -Options $options -Dependencies (New-FakeDependencies)
  }
}

AfterAll {
  Remove-Item -LiteralPath $env:ONS_CONFIG_HOME -Recurse -Force -ErrorAction SilentlyContinue
  $env:ONS_CONFIG_HOME = $script:previousConfigHome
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

Describe 'uso diário (2.4.0)' {
  BeforeEach {
    $script:selectionQueue = [System.Collections.Generic.Queue[object]]::new()
    Remove-Item -LiteralPath $env:ONS_CONFIG_HOME -Recurse -Force -ErrorAction SilentlyContinue
    $script:out = Join-Path ([IO.Path]::GetTempPath()) ('ons-ctl-' + [guid]::NewGuid().ToString('N'))
  }
  AfterEach { Remove-Item -LiteralPath $script:out -Recurse -Force -ErrorAction SilentlyContinue }

  It '-TestProfile executa os testes do perfil' {
    Invoke-Session @{TestProfile='rapido'; NonInteractive=$true}
    @($script:calls | Where-Object { $_ -like 'Probe:*' }) | Should -Be @('Probe:system','Probe:cpu','Probe:memory','Probe:storage','Probe:network')
  }
  It 'recusa <Description>' -ForEach @(
    @{Description='perfil desconhecido'; Values=@{TestProfile='nada'}; Message='*Perfil desconhecido*'},
    @{Description='perfil inválido'; Values=@{TestProfile='Rapido'}; Message='*Perfil inválido*'},
    @{Description='perfil com -Tests'; Values=@{TestProfile='rapido'; Tests='cpu'}; Message='*sem -Tests*'},
    @{Description='perfil com -All'; Values=@{TestProfile='rapido'; All=$true}; Message='*sem -Tests*'},
    @{Description='cliente com controle'; Values=@{Client="a`tb"; NonInteractive=$true}; Message='*-Client*'},
    @{Description='referência inexistente'; Values=@{CompareWith='/nao/existe.json'; NonInteractive=$true}; Message='*não encontrado*'},
    @{Description='referência que não é laudo'; Values=@{CompareWith=$PSCommandPath; NonInteractive=$true}; Message='*inválido*'}) {
    { Invoke-Session $Values } | Should -Throw $Message
  }
  It '-ListProfiles mostra os perfis e sai' {
    Invoke-Session @{ListProfiles=$true}
    $script:calls | Should -Be @('ShowProfiles')
  }
  It 'técnico e saída vêm das preferências locais; a CLI prevalece' {
    Set-OnsConfigValue 'technician' 'Ana'
    $options = New-OnsWindowsSessionOptions -RootPath $script:root -Values @{}
    Set-OnsWindowsLocalDefaults $options
    $options.Technician | Should -BeExactly 'Ana'
    $explicit = New-OnsWindowsSessionOptions -RootPath $script:root -Values @{Technician='Bruno'}
    Set-OnsWindowsLocalDefaults $explicit
    $explicit.Technician | Should -BeExactly 'Bruno'
  }
  It '-History mostra os laudos da pasta de saída' {
    Invoke-Session @{History=$true; Output=$script:out}
    $script:calls | Should -Be @('ShowHistory:0')
  }
  It '-OpenLast sem laudos falha com mensagem' {
    { Invoke-Session @{OpenLast=$true; Output=$script:out} } | Should -Throw '*Nenhum laudo*'
  }
  It '-OpenLast abre o relatorio.html mais recente ou mostra o caminho' {
    $folder = Join-Path $script:out '2026/12/16/CH-1-101010-abc'
    $null = New-Item -ItemType Directory -Path $folder -Force
    '{"product":"OnSiteSuite","schemaVersion":"2.0","createdAt":"2026-12-16T10:10:10Z","atendimento":{"chamado":"CH-1","cliente":"C"},"summary":{"ok":1,"atencao":0,"falha":0},"tests":[]}' |
      Set-Content -LiteralPath (Join-Path $folder 'relatorio.json')
    $script:openResult = $true
    Invoke-Session @{OpenLast=$true; Output=$script:out}
    $script:calls | Should -Be @('OpenFile:relatorio.html')
    $script:messages[0] | Should -BeLike 'Abrindo:*relatorio.html'
    $script:openResult = $false
    Invoke-Session @{OpenLast=$true; Output=$script:out}
    $script:messages[0] | Should -BeLike 'Laudo mais recente:*relatorio.html'
  }
  It 'menu: dados do atendimento, perfil e execução' {
    $script:selectionQueue.Enqueue([pscustomobject]@{Cancelled=$false; Action='details'; Tests='system'; Profile=''})
    $script:selectionQueue.Enqueue([pscustomobject]@{Cancelled=$false; Action='tests'; Tests='system,network'; Profile='rede'})
    $script:nextDetails = [pscustomobject]@{Client='Cli'; Ticket='CH-9'; Technician='Zé'; Serial=''; SaveTechnician=$true}
    Invoke-Session @{}
    $script:calls | Should -Contain 'SessionDetails'
    @($script:calls | Where-Object { $_ -like 'Probe:*' }) | Should -Be @('Probe:system','Probe:network')
    Get-OnsConfigValue 'technician' | Should -BeExactly 'Zé'
    $script:messages | Should -Contain "Técnico padrão salvo em $(Get-OnsConfigFile)."
  }
  It 'menu: troubleshooting pede o sintoma; seleção vazia volta ao menu' {
    $script:selectionQueue.Enqueue([pscustomobject]@{Cancelled=$false; Action='tests'; Tests=''; Profile=''})
    $script:selectionQueue.Enqueue([pscustomobject]@{Cancelled=$false; Action='history'; Tests='troubleshooting'; Profile=''})
    $script:selectionQueue.Enqueue([pscustomobject]@{Cancelled=$false; Action='tests'; Tests='troubleshooting'; Profile=''})
    $script:nextSymptom = 'sem_audio'
    Invoke-Session @{Output=$script:out}
    $script:messages | Should -Contain 'Nenhum teste selecionado.'
    $script:calls | Should -Contain 'ShowHistory:0'
    $script:calls | Should -Contain 'Symptom'
    $script:calls | Should -Contain 'Probe:troubleshooting'
  }
}
