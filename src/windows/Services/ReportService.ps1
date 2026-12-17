# Service Layer: monta o contrato do laudo (JSON) e o apresenta em TXT/HTML a partir dos templates
# compartilhados em src/templates/report (os mesmos do Linux). Não coleta hardware nem escreve no terminal.

# Escapa só os caracteres especiais do HTML, como o @html do jq no Linux. WebUtility.HtmlEncode
# também convertia letras acentuadas em entidades (&#231;), e a página já declara UTF-8.
function Convert-OnsHtml([object]$Value) {
  return ([string]$Value).Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;').Replace("'", '&#39;')
}

function ConvertTo-OnsTemplateValue([object]$Value) {
  if ($null -eq $Value) { return '' }
  if ($Value -is [bool]) { return $Value.ToString().ToLowerInvariant() }
  return [string]$Value
}

# Renderiza numa única passada: {{campo}} recebe Fields[campo] (escapado no modo html) e
# {{{campo}}} recebe Raw[campo] sem escape. Valores não são reprocessados.
function ConvertTo-OnsTemplateText {
  param([string]$Template, [hashtable]$Fields, [ValidateSet('html', 'text')][string]$Mode, [hashtable]$Raw = @{})
  $builder = [System.Text.StringBuilder]::new()
  $position = 0
  foreach ($match in [regex]::Matches($Template, '\{\{(?<rawslot>\{)?(?<key>[A-Za-z]+)\}?\}\}')) {
    [void]$builder.Append($Template, $position, $match.Index - $position)
    $key = $match.Groups['key'].Value
    if ($match.Groups['rawslot'].Success) {
      [void]$builder.Append((ConvertTo-OnsTemplateValue $Raw[$key]))
    } elseif ($Mode -eq 'html') {
      [void]$builder.Append((Convert-OnsHtml (ConvertTo-OnsTemplateValue $Fields[$key])))
    } else {
      [void]$builder.Append((ConvertTo-OnsTemplateValue $Fields[$key]))
    }
    $position = $match.Index + $match.Length
  }
  [void]$builder.Append($Template.Substring($position))
  return $builder.ToString()
}

function Get-OnsReportTemplate([string]$RootPath, [string]$Name) {
  $text = Get-Content -LiteralPath (Join-Path $RootPath "src/templates/report/$Name") -Raw -Encoding UTF8
  return ($text -replace '\r?\n$', '')
}

function New-OnsReportFolder([string]$RootPath, [string]$Output, [string]$Ticket, [datetime]$Stamp) {
  $rootReport = if ($Output) { $Output } else { Join-Path $RootPath 'Reports' }
  $safeTicket = if ($Ticket) { $Ticket -replace '[^A-Za-z0-9_-]', '_' } else { 'sem-os' }
  if ($safeTicket.Length -gt 35) { $safeTicket = $safeTicket.Substring(0, 35) }
  $name = $Stamp.ToString('yyyy/MM/dd') + '/' + $safeTicket + '-' + $Stamp.ToString('HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 6)
  $folder = Join-Path $rootReport $name
  $null = New-Item -ItemType Directory -Path $folder -Force
  return $folder
}

# Monta o relatorio.json (schemaVersion 2.0).
function New-OnsReportPayload([object]$Session, [object[]]$Results, [datetime]$Stamp) {
  $count = { param($status) @($Results | Where-Object { $_.status -eq $status }).Count }
  return [ordered]@{
    schemaVersion = '2.0'; product = 'OnSiteSuite'; version = $Session.Version; createdAt = $Stamp.ToString('yyyy-MM-ddTHH:mm:ssZ')
    platform = 'windows'; host = [Environment]::MachineName; equipamento = $Session.Equipment; onlineChecksAuthorized = [bool]$Session.Online
    atendimento = [ordered]@{cliente = $Session.Client; chamado = $Session.Ticket; tecnico = $Session.Technician; serial = $Session.Serial}
    tests = @($Results)
    summary = [ordered]@{
      total = $Results.Count; ok = (& $count 'OK'); atencao = (& $count 'ATENCAO'); falha = (& $count 'FALHA')
      inconclusivo = (& $count 'INCONCLUSIVO'); naoSuportado = (& $count 'NAO_SUPORTADO')
    }
    disclaimer = 'Resultado diagnóstico auxiliar; não substitui validação física e julgamento profissional.'
  }
}

function Get-OnsReportPageFields([System.Collections.IDictionary]$Payload) {
  $equipment = $Payload.equipamento
  $fields = @{
    version = $Payload.version; company = (Get-OnsCompanyName); createdAt = $Payload.createdAt; host = $Payload.host
    marca = $equipment.marca; modelo = $equipment.modelo; numeroSerie = $equipment.numeroSerie; serviceTag = $equipment.serviceTag
    tipo = $equipment.tipo; processador = $equipment.processador; memoria = $equipment.memoria; armazenamento = $equipment.armazenamento
    cliente = $Payload.atendimento.cliente; chamado = $Payload.atendimento.chamado; tecnico = $Payload.atendimento.tecnico
    serialInformado = $Payload.atendimento.serial
  }
  foreach ($key in $Payload.summary.Keys) { $fields[$key] = $Payload.summary[$key] }
  return $fields
}

# Bloco "Comparação com laudo anterior" ('html' ou 'text'); vazio sem comparação.
function ConvertTo-OnsComparisonBlock([string]$RootPath, [System.Collections.IDictionary]$Comparison, [ValidateSet('html', 'text')][string]$Mode) {
  if ($null -eq $Comparison) { return '' }
  $extension = if ($Mode -eq 'html') { 'html' } else { 'txt' }
  $rowTemplate = Get-OnsReportTemplate $RootPath "comparacao-linha.$extension"
  $rows = foreach ($test in $Comparison.tests) {
    $fields = @{
      title = $test.title; change = $test.change
      before = if ($null -eq $test.before) { '—' } else { $test.before }
      after = if ($null -eq $test.after) { '—' } else { $test.after }
    }
    ConvertTo-OnsTemplateText -Template $rowTemplate -Fields $fields -Mode $Mode
  }
  $fields = @{referencia = $Comparison.reference.createdAt}
  foreach ($key in $Comparison.summary.Keys) { $fields[$key] = $Comparison.summary[$key] }
  return ConvertTo-OnsTemplateText -Template (Get-OnsReportTemplate $RootPath "comparacao.$extension") -Fields $fields -Mode $Mode -Raw @{linhas = (@($rows) -join "`n")}
}

# Renderiza o laudo em 'html' ou 'text'.
function ConvertTo-OnsReportDocument {
  param([string]$RootPath, [System.Collections.IDictionary]$Payload, [ValidateSet('html', 'text')][string]$Mode, [System.Collections.IDictionary]$Comparison = $null)
  $extension = if ($Mode -eq 'html') { 'html' } else { 'txt' }
  $sectionTemplate = Get-OnsReportTemplate $RootPath "secao.$extension"
  $sections = foreach ($test in $Payload.tests) {
    $fields = @{
      title = $test.title; status = $test.status; summary = $test.summary; evidence = $test.evidence.details
      recommendations = (@($test.recommendations) -join '; ')
    }
    ConvertTo-OnsTemplateText -Template $sectionTemplate -Fields $fields -Mode $Mode
  }
  $page = Get-OnsReportTemplate $RootPath "relatorio.$extension"
  $raw = @{secoes = (@($sections) -join "`n"); comparacao = (ConvertTo-OnsComparisonBlock $RootPath $Comparison $Mode)}
  return ConvertTo-OnsTemplateText -Template $page -Fields (Get-OnsReportPageFields $Payload) -Mode $Mode -Raw $raw
}

# Pendências (FALHA, ATENCAO, INCONCLUSIVO, nesta ordem), uma linha por teste.
function Get-OnsPendingLines([object[]]$Tests) {
  $order = @{FALHA = 0; ATENCAO = 1; INCONCLUSIVO = 2}
  $pending = @($Tests | Where-Object { $order.ContainsKey([string]$_.status) } | Sort-Object -Stable -Property { $order[[string]$_.status] })
  if ($pending.Count -eq 0) { return '- Nenhuma pendência: sem falhas, alertas ou resultados inconclusivos.' }
  $lines = foreach ($test in $pending) {
    $line = "- [$($test.status)] $($test.title): $($test.summary)"
    $recommendations = @(@($test.recommendations) | Where-Object { $null -ne $_ -and [string]$_ -ne '' })
    if ($recommendations.Count -gt 0) { $line += " Orientação: $($recommendations -join '; ')" }
    $line
  }
  return (@($lines) -join "`n")
}

# Texto curto para colar no chamado (resumo-chamado.txt).
function ConvertTo-OnsTicketSummary([string]$RootPath, [System.Collections.IDictionary]$Payload, [System.Collections.IDictionary]$Comparison = $null) {
  $raw = @{pendencias = (Get-OnsPendingLines @($Payload.tests)); comparacao = (ConvertTo-OnsComparisonBlock $RootPath $Comparison 'text')}
  return ConvertTo-OnsTemplateText -Template (Get-OnsReportTemplate $RootPath 'resumo-chamado.txt') -Fields (Get-OnsReportPageFields $Payload) -Mode text -Raw $raw
}

# Session pode trazer Profile (perfil usado) e CompareWith (relatorio.json de referência).
function Write-OnsWindowsReport {
  param([object]$Session, [object[]]$Results)
  $stamp = (Get-Date).ToUniversalTime()
  $folder = New-OnsReportFolder -RootPath $Session.RootPath -Output $Session.Output -Ticket $Session.Ticket -Stamp $stamp
  $payload = New-OnsReportPayload -Session $Session -Results @($Results) -Stamp $stamp
  $profileId = [string](Get-OnsMember $Session 'Profile')
  if ($profileId) { $payload['perfil'] = $profileId }
  $comparison = $null
  $referencePath = [string](Get-OnsMember $Session 'CompareWith')
  if ($referencePath) {
    $reference = Read-OnsReportReference $referencePath
    if ($null -eq $reference) { throw "Laudo de referência inválido: $referencePath" }
    $comparison = New-OnsReportComparison -Reference $reference -Current $payload -ReferencePath $referencePath -Stamp $stamp
    $comparison | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $folder 'comparacao.json') -Encoding UTF8
    $payload['comparacao'] = [ordered]@{arquivo = 'comparacao.json'; referencia = $comparison.reference.createdAt; summary = $comparison.summary}
  }
  $payload | ConvertTo-Json -Depth 15 | Set-Content -LiteralPath (Join-Path $folder 'relatorio.json') -Encoding UTF8
  ConvertTo-OnsReportDocument -RootPath $Session.RootPath -Payload $payload -Mode text -Comparison $comparison | Set-Content -LiteralPath (Join-Path $folder 'relatorio.txt') -Encoding UTF8
  ConvertTo-OnsReportDocument -RootPath $Session.RootPath -Payload $payload -Mode html -Comparison $comparison | Set-Content -LiteralPath (Join-Path $folder 'relatorio.html') -Encoding UTF8
  $ticketSummary = ConvertTo-OnsTicketSummary -RootPath $Session.RootPath -Payload $payload -Comparison $comparison
  $ticketSummary | Set-Content -LiteralPath (Join-Path $folder 'resumo-chamado.txt') -Encoding UTF8
  return [pscustomobject]@{Folder = $folder; Summary = $payload.summary; TicketSummary = $ticketSummary}
}
