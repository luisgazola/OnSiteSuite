# Contrato único, independente do terminal.
function Get-OnsCatalog([string]$RootPath) {
  $file = Join-Path $RootPath 'config/tests.json'
  $doc = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
  return @($doc.tests)
}
function Resolve-OnsTests {
  param([object[]]$Catalog,[string]$Tests,[bool]$All)
  if ($All) { $Tests = (@($Catalog | Where-Object { $_.kind -eq 'read-only' } | ForEach-Object { $_.id }) -join ',') }
  if ([string]::IsNullOrWhiteSpace($Tests)) {
    $Tests = 'system,cpu,memory,storage,battery,network,usb,printer,drivers,security'
  }
  if (-not (Test-OnsTestList $Tests)) { throw "Lista de testes inválida: $Tests (use ids separados por vírgula, ex.: system,cpu)" }
  $ids = @($Tests.Split(',') | ForEach-Object { $_.Trim() })
  $known = @($Catalog | ForEach-Object { $_.id })
  foreach ($id in $ids) { if ($id -notin $known) { throw "Teste desconhecido: $id" } }
  return $ids
}
