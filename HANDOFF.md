# Passagem de trabalho — OnSiteSuite

**Atualizado em:** 16/12/2026

## Onde parou

A 2.4.0 ("uso diário") está publicada: PR [#8](https://github.com/luisgazola/OnSiteSuite/pull/8) mesclado no `main`
(`6ad8894`), tag `v2.4.0` e [release](https://github.com/luisgazola/OnSiteSuite/releases/tag/v2.4.0) com o pacote de
campo enxuto (`scripts/package.sh`).
Resumo em `CHANGELOG.md` (seção 2.4.0), decisão em `docs/adr/0004-uso-diario-perfis-preferencias-e-comparacao.md`
e validação em `docs/VALIDATION_2.4.0.md`.

## Como retomar

```bash
cd ~/Projetos/OnSiteSuite
git switch main && git pull --ff-only
bash tests/run-linux.sh
pwsh -NoProfile -File tests/run-windows.ps1
```

Requisitos locais: ShellCheck, PowerShell 7, PSScriptAnalyzer 1.25.0 e Pester 6.2.0 (módulos no escopo do usuário).
Os testes isolam as preferências locais com `ONS_CONFIG_HOME`.

## Próximos passos

1. Usar o pacote de campo e o menu novo num Windows real (perfis, `D`, `H`, sintoma) e registrar em `docs/VALIDATION_2.4.0.md`.
2. Executar o roteiro de [docs/HOMOLOGACAO.md](docs/HOMOLOGACAO.md).
3. Apagar os branches `feat/evolucao-2.4.0` e o branch local `backup/pre-rebase`, que não é mais necessário.
