# Registro de validação — v2.3.0

| Verificação | Estado | Evidência |
| :--- | :--- | :--- |
| Suíte Linux (`tests/run-linux.sh`) | Aprovada | Local (Gentoo, Bash 5.3, jq 1.8.2) e CI (Ubuntu 24.04) |
| ShellCheck (`tests/lint-linux.sh`) | Aprovada, severidade `info` | Local (ShellCheck 0.11.0) e CI |
| Suíte Windows Pester (`tests/run-windows.ps1`) | Aprovada, 109 testes | Local (PowerShell 7.6.6 no Linux) e CI (`windows-2022`) |
| PSScriptAnalyzer 1.25.0 (`tests/lint-windows.ps1`) | Aprovada, Error/Warning | Local e CI |
| Laudo e anexos USB contra JSON Schema 2020-12 | Aprovada | `tests/contract-linux.sh`, `tests/usb-analysis-linux.sh`, `tests/windows/*.Tests.ps1` |
| Homologação em hardware real | Pendente | [HOMOLOGACAO.md](HOMOLOGACAO.md) |

Os testes automatizados usam dublês (sysfs, `lp`, `kgx`, CIM, spooler): não comprovam impressão, corte, USB físico
nem o comportamento num Windows de usuário.
