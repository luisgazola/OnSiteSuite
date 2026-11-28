# Contribuindo com o OnSiteSuite

O OnSiteSuite é um projeto pessoal de Luís Fernando Gazola, aberto sob a licença MIT e parte do ecossistema de iniciativas da Excelsior Soluções em Tecnologia. Contribuições de técnicos, entusiastas e desenvolvedores são bem-vindas.

## Antes de implementar

- Abra uma [issue](https://github.com/luisgazola/OnSiteSuite/issues) descrevendo o comportamento esperado, a plataforma, o impacto e como reproduzir, **sem dados pessoais nem números de série**.
- Preserve o contrato `config/report.schema.json` (`schemaVersion` 2.0), os IDs de `config/tests.json` e a semântica dos estados de diagnóstico.
- Não eleve privilégios, não repare equipamentos, não acesse a internet, não imprima e não altere estado físico sem consentimento explícito.
- Fixe versões (sem `latest`) e só introduza dependências com benefício claro.

## Ambiente

| Plataforma | Necessário | Opcional |
| :--- | :--- | :--- |
| Linux | Bash 5.2+, `jq` 1.7+, `script` (util-linux) para os testes de terminal | ShellCheck (lint), `python3 -m jsonschema` (contrato JSON), PowerShell 7 para rodar `tests/run-windows.ps1` no Linux |
| Windows | PowerShell 7.4.6+, Pester 6.2.0 | PSScriptAnalyzer 1.25.0 (lint) |

## Organização do código

- `Controllers`: opções da sessão, validação da combinação de opções e fluxo; não acessam hardware.
- `Views`: menu, painel, perguntas e mensagens; devolvem escolhas ao Controller, sem coletar hardware nem gravar laudos.
- `Services`: diagnósticos, monitor USB, impressão e relatórios; não leem a entrada do terminal.
- `Domain`: contrato de resultado, constantes e regras de validação puras (`Validation.sh` / `Validation.ps1`).
- `Adapters`: acesso ao sistema operacional (`/proc`, `/sys`, CUPS, CIM, WinSpool).

Mantenha Linux e Windows em paridade de contrato. Decisões estruturais vão para `docs/adr/`.

## Convenções

- **TDD para regras de entrada:** escreva primeiro o caso em `tests/unit-validation-linux.sh` (ou `tests/windows/Validation.Tests.ps1`), veja falhar e só então altere `Domain/Validation.*`.
- **Bash:** evidência multilinha com `$'\n'` ou `printf`, nunca `"\n"` entre aspas duplas; `if/else` em vez de `cond && A || B`; nada de `! cmd` como asserção em testes com `set -e`.
- **PowerShell:** nomes de variável não diferenciam maiúsculas; não reutilize o nome de um parâmetro tipado (`$report` sobrescreve `[scriptblock]$Report`).
- Comentários e mensagens em português; novas funções com prefixo `ons_` (Bash) ou verbo aprovado + `Ons` no nome (PowerShell, por exemplo `Test-OnsCutMode`).

## Testar

```bash
bash tests/run-linux.sh     # suíte Linux completa (lint incluído quando o ShellCheck está instalado)
bash tests/lint-linux.sh    # ShellCheck, obrigatório na CI
```

```powershell
pwsh -NoProfile -File ./tests/run-windows.ps1   # Pester 6.2.0; inclui o lint quando o PSScriptAnalyzer está instalado
pwsh -NoProfile -File ./tests/lint-windows.ps1  # PSScriptAnalyzer, obrigatório na CI
```

Exclusões do PSScriptAnalyzer ficam em `PSScriptAnalyzerSettings.psd1`, cada uma com o motivo.

A CI (`.github/workflows/ci.yml`) roda as duas suítes em todo pull request. Testes de impressoras, USB, SMART e bateria em hardware real exigem autorização do proprietário do equipamento; nunca automatize ações físicas na CI.

## Laudo e releases

- O layout do laudo fica em `src/templates/report/`; mude o template, não o código dos `ReportService`.
- Release: atualize `VERSION` e a seção `## X.Y.Z` do `CHANGELOG.md` no `main`, rode `scripts/release.sh X.Y.Z` e envie a tag (`--push`). A CI publica pacotes e `SHA256SUMS`.

## Pull requests

- Crie uma branch descritiva (por exemplo, `refactor/windows-report-service`).
- Use Conventional Commits: `feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `ci:`, `chore:`.
- Descreva o que mudou, os testes executados e o que **não** foi verificado; atualize o `CHANGELOG.md` (seção "Não lançado").
- Não inclua `Reports/`, logs, `.env`, chaves nem dados de clientes. Evidência de hardware real só com autorização e sem identificadores sensíveis.

Relatos de segurança: [SECURITY.md](SECURITY.md). Conduta: [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
