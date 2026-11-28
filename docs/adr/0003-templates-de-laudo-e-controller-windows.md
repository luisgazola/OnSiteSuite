# ADR 0003 — Templates de laudo compartilhados e Controller Windows modular

**Status:** aceita · **Data:** 28/11/2026

## Contexto

- O `ReportService` de cada plataforma montava o contrato e ainda gerava TXT e HTML no mesmo bloco. No Linux, o HTML
  ficava dentro de strings do `jq`; no Windows, em concatenações de texto. Os dois laudos divergiam: o HTML do Windows
  não trazia host, serial informado nem as contagens por estado, e convertia acentos em entidades numéricas.
- O `Start-OnsWindows` recebia cerca de 30 parâmetros e misturava validação, menu e execução. As Views eram chamadas
  diretamente, o que impedia testar o roteamento do menu.
- Os testes Windows eram scripts que paravam no primeiro `throw`.

## Decisão

- **Templates** em `src/templates/report/` (`relatorio.*` e `secao.*`, em HTML e TXT), usados pelas duas plataformas.
  Marcações `{{campo}}` são substituídas numa única passada por regex, com escape de HTML só no modo `html`;
  `{{{secoes}}}` recebe os blocos já renderizados. Um valor que contenha `{{x}}` aparece literalmente.
- **ReportService** dividido em pasta da sessão, montagem do JSON, renderização e gravação.
- **Controller Windows:** `New-OnsWindowsSessionOptions` com os padrões num só lugar; `Start-OnsWindows -Options
  -Dependencies` orquestra validação, modo USB, menu e sessão de diagnóstico. Menu, painel, catálogo, assistente de
  impressão e worker USB são dependências, como os coletores.
- **Pester 6.2.0** para os testes Windows (`tests/windows/*.Tests.ps1`). Comandos exclusivos do Windows
  (`Get-CimInstance`, `Get-PhysicalDisk`) são substituídos por funções dublê, não pelo `Mock`, para a suíte rodar
  também com `pwsh` no Linux.

## Consequências

- Mudar o layout do laudo é editar um template, e as duas plataformas mudam juntas. O contrato JSON (`schemaVersion` 2.0)
  não depende dos templates.
- As entidades de aspas ainda diferem (`&apos;` no `jq`, `&#39;` no PowerShell); ambas são HTML5 válido.
- `OnSiteSuite.ps1` repassa só os parâmetros informados (`$PSBoundParameters`, sem parâmetros comuns); um novo
  parâmetro público precisa entrar também em `Get-OnsWindowsDefaultOptions`.
- Os testes Windows exigem o módulo Pester 6.2.0 instalado (a CI instala a versão fixa).
