# OnSiteSuite 2.3.0 — Qualidade, paridade entre plataformas e release automatizada

A 2.3.0 não muda o contrato do laudo (`schemaVersion` 2.0) nem os IDs de testes. O foco foi corrigir defeitos
encontrados na revisão, deixar Linux e Windows com as mesmas regras e o mesmo laudo, e automatizar testes e releases.
A lista completa está no [CHANGELOG](../CHANGELOG.md).

## Destaques

- **Mesmo laudo nas duas plataformas:** templates compartilhados em `src/templates/report/`.
- **Mais troubleshooting:** 7 fluxos (antes 3), com texto natural em `--symptom` / `-Symptom`.
- **Correções relevantes:** quebras de linha nas evidências, contagem de falhas no laudo, monitor USB do Windows que
  quebrava ao concluir, e um teste de injeção de HTML que nunca falhava.
- **Qualidade:** testes de unidade nas duas plataformas (Pester 6.2.0 no Windows), JSON Schema dos anexos USB,
  ShellCheck e PSScriptAnalyzer, tudo na CI.
- **Release pela CI:** pacotes `.tar.gz` e `.zip` com `SHA256SUMS` publicados a partir da tag.

## Atualização

Não há migração de dados: laudos e `usb-resumo.json` de versões anteriores continuam válidos e aceitos como
`--usb-baseline`. Integrações que chamavam `Start-OnsWindows` diretamente precisam usar
`New-OnsWindowsSessionOptions` + `Start-OnsWindows -Options -Dependencies` (o uso por `OnSiteSuite.ps1` não muda).

## Conferir o download

```bash
sha256sum -c SHA256SUMS
```

## Estado de homologação

Nenhum recurso foi homologado em hardware real nesta versão; o roteiro está em [HOMOLOGACAO.md](HOMOLOGACAO.md).
