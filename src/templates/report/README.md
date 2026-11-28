# Templates do laudo

Usados pelo `ReportService` do Linux (`src/linux/Services/ReportService.sh`) e do Windows
(`src/windows/Services/ReportService.ps1`), para que os dois gerem o mesmo HTML e TXT.

| Arquivo | Uso |
| :--- | :--- |
| `relatorio.html`, `secao.html` | Página do laudo e bloco de cada teste |
| `relatorio.txt`, `secao.txt` | Versão texto, com a mesma estrutura |

## Marcações

- `{{campo}}`: substituída pelo valor do campo. No HTML o valor é **sempre escapado**; no TXT vai como está.
- `{{{secoes}}}`: espaço onde entram os blocos de teste já renderizados (sem novo escape).
- A substituição é feita **numa única passada**: um valor que contenha `{{outro}}` aparece literalmente.
- Marcação sem valor vira texto vazio. Os testes falham se sobrar `{{` no laudo gerado.

Campos da página: `version`, `company`, `createdAt`, `host`, `marca`, `modelo`, `numeroSerie`, `serviceTag`,
`tipo`, `processador`, `memoria`, `armazenamento`, `cliente`, `chamado`, `tecnico`, `serialInformado`,
`total`, `ok`, `atencao`, `falha`, `inconclusivo`, `naoSuportado`.
Campos do bloco de teste: `title`, `status`, `summary`, `evidence`, `recommendations`.
