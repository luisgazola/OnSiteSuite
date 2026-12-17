# Perfis de atendimento (config/profiles.json): conjuntos prontos de testes do catálogo.
function Get-OnsProfiles([string]$RootPath) {
  $file = Join-Path $RootPath 'config/profiles.json'
  return @((Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop).profiles)
}

# Testes do perfil, ou $null se o perfil não existe.
function Get-OnsProfileTests([object[]]$Profiles, [string]$Id) {
  $found = @($Profiles | Where-Object { $_.id -ceq $Id } | Select-Object -First 1)
  if ($found.Count -eq 0) { return $null }
  return [string]$found[0].tests
}
