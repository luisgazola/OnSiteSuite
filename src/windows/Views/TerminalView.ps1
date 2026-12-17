# View: somente apresentação, leitura do terminal e feedback.
function Show-OnsCatalog([object[]]$Catalog) { $Catalog | Format-Table id,title,kind -AutoSize }
function Show-OnsProgress([string]$Id,[string]$Title) { Write-Host "[$Id] $Title" -ForegroundColor Cyan }
function Show-OnsMessage([string]$Message) { Write-Host $Message }
function Show-OnsCompleted([object]$Report) {
  Write-Host ''
  Write-Host $Report.TicketSummary
  Write-Host "`nRelatórios gerados em:`n$($Report.Folder)" -ForegroundColor Green
}
function Show-OnsProfiles([object[]]$Profiles) { $Profiles | Format-Table id,title,tests -AutoSize }
function Show-OnsSessionDetails([object]$Options) {
  $show = { param($value) if ($value) { $value } else { '-' } }
  Write-Host ("`nAtendimento: cliente={0} | chamado={1} | técnico={2}" -f (& $show $Options.Client), (& $show $Options.Ticket), (& $show $Options.Technician))
}
function Show-OnsHistory([string]$Output, [object[]]$Entries) {
  if (@($Entries).Count -eq 0) { Write-Host "Nenhum laudo encontrado em $Output."; return }
  Write-Host "`nÚltimos laudos em ${Output}:"
  $number = 0
  foreach ($entry in $Entries) {
    $number++
    $ticket = if ($entry.Ticket) { $entry.Ticket } else { '-' }
    $client = if ($entry.Client) { $entry.Client } else { '-' }
    Write-Host ('{0,2}. {1} | chamado: {2} | cliente: {3} | OK {4} · Atenção {5} · Falhas {6}' -f $number, $entry.CreatedAt, $ticket, $client, $entry.Ok, $entry.Attention, $entry.Failures)
    Write-Host "    $($entry.Folder)"
  }
}

# Menu de testes. Devolve Action (tests, usb, print, details, history), Tests (seleção atual, em
# toda ação) e Profile (perfil aplicado; vazio se a seleção foi alterada à mão).
function Read-OnsWindowsSelection {
 param([object[]]$Catalog,[string]$Version,[object[]]$Profiles = @(),[string]$Current = '',[string]$CurrentProfile = '')
 $chosen = New-Object 'System.Collections.Generic.List[string]'
 if ($Current) { foreach ($id in $Current.Split(',')) { if ($id.Trim()) { $chosen.Add($id.Trim()) } } }
 else { foreach ($t in @($Catalog | Where-Object { $_.kind -eq 'read-only' })) { $chosen.Add($t.id) } }
 $selectedProfile = $CurrentProfile
 $result = { param($action) [pscustomobject]@{Cancelled=$false;Action=$action;Tests=(@($Catalog | Where-Object { $chosen.Contains($_.id) } | ForEach-Object { $_.id }) -join ',');Profile=$selectedProfile} }
 while ($true) {
   $title = if ($selectedProfile) { " | perfil: $selectedProfile" } else { '' }
   Write-Host "`n--- MENU DE TESTES | OnSiteSuite v$Version$title ---" -ForegroundColor Cyan
   for ($i=0; $i -lt $Catalog.Count; $i++) {
     $t = $Catalog[$i]
     $mark = if ($chosen.Contains($t.id)) { 'x' } else { ' ' }
     Write-Host ('{0,2}. [{1}] {2}' -f ($i+1),$mark,$t.title)
   }
   Write-Host 'F: perfis | A: todos passivos | D: dados do atendimento | R: executar | H: histórico'
   $answer = (Read-Host 'Número: alternar; U: monitor USB; P: imprimir; Q: sair').Trim()
   if ($answer -match '^[rR]$') { return (& $result 'tests') }
   if ($answer -match '^[uU]$') { return (& $result 'usb') }
   if ($answer -match '^[pP]$') { return (& $result 'print') }
   if ($answer -match '^[dD]$') { return (& $result 'details') }
   if ($answer -match '^[hH]$') { return (& $result 'history') }
   if ($answer -match '^[qQ]$') { return [pscustomobject]@{Cancelled=$true;Action='';Tests='';Profile=''} }
   if ($answer -match '^[fF]$') {
     $picked = Read-OnsWindowsProfile -Profiles $Profiles
     if ($picked) {
       $selectedProfile = $picked.id
       $chosen.Clear()
       foreach ($id in ([string]$picked.tests).Split(',')) { $chosen.Add($id) }
     }
     continue
   }
   if ($answer -match '^[aA]$') {
     $selectedProfile = ''
     $chosen.Clear()
     foreach ($t in $Catalog) { if ($t.kind -eq 'read-only') { $chosen.Add($t.id) } }
     continue
   }
   $n = 0
   if ([int]::TryParse($answer,[ref]$n) -and $n -ge 1 -and $n -le $Catalog.Count) {
     $id = $Catalog[$n-1].id
     $selectedProfile = ''
     if ($chosen.Contains($id)) { $null = $chosen.Remove($id) } else { $chosen.Add($id) }
   } else { Write-Host 'Opção inválida.' -ForegroundColor Yellow }
 }
}

# Lista os perfis e devolve o escolhido, ou $null.
function Read-OnsWindowsProfile([object[]]$Profiles) {
  Write-Host "`nPerfis de atendimento:" -ForegroundColor Cyan
  for ($i = 0; $i -lt $Profiles.Count; $i++) { Write-Host ('{0,2}. {1,-26} {2}' -f ($i + 1), $Profiles[$i].title, $Profiles[$i].description) }
  $answer = (Read-Host 'Perfil (número; ENTER = voltar)').Trim()
  $n = 0
  if ([int]::TryParse($answer, [ref]$n) -and $n -ge 1 -and $n -le $Profiles.Count) { return $Profiles[$n - 1] }
  if ($answer) { Write-Host 'Perfil inválido.' -ForegroundColor Yellow }
  return $null
}

# Cliente, chamado, técnico e serial. ENTER mantém o valor atual; "-" apaga.
function Read-OnsWindowsSessionDetails([object]$Current) {
  $values = [ordered]@{Client = [string]$Current.Client; Ticket = [string]$Current.Ticket; Technician = [string]$Current.Technician; Serial = [string]$Current.Serial}
  $labels = [ordered]@{Client = 'Cliente'; Ticket = 'Chamado/OS'; Technician = 'Técnico'; Serial = 'Serial informado'}
  Write-Host "`nDados do atendimento (ENTER mantém; `"-`" apaga):" -ForegroundColor Cyan
  foreach ($key in @($labels.Keys)) {
    while ($true) {
      $answer = Read-Host "$($labels[$key]) [$($values[$key])]"
      if ([string]::IsNullOrEmpty($answer)) { break }
      if ($answer -eq '-') { $answer = '' }
      if (Test-OnsSessionText $answer) { $values[$key] = $answer; break }
      Write-Host 'Texto inválido (até 200 caracteres, sem caracteres de controle).' -ForegroundColor Yellow
    }
  }
  $save = $false
  if ($values.Technician -and $values.Technician -cne [string]$Current.Technician) {
    $save = ((Read-Host 'Salvar este técnico como padrão neste computador? [s/N]').Trim() -match '^[sS]$')
  }
  return [pscustomobject]@{Client = $values.Client; Ticket = $values.Ticket; Technician = $values.Technician; Serial = $values.Serial; SaveTechnician = $save}
}

# Lista os sintomas de config/troubleshooting-flows.json; aceita número ou texto (ENTER = pular).
function Read-OnsWindowsSymptom([string]$RootPath) {
  $flows = Get-Content -LiteralPath (Join-Path $RootPath 'config/troubleshooting-flows.json') -Raw -Encoding UTF8 | ConvertFrom-Json -AsHashtable
  $keys = @($flows.Keys | Sort-Object -CaseSensitive)
  Write-Host "`nSintoma relatado pelo cliente:" -ForegroundColor Cyan
  for ($i = 0; $i -lt $keys.Count; $i++) { Write-Host ('{0,2}. {1}' -f ($i + 1), ($keys[$i] -replace '_', ' ')) }
  $answer = (Read-Host 'Sintoma (número ou texto; ENTER = pular)').Trim()
  $n = 0
  if ([int]::TryParse($answer, [ref]$n) -and $n -ge 1 -and $n -le $keys.Count) { return $keys[$n - 1] }
  return $answer
}

function Read-OnsWindowsChecklist([string[]]$Items) {
  $answers = New-Object 'System.Collections.Generic.List[object]'
  foreach ($item in $Items) {
    do { $answer = (Read-Host "$item [S/N/NA]").Trim().ToUpperInvariant() } while ($answer -cnotin @('S','N','NA'))
    $answers.Add([pscustomobject]@{Item=$item;Resultado=$answer})
  }
  return $answers.ToArray()
}

function Read-OnsWindowsPrintOptions {
  Write-Host 'Filas disponíveis:' -ForegroundColor Cyan
  if (Get-Command Get-Printer -ErrorAction SilentlyContinue) {
    Get-Printer -ErrorAction SilentlyContinue | Select-Object Name,DriverName | Format-Table -AutoSize
  }
  $queue=(Read-Host 'Nome da fila (vazio cancela)').Trim()
  if (-not $queue) { return [pscustomobject]@{Cancelled=$true} }
  $text=(Read-Host 'Quantidade [1/3/5 ou 1..100]').Trim()
  $number=0
  if (-not (Test-OnsPrintQueueName $queue)) {Write-Warning 'Nome de fila inválido.';return [pscustomobject]@{Cancelled=$true}}
  if (-not [int]::TryParse($text,[ref]$number) -or -not (Test-OnsPrintCount $number)) {Write-Warning 'Quantidade inválida.';return [pscustomobject]@{Cancelled=$true}}
  $brand=(Read-Host 'Marca (ENTER = não identificado)').Trim()
  $model=(Read-Host 'Modelo (ENTER = não identificado)').Trim()
  if (-not $brand) {$brand='Não identificado'}
  if (-not $model) {$model='Não identificado'}
  $raw=((Read-Host 'Impressora comprovadamente compatível com ESC/POS RAW? [s/N]').Trim() -match '^[sS]$')
  $cut=$false
  if ($raw) { $cut=((Read-Host 'Possui guilhotina ESC/POS? Cortar após cada impressão? [s/N]').Trim() -match '^[sS]$') }
  Write-Warning "Serão enviados $number comprovantes REAIS para $queue. Corte ESC/POS: $cut."
  if ((Read-Host 'Autoriza impressão? Digite SIM') -cne 'SIM') {return [pscustomobject]@{Cancelled=$true}}
  return [pscustomobject]@{Cancelled=$false;Queue=$queue;Count=$number;Brand=$brand;Model=$model;Raw=$raw;Cut=$cut}
}
