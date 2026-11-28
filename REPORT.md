# Relatório — OnSiteSuite

**Data:** 28/11/2026 · **Versão:** 2.2.0 (refatoração Linux ainda não lançada)

## Estado

- Linux: suíte completa verde (`bash tests/run-linux.sh`), incluindo 89 asserções novas de unidade e regressão.
- ShellCheck 0.11.0 limpo (severidade `info`) em 41 scripts: `bash tests/lint-linux.sh`.
- CI do PR #4 verde: Linux (ShellCheck + suíte + JSON Schema 2020-12) e Windows (5 testes mockados em PowerShell 7.6). A primeira execução revelou e corrigiu um bug no monitor USB Windows.
- PR #4 (`refactor/linux-domain-validation` → `main`) aberto em `luisgazola/OnSiteSuite`, aguardando revisão.

## Pendências e riscos

| # | Item |
| :--- | :--- |
| 1 | Sem PSScriptAnalyzer na CI |
| 2 | Testes Windows (`*.ps1`) ainda fixam `2.2.0`; validações duplicadas e regex de fila diferente do Linux não refatoradas; sem homologação em hardware Windows real |
| 3 | Falta o conjunto de documentação do workspace (README.en-US, NOTICE, MAINTAINERS) |
