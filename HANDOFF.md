# Passagem de trabalho — OnSiteSuite

**Atualizado em:** 28/11/2026

## Onde parou

Refatoração do lado Linux concluída e testada: validação de domínio em `src/linux/Domain/Validation.sh`,
constantes em `Constants.sh`, Controller dividido em etapas e quatro bugs corrigidos (ver `CHANGELOG.md`,
seção "Não lançado", e `docs/adr/0001-*`).

## Próximos passos

1. Integrar o branch `refactor/linux-domain-validation` (local, sem remoto) ao repositório `luisgazola/OnSiteSuite` quando autorizado.
2. Trocar os literais `2.2.0` dos testes pela leitura de `VERSION`.
3. Adicionar ShellCheck e CI (GitHub Actions) rodando `tests/run-linux.sh`.
4. Repetir a refatoração no PowerShell com Pester, num Windows com `pwsh` 7.4.6.
