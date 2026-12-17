#!/usr/bin/env bash
# Regressões corrigidas na refatoração (ver CHANGELOG "Não lançado").
set -Euo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT_DIR="$ROOT"
source "$ROOT/tests/lib/assert.sh"
source "$ROOT/src/linux/App/Bootstrap.sh"
TMP="$(mktemp -d)"; trap 'rm -rf -- "$TMP"' EXIT
VERSION="$(tr -d '\r\n' < "$ROOT/VERSION")"
has_literal_backslash_n() { jq -e '.evidence.details | contains("\\n")' <<<"$1" >/dev/null; }
evidence_lines() { jq -r '.evidence.details' <<<"$1" | wc -l; }

# 1. Evidências multilinha devem conter quebras reais, não a sequência literal "\n".
CURRENT_TEST=storage CURRENT_TITLE=Discos
lsblk() { printf 'NAME="sda" TYPE="disk"\n'; }
df() { printf 'Filesystem Size\n/dev/sda1 10G\n'; }
result="$(probe_storage)"
assert_false 'storage sem \n literal' has_literal_backslash_n "$result"
unset -f lsblk df

CURRENT_TEST=network CURRENT_TITLE=Rede ONLINE=0
ip() { case "$*" in '-brief address') printf 'lo UNKNOWN 127.0.0.1/8\n' ;; *) printf 'default via 10.0.0.1 dev eth0\n' ;; esac; }
result="$(probe_network)"
assert_false 'network sem \n literal' has_literal_backslash_n "$result"
assert_true  'network com gateway' grep -q 'Gateway: 10.0.0.1' <<<"$(jq -r .evidence.details <<<"$result")"
unset -f ip

# shellcheck disable=SC2317,SC2329 # mock consultado via command -v lp (SC2317 em ShellCheck < 0.10)
lp() { :; }
fake_submit() { printf 'request id is FAKE\n'; }
ons_run_print_batch FILA 2 Marca Modelo 0 0 full "$VERSION" "$TMP" "$TMP/print.jsonl" fake_submit
result="$(tail -n1 "$TMP/print.jsonl")"
assert_false 'impressão sem \n literal' has_literal_backslash_n "$result"
assert_true  'impressão marca em linha própria' grep -qx 'Marca: Marca; Modelo: Modelo; modo RAW ESC/POS: 0; modo do corte: full. O envio não confirma a impressão ou corte físicos.' <<<"$(jq -r .evidence.details <<<"$result")"
unset -f lp

# 2. Resumo deve exibir também a contagem de FALHA (HTML e terminal).
CURRENT_TEST=system CURRENT_TITLE=Sistema
make_result FALHA 'falhou' 'x' '' > "$TMP/results.jsonl"
fixture='{"sistemaOperacional":"T","numeroSerie":"N","serviceTag":"N","marca":"M","modelo":"M","tipo":"Desktop","processador":"P","memoria":"1","armazenamento":"1"}'
folder="$(ons_write_reports "$TMP/reports" "$VERSION" "$fixture" '' '' '' '' 0 "$TMP/results.jsonl")"
assert_true 'HTML mostra falhas' grep -q 'Falhas: 1' "$folder/relatorio.html"
assert_true 'terminal mostra falhas' grep -q 'Falhas 1' <<<"$(ons_report_saved "$folder")"
assert_true 'terminal lista a pendência' grep -qF -- '- [FALHA] Sistema: falhou' <<<"$(ons_report_saved "$folder")"

# 3. Ajuda usa a versão do arquivo VERSION, não um literal.
assert_true 'ajuda com versão corrente' grep -q "OnSiteSuite $VERSION" <<<"$("$ROOT/onsite.sh" --help)"

# 4. Sintoma digitado de forma natural encontra o fluxo.
CURRENT_TEST=troubleshooting CURRENT_TITLE=Fluxo SYMPTOM='Notebook Lento'
result="$(probe_troubleshooting)"
assert_true 'sintoma natural reconhecido' grep -q 'Plano orientativo criado para: notebook_lento' <<<"$(jq -r .summary <<<"$result")"

# 5. Checklist conta falhas apenas em respostas "n" exatas.
CURRENT_TEST=checklist CURRENT_TITLE=Checklist
assert_equals 'contagem de falhas' 2 "$(ons_checklist_count_failures $'A: s\nB: n\nC: na\nD: n')"

# 6. Opções com valor ausente são rejeitadas com código 2.
"$ROOT/onsite.sh" --tests >/dev/null 2>&1; rc=$?
assert_equals 'valor ausente -> código 2' 2 "$rc"
"$ROOT/onsite.sh" --usb-interval 0.1 --usb-monitor --foreground >/dev/null 2>&1; rc=$?
assert_equals 'intervalo inválido -> código 2' 2 "$rc"

assert_finish 'regressões da refatoração'
