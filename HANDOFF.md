# Passagem de trabalho — OnSiteSuite

**Atualizado em:** 16/12/2026

## Onde parou

A 2.4.0 ("uso diário") está implementada e testada localmente no branch `feat/evolucao-2.4.0`, **sem commit**.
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

1. Commitar a 2.4.0, abrir o PR e conferir a CI (`ubuntu-24.04` e `windows-2022`).
2. Usar o menu novo num Windows real (perfis, `D`, `H`, sintoma) e registrar em `docs/VALIDATION_2.4.0.md`.
3. Executar o roteiro de [docs/HOMOLOGACAO.md](docs/HOMOLOGACAO.md).
4. Depois do merge, `scripts/release.sh 2.4.0` (só com autorização explícita).
5. Apagar o branch local `backup/pre-rebase`, que não é mais necessário.
