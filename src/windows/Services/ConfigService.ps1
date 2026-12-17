# Preferências locais do técnico (fora do repositório): técnico padrão e pasta de laudos.
# Arquivo: $env:ONS_CONFIG_HOME\config.json, ou %APPDATA%\OnSiteSuite\config.json
# (fora do Windows: $XDG_CONFIG_HOME/onsitesuite ou ~/.config/onsitesuite). Nunca guarda segredos.
function Get-OnsConfigDirectory {
  if ($env:ONS_CONFIG_HOME) { return $env:ONS_CONFIG_HOME }
  if ($env:APPDATA) { return (Join-Path $env:APPDATA 'OnSiteSuite') }
  $base = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }
  return (Join-Path $base 'onsitesuite')
}
function Get-OnsConfigFile { return (Join-Path (Get-OnsConfigDirectory) 'config.json') }
function Test-OnsConfigKey([string]$Key) { return ($Key -cin @('technician', 'output')) }

function Read-OnsConfigDocument {
  $file = Get-OnsConfigFile
  if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return [ordered]@{} }
  try { $document = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json -AsHashtable -ErrorAction Stop }
  catch { return [ordered]@{} }
  if ($document -isnot [System.Collections.IDictionary]) { return [ordered]@{} }
  return $document
}

# Valor da chave, ou '' se o arquivo, a chave ou o valor forem inválidos.
function Get-OnsConfigValue([string]$Key) {
  if (-not (Test-OnsConfigKey $Key)) { throw "Chave de configuração desconhecida: $Key" }
  $value = (Read-OnsConfigDocument)[$Key]
  if ($value -isnot [string] -or -not (Test-OnsSessionText $value)) { return '' }
  return $value
}

# Grava a chave preservando as demais (arquivo temporário + troca).
function Set-OnsConfigValue([string]$Key, [string]$Value) {
  if (-not (Test-OnsConfigKey $Key)) { throw "Chave de configuração desconhecida: $Key" }
  if (-not (Test-OnsSessionText $Value)) { throw 'Valor de configuração inválido.' }
  $directory = Get-OnsConfigDirectory
  $null = New-Item -ItemType Directory -Path $directory -Force
  $document = Read-OnsConfigDocument
  $document[$Key] = $Value
  $temporary = Join-Path $directory ('.config.' + [guid]::NewGuid().ToString('N'))
  $document | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $temporary -Encoding UTF8
  Move-Item -LiteralPath $temporary -Destination (Get-OnsConfigFile) -Force
}
