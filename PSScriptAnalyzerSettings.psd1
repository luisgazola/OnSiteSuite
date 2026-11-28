# Configuração do PSScriptAnalyzer para o código PowerShell do OnSiteSuite (src/windows e entradas).
# Usada por tests/lint-windows.ps1 e pela CI. Cada exclusão tem o motivo ao lado.
@{
  Severity = @('Error', 'Warning')
  ExcludeRules = @(
    # O projeto exige PowerShell 7, que lê UTF-8 sem BOM; o BOM só importa no Windows PowerShell 5.1.
    'PSUseBOMForUnicodeEncodedFile',
    # Interface de terminal: Views e o monitor USB interativo escrevem na tela por desenho.
    'PSAvoidUsingWriteHost',
    # Renomear funções internas (Resolve-OnsTests, Invoke-OnsDiagnostics...) mudaria a API sem ganho.
    'PSUseSingularNouns',
    # Funções New-* só montam objetos; ações físicas já exigem confirmação explícita (-YesPrint, -YesCut).
    'PSUseShouldProcessForStateChangingFunctions'
  )
}
