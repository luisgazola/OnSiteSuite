#!/usr/bin/env bash
# Testes da View de terminal: menu e assistente de impressão devolvem a escolha por nameref.
set -Euo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT_DIR="$ROOT"
source "$ROOT/tests/lib/assert.sh"
source "$ROOT/src/linux/App/Bootstrap.sh"
catalog="$ROOT/config/tests.json"
lpstat() { :; }  # isola o assistente das filas CUPS reais

select_with() { local input="$1"; shift; ons_select_tests "$@" < <(printf '%b' "$input") >/dev/null; }

local_choice_tests() {
  local -A choice=()
  select_with '2\nr\n' 'system' '0.0.0' "$catalog" choice
  printf '%s|%s' "${choice[action]}" "${choice[tests]}"
}
assert_equals 'r executa seleção alternada'  'tests|system,cpu' "$(local_choice_tests)"

local_choice_action() {
  local -A choice=()
  select_with "$1" 'system' '0.0.0' "$catalog" choice
  printf '%s' "${choice[action]}"
}
assert_equals 'u abre monitor USB'           'usb'   "$(local_choice_action 'u\n')"
assert_equals 'p abre impressão'             'print' "$(local_choice_action 'p\n')"
assert_equals 'opção inválida é ignorada'    'tests' "$(local_choice_action 'xyz\n99\nr\n')"

quit_status() { local -A choice=(); select_with 'q\n' 'system' '0.0.0' "$catalog" choice; printf '%s' "$?"; }
assert_equals 'q retorna 10'                 10 "$(quit_status)"
eof_status() { local -A choice=(); select_with '' 'system' '0.0.0' "$catalog" choice; printf '%s' "$?"; }
assert_equals 'fim da entrada retorna 10'    10 "$(eof_status)"

print_with() {
  local -A print=()
  ons_prompt_print_batch print < <(printf '%b' "$1") >/dev/null 2>&1 || { printf 'cancelado'; return; }
  printf '%s|%s|%s|%s|%s|%s' "${print[queue]}" "${print[count]}" "${print[brand]}" "${print[model]}" "${print[raw]}" "${print[cut]}"
}
assert_equals 'impressão RAW com corte' 'FILA|3|Epson|TM-T20|1|1' "$(print_with 'FILA\n003\nEpson\nTM-T20\ns\ns\nSIM\n')"
assert_equals 'marca/modelo padrão'     "FILA|1|$ONS_NOT_IDENTIFIED|$ONS_NOT_IDENTIFIED|0|0" "$(print_with 'FILA\n1\n\n\nn\nSIM\n')"
assert_equals 'sem SIM cancela'         'cancelado' "$(print_with 'FILA\n1\n\n\nn\nsim\n')"
assert_equals 'fila inválida cancela'   'cancelado' "$(print_with 'fila teste\n')"
assert_equals 'quantidade 101 cancela'  'cancelado' "$(print_with 'FILA\n101\n')"

assert_finish 'View de terminal'
