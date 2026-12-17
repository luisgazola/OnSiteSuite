# Regras de validação de entrada (puras, sem I/O): fonte única para Controller, Services e Views.
# Equivalente a src/linux/Domain/Validation.sh. Diferença intencional: nomes de fila Windows
# aceitam espaço ("Minha Impressora"); no CUPS o nome da fila não tem espaços.

# Limites dentro das funções (sem $script:), pois os módulos são carregados por dot-source.
function Test-OnsPrintQueueName([string]$Name) { return $Name -cmatch '^(?=.*\S)[A-Za-z0-9._ -]+$' }
function Test-OnsPrintCount([int]$Count) { return ($Count -ge 1 -and $Count -le 100) }
function Test-OnsUsbSamples([int]$Samples) { return ($Samples -ge 0 -and $Samples -le 100000) }
function Test-OnsUsbInterval([double]$Seconds) { return ($Seconds -ge 0.2 -and $Seconds -le 60) }
function Test-OnsCutMode([string]$Mode) { return ($Mode -cin @('full','partial')) }

# Aceita espaços ao redor das vírgulas ("system, cpu"), como Resolve-OnsTests sempre aceitou.
function Test-OnsTestList([string]$Tests) {
  $compact = ($Tests -replace '\s*,\s*', ',').Trim()
  return $compact -cmatch '^[a-z_]+(,[a-z_]+)*$'
}

# Converte texto livre em chave de fluxo: "  Notebook Lento " -> notebook_lento.
function ConvertTo-OnsSymptomKey([string]$Symptom) {
  $decomposed = ([string]$Symptom).Normalize([Text.NormalizationForm]::FormD)
  $ascii = -join ($decomposed.ToCharArray() | Where-Object {
    [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne [Globalization.UnicodeCategory]::NonSpacingMark
  })
  $key = (($ascii.ToLowerInvariant()) -replace '[^a-z0-9]+', '_').Trim('_')
  switch -CaseSensitive ($key) {
    { $_ -in @('lento','lentidao','notebook_lento','computador_lento') } { return 'notebook_lento' }
    { $_ -in @('wifi','wi_fi','rede','sem_rede','sem_internet') } { return 'sem_internet' }
    { $_ -in @('impressora','nao_imprime','sem_impressao','impressao') } { return 'sem_impressao' }
    { $_ -in @('audio','som','sem_som','sem_audio') } { return 'sem_audio' }
    { $_ -in @('tela','video','monitor','sem_video','tela_com_problema') } { return 'tela_com_problema' }
    { $_ -in @('disco','disco_cheio','sem_espaco','armazenamento_cheio') } { return 'disco_cheio' }
    default { return $key }
  }
}

# Perfil de atendimento (config/profiles.json): minúsculas, dígitos e "_", começando por letra.
function Test-OnsProfileId([string]$Id) { return $Id -cmatch '^[a-z][a-z0-9_]{0,31}$' }

# Dados do atendimento (cliente, chamado, técnico, serial): até 200 caracteres, sem controle.
function Test-OnsSessionText([string]$Text) {
  return ($Text.Length -le 200 -and $Text -notmatch '\p{Cc}')
}
