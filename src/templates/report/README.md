# Templates do laudo

Usados pelo `ReportService` do Linux (`src/linux/Services/ReportService.sh`) e do Windows
(`src/windows/Services/ReportService.ps1`), para que os dois gerem o mesmo HTML e TXT.

| Arquivo | Uso |
| :--- | :--- |
| `relatorio.html`, `secao.html` | Página do laudo e bloco de cada teste |
| `relatorio.txt`, `secao.txt` | Versão texto, com a mesma estrutura |
| `resumo-chamado.txt` | Texto curto para colar no chamado (`{{{pendencias}}}` e `{{{comparacao}}}`) |
| `comparacao.html`, `comparacao.txt` | Bloco "comparação com laudo anterior" (`{{{linhas}}}` recebe as linhas) |
| `comparacao-linha.html`, `comparacao-linha.txt` | Uma linha por teste comparado |

## Marcações

- `{{campo}}`: substituída pelo valor do campo. No HTML o valor é **sempre escapado**; no TXT vai como está.
- `{{{secoes}}}`, `{{{comparacao}}}`, `{{{pendencias}}}` e `{{{linhas}}}`: espaços onde entram blocos já
  renderizados (sem novo escape). `{{{comparacao}}}` fica vazio quando não há laudo de referência.
- A substituição é feita **numa única passada**: um valor que contenha `{{outro}}` aparece literalmente.
- Marcação sem valor vira texto vazio. Os testes falham se sobrar `{{` no laudo gerado.

Campos da página: `version`, `company`, `createdAt`, `host`, `marca`, `modelo`, `numeroSerie`, `serviceTag`,
`tipo`, `processador`, `memoria`, `armazenamento`, `cliente`, `chamado`, `tecnico`, `serialInformado`,
`total`, `ok`, `atencao`, `falha`, `inconclusivo`, `naoSuportado`.
Campos do bloco de teste: `title`, `status`, `summary`, `evidence`, `recommendations`.
Campos do bloco de comparação: `referencia`, `melhorou`, `piorou`, `igual`, `alterado`, `novo`, `ausente`.
Campos da linha de comparação: `title`, `before`, `after`, `change` (`—` quando o teste não existia de um dos lados).
