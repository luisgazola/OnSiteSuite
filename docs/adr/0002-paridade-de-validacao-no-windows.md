# ADR 0002 — Paridade de validação no Windows

**Status:** aceita · **Data:** 28/11/2026

## Contexto

O [ADR 0001](0001-validacao-de-dominio-e-controller-modular.md) centralizou as regras de entrada do Linux.
No Windows, os mesmos limites (quantidade de impressões, intervalo e amostras USB, modo de corte, nome de fila,
lista de testes, aceitação de baseline USB) continuavam repetidos no `SessionController.ps1`, no
`PrintService.ps1`, no `UsbMonitorService.ps1`, no `UsbAnalysisService.ps1` e na `TerminalView.ps1`.
A normalização de sintoma era mais pobre que a do Linux (não tratava acentos, hífens nem "Lentidão").

## Decisão

- `src/windows/Domain/Validation.ps1` concentra `Test-OnsPrintQueueName`, `Test-OnsPrintCount`,
  `Test-OnsUsbSamples`, `Test-OnsUsbInterval`, `Test-OnsCutMode`, `Test-OnsTestList` e
  `ConvertTo-OnsSymptomKey`, com testes em `tests/validation-windows.ps1` (migrados para `tests/windows/Validation.Tests.ps1` na 2.3.0, ver ADR 0003).
- `Read-OnsUsbBaseline` (em `UsbAnalysisService.ps1`) é a única regra de aceitação de baseline.
- Os limites ficam dentro das funções, sem variáveis `$script:`, porque os módulos são carregados por dot-source.

## Consequências

- Diferença intencional entre plataformas: nomes de fila Windows aceitam espaço ("Minha Impressora");
  no CUPS, não.
- O Controller Windows passou a validar o nome da fila logo na entrada (antes só o `PrintService` validava).
- A verificação é feita pela CI (`windows-2022`) e, desde a instalação do `pwsh` no ambiente de desenvolvimento, também localmente no Linux com os mesmos testes mockados.
