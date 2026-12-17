# Relatório — OnSiteSuite

**Data:** 16/12/2026 · **Versão:** 2.4.0 (branch `feat/evolucao-2.4.0`, ainda não commitado)

## Estado

- 2.3.0 publicada no `main` (PR #5, `63bbe54`).
- 2.4.0 "uso diário" implementada nas duas plataformas: perfis de atendimento, dados do atendimento e técnico padrão
  pelo menu, sintoma pelo menu, resumo do chamado com pendências, histórico/abrir último laudo e comparação
  antes/depois de laudos ([CHANGELOG](CHANGELOG.md), [ADR 0004](docs/adr/0004-uso-diario-perfis-preferencias-e-comparacao.md)).
- Correções: fluxo por sintoma pelo menu (sempre `INCONCLUSIVO`), colisão de pasta de laudo no mesmo segundo (Linux)
  e menu sem testes marcados.
- Homologação em hardware real: **não realizada**; roteiro em [docs/HOMOLOGACAO.md](docs/HOMOLOGACAO.md).

## Testes registrados

| Suíte | Onde | Resultado |
| :--- | :--- | :--- |
| `tests/run-linux.sh` (inclui `daily-use-linux.sh`, 81 asserções) | Local (Gentoo, Bash 5.3, jq 1.8.2) | Verde |
| `tests/lint-linux.sh` (ShellCheck 0.11.0) | Local | Verde |
| `tests/run-windows.ps1` (Pester 6.2.0, 151 testes) | Local (PowerShell 7.6.6 no Linux) | Verde |
| `tests/lint-windows.ps1` (PSScriptAnalyzer 1.25.0) | Local | Verde |
| CI | — | Pendente (sem push) |
| Homologação em hardware real | — | Pendente |

## Pendências e riscos

| # | Item |
| :--- | :--- |
| 1 | Sem commit, push, PR nem CI da 2.4.0 |
| 2 | Menu Windows testado só com `Read-Host` dublê; falta uso num console Windows real |
| 3 | Sem homologação em hardware real (Windows de usuário, impressoras, guilhotina, USB físico) |
| 4 | `NAO_SUPORTADO` tem gravidade 0 na comparação: `INCONCLUSIVO` → `NAO_SUPORTADO` aparece como `melhorou` (ADR 0004) |
