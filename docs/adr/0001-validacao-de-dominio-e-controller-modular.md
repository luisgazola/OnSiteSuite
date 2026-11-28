# ADR 0001 — Validação de domínio centralizada e Controller modular (Linux)

**Status:** aceita · **Data:** 28/11/2026

## Contexto

Na v2.2.0 as regras de entrada (nome de fila CUPS, quantidade de impressões, intervalo e amostras USB,
terminal gráfico, lista de testes) estavam repetidas no Controller, nas Views e nos Adapters, com
expressões regulares e limites copiados. `ons_main` tinha cerca de 110 linhas que misturavam parsing,
validação e orquestração, o que dificultava testes unitários.

## Decisão

- `src/linux/Domain/Validation.sh` concentra as regras como funções puras `ons_is_valid_*`
  (regex + aritmética Bash, sem `awk` e sem I/O) e `ons_normalize_symptom`.
- `src/linux/Domain/Constants.sh` concentra nomes de produto, autoria, testes padrão, status e `ons_utc_now`.
- O Controller usa tabelas `ONS_CLI_FLAGS` / `ONS_CLI_VALUES` e um array associativo de opções
  acessado por `local -n` (nameref). Cada etapa (`ons_parse_args`, `ons_validate_usb_options`,
  `ons_validate_print_options`, `ons_resolve_test_selection`, `ons_run_interactive_menu`,
  `ons_execute_session`) é testável isoladamente (`tests/controller-linux.sh`).

## Consequências

- Requer Bash 4.3+ (nameref); o README já exige Bash 5.2+.
- O intervalo USB aceita no máximo 6 casas decimais (antes ilimitado, via `awk`).
- IDs de testes, argumentos públicos e `schemaVersion=2.0` permanecem inalterados.
- O lado Windows (PowerShell) não foi alterado: sem `pwsh` no ambiente, não foi possível testar.
