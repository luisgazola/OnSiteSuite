# Passagem de trabalho — OnSiteSuite

**Atualizado em:** 28/11/2026

## Onde parou

O branch `refactor/linux-domain-validation` (PR #4) reúne: validação de domínio centralizada no Linux e no
Windows, Controller Linux modular, View sem globais, correções de bugs, ShellCheck, CI e documentação no
padrão do workspace. Detalhes no `CHANGELOG.md` (seção "Não lançado") e em `docs/adr/`.

## Como retomar

```bash
cd ~/Projetos/OnSiteSuite
git switch refactor/linux-domain-validation && git pull
bash tests/run-linux.sh
gh pr checks 4 --repo luisgazola/OnSiteSuite
```

O `main` local é a importação do ZIP (`14ec51d`), sem relação com o histórico do GitHub; use `origin/main`.
O branch local `backup/pre-rebase` guarda o estado anterior ao rebase e pode ser apagado após o merge.

## Próximos passos

1. Conferir a CI do PR #4 (job Windows valida as mudanças em PowerShell desta rodada), revisar e mesclar.
2. Após o merge, adicionar o badge de CI ao README e decidir a versão da release (2.3.0, por haver mudanças de comportamento).
3. Adotar Pester e PSScriptAnalyzer no Windows.
4. Homologar em hardware real: Windows, impressoras ESC/POS e USB físico.
