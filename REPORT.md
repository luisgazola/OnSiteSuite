# Relatório — OnSiteSuite

**Data:** 28/11/2026 · **Versão:** 2.2.0 (alterações não lançadas no branch `refactor/linux-domain-validation`)

## Estado

- PR [#4](https://github.com/luisgazola/OnSiteSuite/pull/4) (`refactor/linux-domain-validation` → `main`) aberto em `luisgazola/OnSiteSuite`, aguardando revisão.
- Linux: suíte completa verde localmente (`bash tests/run-linux.sh`) e na CI (Ubuntu 24.04), incluindo validação do contrato contra o JSON Schema 2020-12 na CI.
- Lint: ShellCheck 0.11.0 limpo (severidade `info`) nos scripts Linux; PSScriptAnalyzer 1.25.0 limpo (Error/Warning) nos 28 scripts PowerShell, com exclusões justificadas em `PSScriptAnalyzerSettings.psd1`.
- Windows: testes mockados verdes na CI (`windows-2022`, PowerShell 7.6) no commit `a87d834`, incluindo `tests/validation-windows.ps1` (35 asserções). Os mesmos testes também passam localmente no Linux com PowerShell 7.6.6 (`app-shells/pwsh`).
- Documentação no padrão do workspace: README pt-BR/en-US, NOTICE, MAINTAINERS, CONTRIBUTING, SECURITY, CODE_OF_CONDUCT, AGENTS, REPORT, HANDOFF e ADRs 0001–0002.

## Testes registrados

| Suíte | Onde | Resultado |
| :--- | :--- | :--- |
| `tests/run-linux.sh` (16 arquivos) | Local (Gentoo, Bash 5.3, jq 1.8.2) e CI | Verde |
| `tests/lint-linux.sh` | Local (ShellCheck 0.11.0) e CI (ShellCheck do apt) | Verde |
| `tests/lint-windows.ps1` | Local (PSScriptAnalyzer 1.25.0); CI a partir deste envio | Verde localmente |
| `tests/run-windows.ps1` (6 arquivos) | CI (`windows-2022`) e local (Gentoo, PowerShell 7.6.6) | Verde |
| Hardware real (impressoras, guilhotina, USB, Windows) | — | Não realizado |

## Pendências e riscos

| # | Item |
| :--- | :--- |
| 1 | Relato privado de vulnerabilidades desligado no GitHub; o `SECURITY.md` orienta pedir canal privado |
| 2 | Sem Pester; os testes Windows são scripts com `throw` |
| 3 | Sem homologação em hardware real (impressoras, guilhotina, USB físico, Windows) |
| 4 | Badge de CI no README só faz sentido após o merge no `main` |
| 5 | `scripts/publish-github.sh` aceita apenas a versão 2.2.0 e faz push/tag; revisar antes da próxima release |
