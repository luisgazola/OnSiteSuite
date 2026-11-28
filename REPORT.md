# Relatório — OnSiteSuite

**Data:** 28/11/2026 · **Versão:** 2.3.0 (branch `feat/evolucao-2.3.0`, a caminho do `main`)

## Estado

- PR #4 (refatoração, validação, CI e documentação) mesclado no `main` em 28/11/2026 (`168f832`).
- 2.3.0 reúne: templates de laudo compartilhados, Controllers modulares, Pester 6.2.0, JSON Schemas dos anexos USB,
  paridade de catálogo, 7 fluxos de troubleshooting e release pela CI ([CHANGELOG](CHANGELOG.md)).
- Relato privado de vulnerabilidades habilitado no GitHub.
- Homologação em hardware real: **não realizada**; roteiro em [docs/HOMOLOGACAO.md](docs/HOMOLOGACAO.md).

## Testes registrados

| Suíte | Onde | Resultado |
| :--- | :--- | :--- |
| `tests/run-linux.sh` | Local (Gentoo, Bash 5.3, jq 1.8.2) e CI (Ubuntu 24.04) | Verde |
| `tests/lint-linux.sh` (ShellCheck, severidade `info`) | Local (0.11.0) e CI (apt) | Verde |
| `tests/run-windows.ps1` (Pester 6.2.0, 109 testes) | Local (PowerShell 7.6.6 no Linux) e CI (`windows-2022`) | Verde localmente; CI no PR da 2.3.0 |
| `tests/lint-windows.ps1` (PSScriptAnalyzer 1.25.0) | Local e CI | Verde |
| Homologação em hardware real | — | Pendente |

## Pendências e riscos

| # | Item |
| :--- | :--- |
| 1 | Sem homologação em hardware real (Windows de usuário, impressoras, guilhotina, USB físico) |
| 2 | `release.yml` só roda de fato na primeira tag publicada (`v2.3.0`) |
| 3 | Entidades de aspas no HTML diferem entre plataformas (`&apos;` × `&#39;`); ambas válidas |
| 4 | Pacotes por distribuição, histórico de laudos, integração com ExcelsiorDesk e GUI seguem no [ROADMAP](docs/ROADMAP.md) |
