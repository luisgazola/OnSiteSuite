# Relatório — OnSiteSuite

**Data:** 28/11/2026 · **Versão:** 2.2.0 (refatoração Linux ainda não lançada)

## Estado

- Linux: suíte completa verde (`bash tests/run-linux.sh`), incluindo 89 asserções novas de unidade e regressão.
- ShellCheck 0.11.0 limpo (severidade `info`) em 41 scripts: `bash tests/lint-linux.sh`.
- Windows: código não alterado nesta rodada e não executado (sem `pwsh` no ambiente).
- Branch `refactor/linux-domain-validation` publicado em `luisgazola/OnSiteSuite` (público), sobre o `main` `1ea421c`; sem PR aberto.

## Pendências e riscos

| # | Item |
| :--- | :--- |
| 1 | Sem PSScriptAnalyzer; a CI (`.github/workflows/ci.yml`) só roda em pull request ou push no `main`: ainda não executou |
| 2 | Testes Windows (`*.ps1`) ainda fixam `2.2.0`. Windows: mesmas classes de problema (validações duplicadas, nome de fila com regex diferente do Linux) não revisadas com execução real |
| 3 | Falta o conjunto de documentação do workspace (README.en-US, NOTICE, MAINTAINERS) |
| 4 | Validação por JSON Schema só roda com `python3 -m jsonschema` instalado |
