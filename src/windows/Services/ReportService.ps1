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

# Renderiza o laudo em 'html' ou 'text'.
function ConvertTo-OnsReportDocument([string]$RootPath, [System.Collections.IDictionary]$Payload, [ValidateSet('html', 'text')][string]$Mode) {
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
  return ConvertTo-OnsTemplateText -Template $page -Fields (Get-OnsReportPageFields $Payload) -Mode $Mode -Raw @{secoes = (@($sections) -join "`n")}
}

function Write-OnsWindowsReport {
  param([object]$Session, [object[]]$Results)
  $stamp = (Get-Date).ToUniversalTime()
  $folder = New-OnsReportFolder -RootPath $Session.RootPath -Output $Session.Output -Ticket $Session.Ticket -Stamp $stamp
  $payload = New-OnsReportPayload -Session $Session -Results @($Results) -Stamp $stamp
  $payload | ConvertTo-Json -Depth 15 | Set-Content -LiteralPath (Join-Path $folder 'relatorio.json') -Encoding UTF8
  ConvertTo-OnsReportDocument -RootPath $Session.RootPath -Payload $payload -Mode text | Set-Content -LiteralPath (Join-Path $folder 'relatorio.txt') -Encoding UTF8
  ConvertTo-OnsReportDocument -RootPath $Session.RootPath -Payload $payload -Mode html | Set-Content -LiteralPath (Join-Path $folder 'relatorio.html') -Encoding UTF8
  return [pscustomobject]@{Folder = $folder; Summary = $payload.summary}
}
