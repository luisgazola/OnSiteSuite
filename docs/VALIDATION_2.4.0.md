# Registro de validação — v2.4.0

Executado em 16/12/2026 no branch `feat/evolucao-2.4.0`, antes de commit e push (a CI ainda não rodou esta versão).

| Verificação | Estado | Evidência |
| :--- | :--- | :--- |
| Suíte Linux (`tests/run-linux.sh`) | Aprovada | Local: Gentoo, Bash 5.3.20, jq 1.8.2 |
| Uso diário Linux (`tests/daily-use-linux.sh`) | Aprovada, 81 asserções | Perfis, preferências, menu, resumo do chamado, histórico, `--open-last` (com `xdg-open` dublê) e comparação |
| ShellCheck (`tests/lint-linux.sh`) | Aprovada, 52 scripts | Local (ShellCheck 0.11.0) |
| Suíte Windows Pester (`tests/run-windows.ps1`) | Aprovada, 151 testes (eram 109) | Local (PowerShell 7.6.6 no Linux) |
| PSScriptAnalyzer 1.25.0 (`tests/lint-windows.ps1`) | Aprovada, 37 scripts | Local |
| `relatorio.json` com `perfil`/`comparacao` e `comparacao.json` contra JSON Schema 2020-12 | Aprovada | `PowerShell Test-Json` em `tests/daily-use-linux.sh` e `tests/windows/DailyUse.Tests.ps1` |
| Execução real no Linux (`--profile rapido`, `--history`, `--list-profiles`) | Aprovada | Notebook de desenvolvimento, sondagens passivas, sem rede externa |
| CI (`ubuntu-24.04` e `windows-2022`) | Pendente | Roda no PR desta versão |
| Windows real e homologação em hardware | Pendente | [HOMOLOGACAO.md](HOMOLOGACAO.md) |

Os testes automatizados usam dublês (sysfs, `lp`, `kgx`, `xdg-open`, CIM, spooler, `Read-Host`): o menu foi exercitado
com entradas simuladas, e não há validação do menu Windows num console real.
