# Uso diário (2.4.0) no Windows: perfis, preferências locais, histórico, resumo do chamado,
# comparação antes/depois e Views do menu. Mesmas expectativas de tests/daily-use-linux.sh.
BeforeAll {
  Set-StrictMode -Version Latest
  $script:root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
  . (Join-Path $script:root 'src/windows/App/Bootstrap.ps1')
  $script:tmp = Join-Path ([IO.Path]::GetTempPath()) ('ons-daily-' + [guid]::NewGuid().ToString('N'))
  $null = New-Item -ItemType Directory -Path $script:tmp -Force
  $script:previousConfigHome = $env:ONS_CONFIG_HOME
  $env:ONS_CONFIG_HOME = Join-Path $script:tmp 'config'
  $script:catalog = @(Get-OnsCatalog -RootPath $script:root)
  $script:profiles = @(Get-OnsProfiles -RootPath $script:root)

  # Dublês de terminal: respostas em fila e saída descartada.
  $script:answers = [System.Collections.Generic.Queue[string]]::new()
  function Read-Host { param([string]$Prompt) if ($script:answers.Count -eq 0) { throw 'sem resposta' }; $script:answers.Dequeue() }
  function Write-Host { param([object]$Object, [object]$ForegroundColor) }
  function Set-Answers([string[]]$Values) { $script:answers.Clear(); foreach ($value in $Values) { $script:answers.Enqueue($value) } }

  function New-TestResult([string]$Id, [string]$Title, [string]$Status, [string]$Summary, [string]$Recommendation = '') {
    $recommendations = @($Recommendation | Where-Object { $_ })
    return New-OnsWindowsResult -Id $Id -Title $Title -Status $Status -Summary $Summary -Recommendations $recommendations
  }
  function Write-TestReport([object[]]$Results, [string]$Output, [string]$ProfileId = '', [string]$CompareWith = '') {
    $session = [pscustomobject]@{
      RootPath = $script:root; Output = $Output; Version = '0.0.0'; Online = $false
      Equipment = [ordered]@{sistemaOperacional = 'T'; marca = 'Marca'; modelo = 'M'; numeroSerie = 'N1'; serviceTag = 'ST'; tipo = 'Desktop'; processador = 'P'; memoria = '8 GiB'; armazenamento = 'SSD'}
      Client = 'Cliente'; Ticket = 'CH-1'; Technician = 'Ana'; Serial = ''; Profile = $ProfileId; CompareWith = $CompareWith
    }
    return Write-OnsWindowsReport -Session $session -Results $Results
  }
}
AfterAll {
  Remove-Item -LiteralPath $script:tmp -Recurse -Force -ErrorAction SilentlyContinue
  $env:ONS_CONFIG_HOME = $script:previousConfigHome
}

Describe 'perfis' {
  It 'têm ids válidos e únicos e só testes do catálogo' {
    $ids = @($script:profiles.id)
    $ids.Count | Should -BeGreaterOrEqual 4
    @($ids | Sort-Object -Unique).Count | Should -Be $ids.Count
    foreach ($entry in $script:profiles) {
      Test-OnsProfileId $entry.id | Should -BeTrue
      { Resolve-OnsTests -Catalog $script:catalog -Tests $entry.tests -All $false } | Should -Not -Throw
    }
  }
  It 'resolve os testes de um perfil' {
    Get-OnsProfileTests -Profiles $script:profiles -Id 'pdv' | Should -BeExactly 'system,memory,storage,usb,printer,drivers,logs'
    Get-OnsProfileTests -Profiles $script:profiles -Id 'nada' | Should -BeNullOrEmpty
  }
}

Describe 'preferências locais' {
  BeforeEach { Remove-Item -LiteralPath $env:ONS_CONFIG_HOME -Recurse -Force -ErrorAction SilentlyContinue }
  It 'grava e lê preservando as outras chaves' {
    Get-OnsConfigValue 'technician' | Should -BeExactly ''
    Set-OnsConfigValue 'technician' 'Ana & Cia'
    Set-OnsConfigValue 'output' 'C:\Laudos'
    Get-OnsConfigValue 'technician' | Should -BeExactly 'Ana & Cia'
    Get-OnsConfigValue 'output' | Should -BeExactly 'C:\Laudos'
  }
  It 'recusa chave desconhecida e valor com controle' {
    { Set-OnsConfigValue 'token' 'x' } | Should -Throw '*desconhecida*'
    { Set-OnsConfigValue 'technician' "a`nb" } | Should -Throw '*inválido*'
  }
  It 'ignora arquivo corrompido' {
    $null = New-Item -ItemType Directory -Path $env:ONS_CONFIG_HOME -Force
    'não é json' | Set-Content -LiteralPath (Get-OnsConfigFile)
    Get-OnsConfigValue 'technician' | Should -BeExactly ''
  }
}

Describe 'resumo do chamado e comparação' {
  BeforeAll {
    $script:out = Join-Path $script:tmp 'out'
    $before = @(
      (New-TestResult system 'Sistema' OK 'ok'), (New-TestResult memory 'Memória' FALHA 'RAM com erro' 'Trocar o pente'),
      (New-TestResult storage 'Discos' ATENCAO 'Pouco espaço'), (New-TestResult logs 'Logs' INCONCLUSIVO 'Sem permissão'))
    $script:before = Write-TestReport -Results $before -Output $script:out -ProfileId 'notebook'
    Start-Sleep -Milliseconds 20
    $after = @(
      (New-TestResult system 'Sistema' OK 'ok'), (New-TestResult memory 'Memória' OK 'ok'), (New-TestResult storage 'Discos' FALHA 'Cheio'),
      (New-TestResult logs 'Logs' NAO_SUPORTADO 'n/a'), (New-TestResult usb 'USB' OK 'ok'))
    $script:after = Write-TestReport -Results $after -Output $script:out -CompareWith (Join-Path $script:before.Folder 'relatorio.json')
    $script:comparison = Get-Content -LiteralPath (Join-Path $script:after.Folder 'comparacao.json') -Raw | ConvertFrom-Json
  }
  It 'lista as pendências em ordem de gravidade' {
    $summary = Get-Content -LiteralPath (Join-Path $script:before.Folder 'resumo-chamado.txt') -Raw
    $summary | Should -BeLike '*Chamado: CH-1 · Cliente: Cliente · Técnico: Ana*'
    $lines = @($summary -split "`r?`n" | Where-Object { $_ -like '- `[*' })
    $lines | Should -Be @('- [FALHA] Memória: RAM com erro Orientação: Trocar o pente', '- [ATENCAO] Discos: Pouco espaço', '- [INCONCLUSIVO] Logs: Sem permissão')
    $summary | Should -Not -BeLike '*{{*'
    $script:before.TicketSummary | Should -BeLike '*Pendências:*'
  }
  It 'registra o perfil no laudo' {
    (Get-Content -LiteralPath (Join-Path $script:before.Folder 'relatorio.json') -Raw | ConvertFrom-Json).perfil | Should -BeExactly 'notebook'
  }
  It 'classifica a mudança de cada teste' {
    @($script:comparison.tests | ForEach-Object { "$($_.id):$($_.change)" }) -join ' ' |
      Should -BeExactly 'system:igual memory:melhorou storage:piorou logs:melhorou usb:novo'
    ($script:comparison.summary | ConvertTo-Json -Compress) | Should -BeExactly '{"melhorou":2,"piorou":1,"igual":1,"alterado":0,"novo":1,"ausente":0}'
    $script:comparison.sameHost | Should -BeTrue
  }
  It 'segue o JSON Schema da comparação e do laudo' {
    Test-Json -LiteralPath (Join-Path $script:after.Folder 'comparacao.json') -SchemaFile (Join-Path $script:root 'config/report-comparison.schema.json') | Should -BeTrue
    Test-Json -LiteralPath (Join-Path $script:after.Folder 'relatorio.json') -SchemaFile (Join-Path $script:root 'config/report.schema.json') | Should -BeTrue
    Test-Json -LiteralPath (Join-Path $script:before.Folder 'relatorio.json') -SchemaFile (Join-Path $script:root 'config/report.schema.json') | Should -BeTrue
  }
  It 'mostra a comparação no HTML, no TXT e no resumo' {
    $html = Get-Content -LiteralPath (Join-Path $script:after.Folder 'relatorio.html') -Raw
    $html | Should -BeLike '*<td>Discos</td><td class="ATENCAO">ATENCAO</td><td class="FALHA">FALHA</td><td>piorou</td>*'
    $html | Should -Not -BeLike '*{{*'
    Get-Content -LiteralPath (Join-Path $script:after.Folder 'relatorio.txt') -Raw | Should -BeLike '*- USB: — -> OK (novo)*'
    $script:after.TicketSummary | Should -BeLike '*melhorou 2 · piorou 1*'
    $relatorio = Get-Content -LiteralPath (Join-Path $script:after.Folder 'relatorio.json') -Raw | ConvertFrom-Json
    $relatorio.comparacao.arquivo | Should -BeExactly 'comparacao.json'
    $relatorio.PSObject.Properties['perfil'] | Should -BeNullOrEmpty
  }
  It 'marca como ausente o teste que saiu' {
    $only = Write-TestReport -Results @(New-TestResult memory 'Memória' OK 'ok') -Output (Join-Path $script:tmp 'out2') -CompareWith (Join-Path $script:before.Folder 'relatorio.json')
    $data = Get-Content -LiteralPath (Join-Path $only.Folder 'comparacao.json') -Raw | ConvertFrom-Json
    @($data.tests | ForEach-Object { "$($_.id):$($_.change)" }) -join ' ' | Should -BeExactly 'memory:melhorou system:ausente storage:ausente logs:ausente'
  }
  It 'sem pendências e sem comparação' {
    $clean = Write-TestReport -Results @(New-TestResult memory 'Memória' OK 'ok') -Output (Join-Path $script:tmp 'out3')
    $clean.TicketSummary | Should -BeLike '*- Nenhuma pendência*'
    Test-Path -LiteralPath (Join-Path $clean.Folder 'comparacao.json') | Should -BeFalse
  }
  It 'histórico traz o mais recente primeiro' {
    $entries = @(Get-OnsReportHistory -Output $script:out)
    $entries.Count | Should -Be 2
    $entries[0].Folder | Should -Be $script:after.Folder
    $entries[0].Ticket | Should -BeExactly 'CH-1'
    $entries[0].CreatedAt | Should -Match '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$'
  }
}

Describe 'Views do menu' {
  It 'F aplica um perfil e R executa em ordem de catálogo' {
    Set-Answers @('f', '4', 'r')
    $choice = Read-OnsWindowsSelection -Catalog $script:catalog -Version '0' -Profiles $script:profiles -Current 'system'
    $choice.Action | Should -Be 'tests'
    $choice.Profile | Should -BeExactly 'rede'
    $choice.Tests | Should -BeExactly 'system,network,drivers,logs,security'
  }
  It 'alterar à mão limpa o perfil; D e H devolvem a seleção atual' {
    Set-Answers @('f', '4', '14', 'd')
    $choice = Read-OnsWindowsSelection -Catalog $script:catalog -Version '0' -Profiles $script:profiles -Current 'system'
    $choice.Action | Should -Be 'details'
    $choice.Profile | Should -BeExactly ''
    $choice.Tests | Should -BeExactly 'system,network,drivers,logs'
    Set-Answers @('h')
    (Read-OnsWindowsSelection -Catalog $script:catalog -Version '0' -Profiles $script:profiles -Current 'system').Action | Should -Be 'history'
  }
  It 'dados do atendimento: ENTER mantém, "-" apaga, texto longo é pedido de novo' {
    $current = [pscustomobject]@{Client = 'Velho'; Ticket = ''; Technician = 'Ana'; Serial = 'S1'}
    Set-Answers @('', ('x' * 201), 'CH-9', '', '-')
    $details = Read-OnsWindowsSessionDetails -Current $current
    "$($details.Client)|$($details.Ticket)|$($details.Technician)|$($details.Serial)|$($details.SaveTechnician)" | Should -BeExactly 'Velho|CH-9|Ana||False'
    Set-Answers @('Novo', 'CH', 'Bia', '', 's')
    (Read-OnsWindowsSessionDetails -Current $current).SaveTechnician | Should -BeTrue
  }
  It 'sintoma por número, por texto ou pulado' {
    Set-Answers @('1'); Read-OnsWindowsSymptom -RootPath $script:root | Should -BeExactly 'bateria'
    Set-Answers @('notebook lento'); Read-OnsWindowsSymptom -RootPath $script:root | Should -BeExactly 'notebook lento'
    Set-Answers @(''); Read-OnsWindowsSymptom -RootPath $script:root | Should -BeExactly ''
  }
}
