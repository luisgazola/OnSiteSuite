# Passagem de trabalho — OnSiteSuite

**Atualizado em:** 28/11/2026

## Onde parou

Refatoração do lado Linux concluída e testada: validação de domínio em `src/linux/Domain/Validation.sh`,
constantes em `Constants.sh`, Controller dividido em etapas, quatro bugs corrigidos, ShellCheck limpo e CI configurada (ver `CHANGELOG.md`,
seção "Não lançado", e `docs/adr/0001-*`).

## Próximos passos

1. Revisar e mesclar o PR #4 (CI verde nos dois jobs).
2. Repetir a refatoração no PowerShell com Pester, num Windows com `pwsh` 7.4.6.
