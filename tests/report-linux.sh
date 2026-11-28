#!/usr/bin/env bash
# ReportService Linux: renderização dos templates compartilhados e laudo completo.
set -Euo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT_DIR="$ROOT"
source "$ROOT/tests/lib/assert.sh"
source "$ROOT/src/linux/App/Bootstrap.sh"
TMP="$(mktemp -d)"; trap 'rm -rf -- "$TMP"' EXIT
VERSION="$(tr -d '\r\n' < "$ROOT/VERSION")"

render() { ons_render_template "$1" "$2" "$3" "${4:-}"; }
printf 'A={{a}} B={{b}} R={{{raw}}} X={{faltando}}' > "$TMP/tpl"
assert_equals 'escapa no HTML'          'A=&lt;b&gt; B=x &amp; y R=<i>ok</i> X=' "$(render "$TMP/tpl" '{"a":"<b>","b":"x & y"}' html '{"raw":"<i>ok</i>"}')"
assert_equals 'texto puro sem escape'   'A=<b> B=x & y R= X='                   "$(render "$TMP/tpl" '{"a":"<b>","b":"x & y"}' text)"
assert_equals 'passada única'           'A={{b}} B=segredo R= X='              "$(render "$TMP/tpl" '{"a":"{{b}}","b":"segredo"}' text)"
assert_equals 'números viram texto'     'A=3 B=true R= X='                     "$(render "$TMP/tpl" '{"a":3,"b":true}' text)"

CURRENT_TEST=system CURRENT_TITLE='Sistema <x>'
make_result FALHA 'resumo & falha' $'linha 1\n<script>alert(1)</script>' 'trocar <peça>' > "$TMP/results.jsonl"
CURRENT_TEST=memory CURRENT_TITLE=Memória
make_result OK 'ok' '' '' >> "$TMP/results.jsonl"
fixture='{"sistemaOperacional":"T","numeroSerie":"N1","serviceTag":"ST","marca":"Marca & Cia","modelo":"M","tipo":"Desktop","processador":"P","memoria":"8 GiB","armazenamento":"SSD"}'
folder="$(ons_write_reports "$TMP/out" "$VERSION" "$fixture" '{{host}}' 'CH-1' 'Técnico' 'SER9' 0 "$TMP/results.jsonl")"
html="$(cat "$folder/relatorio.html")"; txt="$(cat "$folder/relatorio.txt")"

# O único "{{" permitido é o nome literal do cliente ("{{host}}"), que não pode ser interpretado.
placeholder_count() { grep -o '{{' <<<"$1" | wc -l; }
assert_equals 'HTML sem marcações restantes' 1 "$(placeholder_count "$html")"
assert_equals 'TXT sem marcações restantes'  1 "$(placeholder_count "$txt")"
assert_true  'cliente literal no HTML'       grep -qF 'Cliente: {{host}}<br>' <<<"$html"
assert_true  'HTML com cabeçalho e versão'  grep -qF "OnSiteSuite v$VERSION" <<<"$html"
assert_true  'HTML escapa evidência'        grep -qF '&lt;script&gt;alert(1)&lt;/script&gt;' <<<"$html"
assert_false 'HTML sem script cru'          grep -qF '<script>alert(1)</script>' <<<"$html"
assert_true  'HTML escapa título'           grep -qF '<h2>Sistema &lt;x&gt;</h2>' <<<"$html"
assert_true  'HTML com classe de estado'    grep -qF '<span class="tag FALHA">FALHA</span>' <<<"$html"
assert_true  'HTML conta falhas'            grep -qF 'Falhas: 1' <<<"$html"
assert_true  'HTML com serial informado'    grep -qF 'Serial informado: SER9' <<<"$html"
assert_true  'HTML com empresa'             grep -qF "$ONS_COMPANY_NAME" <<<"$html"
assert_equals 'HTML com um bloco por teste' 2 "$(grep -o '<section>' <<<"$html" | wc -l)"
assert_true  'TXT com Service Tag'          grep -qF 'Serial: N1 | Service Tag: ST' <<<"$txt"
assert_true  'TXT com estado e título'      grep -qF '[FALHA] Sistema <x>' <<<"$txt"
assert_true  'TXT preserva evidência'       grep -qF '<script>alert(1)</script>' <<<"$txt"
assert_true  'TXT com resumo'               grep -qF 'Resumo: 2 testes · OK 1 · Atenção 0 · Falhas 1' <<<"$txt"
json_matches() { jq -e "$1" "$2" >/dev/null; }
assert_true  'JSON continua no contrato'    json_matches '.summary.total==2 and .summary.falha==1 and .atendimento.cliente=="{{host}}"' "$folder/relatorio.json"
assert_equals 'permissão dos arquivos'      '600 600 600' "$(stat -c %a "$folder/relatorio.json" "$folder/relatorio.txt" "$folder/relatorio.html" | tr '\n' ' ' | sed 's/ $//')"

assert_finish 'ReportService (templates)'
