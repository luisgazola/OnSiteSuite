# Passagem de trabalho — OnSiteSuite

**Atualizado em:** 16/12/2026

## Onde parou

A 2.4.0 ("uso diário") está no branch `feat/evolucao-2.4.0`, com PR [#8](https://github.com/luisgazola/OnSiteSuite/pull/8)
aberto (main já integrado). Inclui o pacote de campo (`scripts/package.sh`, usado pela `release.yml`).
Resumo em `CHANGELOG.md` (seção 2.4.0), decisão em `docs/adr/0004-uso-diario-perfis-preferencias-e-comparacao.md`
e validação em `docs/VALIDATION_2.4.0.md`.

## Como retomar

```bash
cd ~/Projetos/OnSiteSuite
git switch feat/evolucao-2.4.0
bash tests/run-linux.sh
pwsh -NoProfile -File tests/run-windows.ps1
```

Requisitos locais: ShellCheck, PowerShell 7, PSScriptAnalyzer 1.25.0 e Pester 6.2.0 (módulos no escopo do usuário).
Os testes isolam as preferências locais com `ONS_CONFIG_HOME`.

## Próximos passos

1. Conferir a CI do PR #8 (`ubuntu-24.04` e `windows-2022`) e fazer o merge.
2. Usar o menu novo num Windows real (perfis, `D`, `H`, sintoma) e registrar em `docs/VALIDATION_2.4.0.md`.
3. Executar o roteiro de [docs/HOMOLOGACAO.md](docs/HOMOLOGACAO.md).
4. Depois do merge, `scripts/release.sh 2.4.0` (só com autorização explícita) e conferir que os assets da release são
   o pacote de campo (sem `tests/`, `docs/`, `AGENTS.md`).
5. Apagar o branch local `backup/pre-rebase`, que não é mais necessário.
