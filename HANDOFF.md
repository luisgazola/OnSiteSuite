# Passagem de trabalho — OnSiteSuite

**Atualizado em:** 28/11/2026

## Onde parou

O PR #4 foi mesclado. A evolução para a 2.3.0 está no branch `feat/evolucao-2.3.0`: templates de laudo
compartilhados, Controllers modulares, Pester, JSON Schemas USB, paridade de catálogo, novos fluxos de
troubleshooting, release pela CI e documentação. Detalhes no `CHANGELOG.md` (seção 2.3.0) e em `docs/adr/`.

## Como retomar

```bash
cd ~/Projetos/OnSiteSuite
git switch main && git pull
bash tests/run-linux.sh
pwsh -NoProfile -File tests/run-windows.ps1
```

Requisitos locais: ShellCheck, PowerShell 7, PSScriptAnalyzer 1.25.0 e Pester 6.2.0 (módulos no escopo do usuário).
Nesta máquina, instalar módulos da PowerShell Gallery exige `DOTNET_SYSTEM_NET_DISABLEIPV6=1` (IPv6 não completa).

## Próximos passos

1. Executar o roteiro de [docs/HOMOLOGACAO.md](docs/HOMOLOGACAO.md) e registrar o resultado.
2. Itens de médio e longo prazo do [ROADMAP](docs/ROADMAP.md): histórico de laudos, pacotes por distribuição,
   integração opcional com o ExcelsiorDesk e interface gráfica.
3. Apagar o branch local `backup/pre-rebase`, que não é mais necessário.
