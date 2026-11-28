# Relatório — OnSiteSuite

**Data:** 28/11/2026 · **Versão:** 2.2.0 (refatoração Linux ainda não lançada)

## Estado

- Linux: suíte completa verde (`bash tests/run-linux.sh`), incluindo 89 asserções novas de unidade e regressão.
- ShellCheck 0.11.0 limpo (severidade `info`) em 41 scripts: `bash tests/lint-linux.sh`.
- Windows: código não alterado nesta rodada e não executado (sem `pwsh` no ambiente).
- Git local: `main` = ZIP original (commit `1ea421c`); refatoração no branch `refactor/linux-domain-validation`, sem remoto configurado.

## Pendências e riscos

| # | Item |
| :--- | :--- |
| 1 | Sem PSScriptAnalyzer; a CI (`.github/workflows/ci.yml`) só roda quando houver remoto no GitHub |
| 2 | Testes Windows (`*.ps1`) ainda fixam `2.2.0`. Windows: mesmas classes de problema (validações duplicadas, nome de fila com regex diferente do Linux) não revisadas com execução real |
| 3 | Falta o conjunto de documentação do workspace (README.en-US, NOTICE, MAINTAINERS) |
| 4 | Validação por JSON Schema só roda com `python3 -m jsonschema` instalado |
