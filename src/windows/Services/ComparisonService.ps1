# Comparação antes/depois entre dois laudos completos (relatorio.json, schemaVersion 2.0).
# Mesmas regras de src/linux/Services/ComparisonService.sh.
# Gravidade: FALHA 3, ATENCAO 2, INCONCLUSIVO 1, OK e NAO_SUPORTADO 0.

function Read-OnsReportReference([string]$Path) {
  try { $report = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop } catch { return $null }
  $tests = Get-OnsMember $report 'tests'
  if ((Get-OnsMember $report 'product') -ne 'OnSiteSuite' -or (Get-OnsMember $report 'schemaVersion') -ne '2.0' -or $tests -isnot [array]) {
    return $null
  }
  return $report
}

function Get-OnsStatusRank([object]$Status) {
  switch -CaseSensitive ([string]$Status) { 'FALHA' { return 3 } 'ATENCAO' { return 2 } 'INCONCLUSIVO' { return 1 } default { return 0 } }
}

function Get-OnsStatusChange([object]$Before, [object]$After) {
  if ($null -eq $Before) { return 'novo' }
  if ($null -eq $After) { return 'ausente' }
  if ($Before -ceq $After) { return 'igual' }
  $difference = (Get-OnsStatusRank $After) - (Get-OnsStatusRank $Before)
  if ($difference -lt 0) { return 'melhorou' }
  if ($difference -gt 0) { return 'piorou' }
  return 'alterado'
}

function Get-OnsTestIndex([object[]]$Tests) {
  $index = [ordered]@{}
  foreach ($test in $Tests) { if (-not $index.Contains([string]$test.id)) { $index[[string]$test.id] = $test } }
  return $index
}

function New-OnsReportComparison {
  param([object]$Reference, [System.Collections.IDictionary]$Current, [string]$ReferencePath, [datetime]$Stamp)
  $before = Get-OnsTestIndex @($Reference.tests)
  $after = Get-OnsTestIndex @($Current.tests)
  $ids = @($after.Keys) + @($before.Keys | Where-Object { -not $after.Contains($_) })
  $tests = foreach ($id in $ids) {
    $old = $before[$id]; $new = $after[$id]
    $oldStatus = if ($old) { [string]$old.status } else { $null }
    $newStatus = if ($new) { [string]$new.status } else { $null }
    [ordered]@{
      id = $id; title = if ($new) { [string]$new.title } else { [string]$old.title }
      before = $oldStatus; after = $newStatus; change = (Get-OnsStatusChange $oldStatus $newStatus)
    }
  }
  $tests = @($tests)
  $summary = [ordered]@{}
  foreach ($kind in 'melhorou', 'piorou', 'igual', 'alterado', 'novo', 'ausente') {
    $summary[$kind] = @($tests | Where-Object { $_.change -ceq $kind }).Count
  }
  $referenceService = Get-OnsMember $Reference 'atendimento'
  $referenceHost = [string](Get-OnsMember $Reference 'host')
  return [ordered]@{
    schemaVersion = '1.0'; product = 'OnSiteSuite'; comparisonType = 'report'; createdAt = $Stamp.ToString('yyyy-MM-ddTHH:mm:ssZ')
    reference = [ordered]@{
      file = $ReferencePath; createdAt = ConvertTo-OnsIsoText (Get-OnsMember $Reference 'createdAt')
      host = $referenceHost; chamado = [string](Get-OnsMember $referenceService 'chamado')
    }
    current = [ordered]@{createdAt = $Current.createdAt; host = [string]$Current.host; chamado = [string]$Current.atendimento.chamado}
    sameHost = ($referenceHost -ceq [string]$Current.host)
    summary = $summary
    tests = $tests
  }
}
