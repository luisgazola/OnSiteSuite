#!/usr/bin/env bash
# Testes unitários do SessionController: parsing e validação, sem executar diagnósticos.
set -Euo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT_DIR="$ROOT"
source "$ROOT/tests/lib/assert.sh"
source "$ROOT/src/linux/App/Bootstrap.sh"

parse() { local -A o=(); ons_default_options o "$ROOT"; ons_parse_args o "$@" 2>/dev/null; }
option_of() { local -A o=(); ons_default_options o "$ROOT"; ons_parse_args o "${@:2}" 2>/dev/null; printf '%s' "${o[$1]}"; }
validate_print() { local -A o=(); ons_default_options o "$ROOT"; ons_parse_args o "$@" && ons_validate_print_options o 2>/dev/null; }
validate_usb() { local -A o=(); ons_default_options o "$ROOT"; ons_parse_args o "$@" && ons_validate_usb_options o 2>/dev/null; }

assert_equals 'padrão de saída'        "$ROOT/Reports" "$(option_of output)"
assert_equals 'padrão de terminal'     'auto'          "$(option_of usb_terminal)"
assert_equals 'flag booleana'          1               "$(option_of online --online)"
assert_equals 'opção com valor'        'system,cpu'    "$(option_of tests --tests system,cpu)"
assert_equals 'valor com espaços'      'Cliente & Cia' "$(option_of client --client 'Cliente & Cia')"
assert_equals 'print-count marca dado' 1               "$(option_of print_count_given --print-count 3)"
assert_equals '--help marca ajuda'     1               "$(option_of help --tests x --help)"
assert_false  'opção desconhecida'     parse --nao-existe
assert_false  'valor ausente'          parse --tests
assert_true   'valor que parece flag'  parse --client --online

assert_true   'impressão confirmada'          validate_print --print-test FILA --yes-print
assert_false  'impressão sem --yes-print'     validate_print --print-test FILA
assert_false  'fila inválida'                 validate_print --print-test 'a b' --yes-print
assert_false  'quantidade sem fila'           validate_print --print-count 3
assert_false  'corte sem RAW'                 validate_print --print-test F --yes-print --cut-after-each --yes-cut
assert_true   'corte completo'                validate_print --print-test F --yes-print --escpos-raw --cut-after-each --yes-cut
assert_false  'modo de corte inválido'        validate_print --cut-mode half

assert_true   'USB padrão'                    validate_usb
assert_false  'intervalo USB baixo'           validate_usb --usb-interval 0.1
assert_false  'amostras USB inválidas'        validate_usb --usb-samples -1
assert_false  'baseline inexistente'          validate_usb --usb-monitor --usb-baseline /nao/existe.json

assert_finish 'SessionController'
