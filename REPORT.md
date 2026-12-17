# Relatório — OnSiteSuite

**Data:** 16/12/2026 · **Versão:** 2.4.0 (publicada: PR [#8](https://github.com/luisgazola/OnSiteSuite/pull/8) no `main` em `6ad8894`, tag `v2.4.0`, [release](https://github.com/luisgazola/OnSiteSuite/releases/tag/v2.4.0))

## Estado

- 2.3.0 publicada no `main` (PR #5, `63bbe54`).
- 2.4.0 "uso diário" implementada nas duas plataformas: perfis de atendimento, dados do atendimento e técnico padrão
  pelo menu, sintoma pelo menu, resumo do chamado com pendências, histórico/abrir último laudo e comparação
  antes/depois de laudos ([CHANGELOG](CHANGELOG.md), [ADR 0004](docs/adr/0004-uso-diario-perfis-preferencias-e-comparacao.md)).
- Correções: fluxo por sintoma pelo menu (sempre `INCONCLUSIVO`), colisão de pasta de laudo no mesmo segundo (Linux)
  e menu sem testes marcados.
- Pacote de campo: `scripts/package.sh` gera o `.zip`/`.tar.gz` da release só com o necessário para executar (77 de
  149 arquivos) e um `LEIA-ME.txt`; sem testes, docs de desenvolvimento nem `AGENTS.md`/`CLAUDE.md`. A release da CI
  passa a usá-lo.
- O branch integrou o `main` (README padronizado do PR #6); as novidades da 2.4.0 foram para `docs/GUIA.md` e
  `docs/GUIDE.en-US.md`.
- Homologação em hardware real: **não realizada**; roteiro em [docs/HOMOLOGACAO.md](docs/HOMOLOGACAO.md).

## Testes registrados

| Suíte | Onde | Resultado |
| :--- | :--- | :--- |
| `tests/run-linux.sh` (inclui `daily-use-linux.sh`, 81 asserções) | Local (Gentoo, Bash 5.3, jq 1.8.2) | Verde |
| `tests/package-linux.sh` (43 asserções; extrai e executa o pacote) | Local | Verde |
| `OnSiteSuite.ps1 -ListProfiles` a partir do `.zip` extraído | Local (PowerShell 7.6.6 no Linux) | OK |
| `tests/lint-linux.sh` (ShellCheck 0.11.0) | Local | Verde |
| `tests/run-windows.ps1` (Pester 6.2.0, 151 testes) | Local (PowerShell 7.6.6 no Linux) | Verde |
| `tests/lint-windows.ps1` (PSScriptAnalyzer 1.25.0) | Local | Verde |
| CI | PR #8 e tag `v2.4.0` (`ubuntu-24.04`, `windows-2022`) | Verde |
| Release publicada | Assets baixados: `SHA256SUMS` confere; sem `tests/`, `docs/`, `AGENTS.md`/`CLAUDE.md`; `onsite.sh --profile rapido` roda do `.tar.gz` extraído | OK |
| Homologação em hardware real | — | Pendente |

## Pendências e riscos

| # | Item |
| :--- | :--- |
| 1 | Pacote de campo ainda não usado num Windows real (só `-ListProfiles` via PowerShell no Linux) |
| 2 | Menu Windows testado só com `Read-Host` dublê; falta uso num console Windows real |
| 3 | Sem homologação em hardware real (Windows de usuário, impressoras, guilhotina, USB físico) |
| 4 | `NAO_SUPORTADO` tem gravidade 0 na comparação: `INCONCLUSIVO` → `NAO_SUPORTADO` aparece como `melhorou` (ADR 0004) |
