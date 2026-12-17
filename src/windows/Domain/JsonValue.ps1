# Leitura tolerante de objetos vindos de JSON (ConvertFrom-Json) ou de dicionários, sob StrictMode.

# Valor da propriedade/chave, ou $null quando ausente (StrictMode lança erro em membro inexistente).
function Get-OnsMember([object]$InputObject, [string]$Name) {
  if ($null -eq $InputObject) { return $null }
  if ($InputObject -is [System.Collections.IDictionary]) {
    if ($InputObject.Contains($Name)) { return $InputObject[$Name] }
    return $null
  }
  $property = $InputObject.PSObject.Properties[$Name]
  if ($property) { return $property.Value }
  return $null
}

# ConvertFrom-Json do PowerShell 7.4 transforma datas ISO 8601 em [datetime]; o contrato usa texto UTC.
function ConvertTo-OnsIsoText([object]$Value) {
  if ($null -eq $Value) { return '' }
  if ($Value -is [datetime]) { return $Value.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ') }
  return [string]$Value
}
