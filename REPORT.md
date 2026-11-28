# Relatório — OnSiteSuite

**Data:** 28/11/2026 · **Versão:** 2.2.0 (refatoração Linux ainda não lançada)

## Estado

- Linux: suíte completa verde (`bash tests/run-linux.sh`), incluindo 89 asserções novas de unidade e regressão.
- Windows: código não alterado nesta rodada e não executado (sem `pwsh` no ambiente).
- Git local: `main` = ZIP original (commit `1ea421c`); refatoração no branch `refactor/linux-domain-validation`, sem remoto configurado.

## Pendências e riscos

| # | Item |
| :--- | :--- |
| 1 | Testes fixam a versão `2.2.0` em literais; uma troca de versão quebra a suíte |
| 2 | Sem ShellCheck nem PSScriptAnalyzer no ambiente/CI |
| 3 | Windows: mesmas classes de problema (validações duplicadas, nome de fila com regex diferente do Linux) não revisadas com execução real |
| 4 | Falta o conjunto de documentação do workspace (README.en-US, NOTICE, MAINTAINERS) |
| 5 | Validação por JSON Schema só roda com `python3 -m jsonschema` instalado |
