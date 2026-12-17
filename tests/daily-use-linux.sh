#!/usr/bin/env bash
# Recursos de uso diário (2.4.0): perfis, preferências locais, menu, resumo do chamado,
# histórico, abrir último laudo e comparação antes/depois. Sem rede, impressão ou hardware real.
set -Euo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT_DIR="$ROOT"
source "$ROOT/tests/lib/assert.sh"
source "$ROOT/tests/lib/json-schema.sh"
source "$ROOT/src/linux/App/Bootstrap.sh"
TMP="$(mktemp -d)"; trap 'rm -rf -- "$TMP"' EXIT
export ONS_CONFIG_HOME="$TMP/config"
catalog="$ROOT/config/tests.json"
profiles="$ROOT/config/profiles.json"
flows="$ROOT/config/troubleshooting-flows.json"
lpstat() { :; }
jq_ok() { jq -e "$@" >/dev/null; }

schema_ok() {
  local status=0; ons_test_validate_schema "$ROOT/config/$1" "$2" 2>&1 || status=$?
  ((status == 0 || status == 77))
}

# --- Perfis: ids válidos e únicos, testes existentes no catálogo -----------------------------
assert_true 'perfis com schemaVersion 1.0' jq_ok '.schemaVersion=="1.0" and (.profiles|length) >= 4' "$profiles"
assert_true 'ids de perfil únicos' jq_ok '[.profiles[].id] | length == (unique|length)' "$profiles"
while IFS=$'\t' read -r id _ tests _; do
  assert_true "perfil $id com id válido" ons_is_valid_profile_id "$id"
  assert_true "perfil $id só com testes do catálogo" ons_catalog_validate "$catalog" "$tests"
done < <(ons_profile_list "$profiles")
assert_equals 'testes do perfil pdv' 'system,memory,storage,usb,printer,drivers,logs' "$(ons_profile_tests "$profiles" pdv)"
assert_false 'perfil inexistente' ons_profile_tests "$profiles" nada

# --- Preferências locais ---------------------------------------------------------------------
assert_equals 'sem config, técnico vazio' '' "$(ons_config_get technician)"
assert_true  'salva técnico' ons_config_set technician 'Ana & Cia'
assert_true  'salva saída' ons_config_set output "$TMP/laudos"
assert_equals 'lê técnico salvo' 'Ana & Cia' "$(ons_config_get technician)"
assert_equals 'preserva outras chaves' "$TMP/laudos" "$(ons_config_get output)"
assert_equals 'arquivo 0600' 600 "$(stat -c %a "$ONS_CONFIG_HOME/config.json")"
assert_equals 'pasta 0700' 700 "$(stat -c %a "$ONS_CONFIG_HOME")"
assert_false 'recusa chave desconhecida' ons_config_set token x
assert_false 'recusa valor com controle' ons_config_set technician $'a\nb'
printf 'não é json' > "$TMP/bad.json"
bad_config() { ONS_CONFIG_HOME="$TMP/badcfg"; mkdir -p "$ONS_CONFIG_HOME"; cp "$TMP/bad.json" "$ONS_CONFIG_HOME/config.json"; ons_config_get technician; }
assert_equals 'config corrompida é ignorada' '' "$(bad_config)"

# --- Controller: opções novas ----------------------------------------------------------------
session_ok() { local -A o=(); ons_default_options o "$ROOT"; ons_parse_args o "$@" && ons_validate_session_options o "$profiles" 2>/dev/null; }
resolved_tests() {
  local -A o=(); ons_default_options o "$ROOT"; ons_parse_args o "$@"
  ons_validate_session_options o "$profiles" && ons_resolve_test_selection o "$catalog" "$profiles" </dev/null >/dev/null
  printf '%s' "${o[tests]}"
}
defaults_of() { local -A o=(); ons_default_options o "$ROOT"; ons_parse_args o "${@:2}"; ons_apply_local_defaults o; printf '%s' "${o[$1]}"; }
assert_true  '--profile válido'              session_ok --profile rapido
assert_false '--profile desconhecido'        session_ok --profile nada
assert_false '--profile inválido'            session_ok --profile 'Rapido'
assert_false '--profile com --tests'         session_ok --profile rapido --tests cpu
assert_false '--profile com --all'           session_ok --profile rapido --all
assert_false 'cliente com controle'          session_ok --client $'x\ty'
assert_equals '--profile define os testes'   'system,cpu,memory,storage,network' "$(resolved_tests --profile rapido)"
assert_equals 'técnico vem da config'        'Ana & Cia' "$(defaults_of technician)"
assert_equals 'CLI vence a config'           'Bruno'     "$(defaults_of technician --technician Bruno)"
assert_equals 'saída vem da config'          "$TMP/laudos" "$(defaults_of output)"
assert_equals 'saída da CLI vence'           "$TMP/x"    "$(defaults_of output --output "$TMP/x")"
assert_false '--compare-with inexistente'    session_ok --compare-with "$TMP/nao.json"
assert_false '--compare-with não é laudo'    session_ok --compare-with "$TMP/bad.json"
assert_true  'lista perfis'                  grep -q '^pdv' <<<"$("$ROOT/onsite.sh" --list-profiles)"

# --- View: menu com perfis, atendimento, histórico e sintoma ----------------------------------
menu() {
  local -A choice=()
  ons_select_tests 'system' '0.0.0' "$catalog" choice "$profiles" '' < <(printf '%b' "$1") >/dev/null
  printf '%s|%s|%s' "${choice[action]}" "${choice[profile]}" "${choice[tests]}"
}
assert_equals 'f aplica perfil'                  "tests|rede|system,network,drivers,logs,security" "$(menu 'f\n4\nr\n')"
assert_equals 'alterar à mão limpa o perfil'     "tests||system,network,drivers,logs" "$(menu 'f\n4\n14\nr\n')"
assert_equals 'perfil inválido mantém seleção'   "tests||system" "$(menu 'f\n99\nr\n')"
assert_equals 'd devolve a seleção atual'        "details||system,cpu" "$(menu '2\nd\n')"
assert_equals 'h abre histórico'                 "history||system" "$(menu 'h\n')"

details() {
  local -A d=([client]='Velho' [ticket]='' [technician]='Ana' [serial]='S1')
  ons_prompt_session_details d < <(printf '%b' "$1") >/dev/null || { printf 'fim'; return; }
  printf '%s|%s|%s|%s|%s' "${d[client]}" "${d[ticket]}" "${d[technician]}" "${d[serial]}" "${d[save_technician]}"
}
assert_equals 'ENTER mantém e "-" apaga'         'Velho|CH-9|Ana||0' "$(details '\nCH-9\n\n-\n')"
assert_equals 'técnico novo pode ser salvo'      'Novo|CH|Bia|S1|1' "$(details 'Novo\nCH\nBia\n\ns\n')"
assert_equals 'texto longo é pedido de novo'     "Velho|ok|Ana|S1|0" "$(details "\n$(printf 'x%.0s' {1..201})\nok\n\n\n")"

symptom() { local picked=''; ons_prompt_symptom "$flows" picked < <(printf '%b' "$1") >/dev/null; printf '%s' "$picked"; }
assert_equals 'sintoma por número'  'bateria'        "$(symptom '1\n')"
assert_equals 'sintoma por texto'   'notebook lento' "$(symptom 'notebook lento\n')"
assert_equals 'ENTER pula sintoma'  ''               "$(symptom '\n')"

# Menu completo pelo Controller: troubleshooting pede o sintoma antes de executar.
interactive() {
  local -A o=(); ons_default_options o "$ROOT"; o[tests]=system
  ons_run_interactive_menu o "$ROOT" '0.0.0' "$catalog" < <(printf '%b' "$1") >/dev/null 2>&1
  printf '%s|%s|%s|%s' "${o[tests]}" "${o[symptom]}" "${o[client]}" "${o[technician]}"
}
assert_equals 'menu pede sintoma do troubleshooting' 'system,troubleshooting|sem_audio||' "$(interactive '16\nr\n4\n')"
assert_equals 'menu grava dados do atendimento'      'system|||Ze' "$(interactive 'd\n\n\nZe\n\nn\nr\n')"
assert_equals 'r sem testes volta ao menu'           'system||' "$(interactive '1\nr\n1\nr\n' | cut -d'|' -f1-2)|"

# --- Resumo do chamado e comparação ----------------------------------------------------------
fixture='{"sistemaOperacional":"T","numeroSerie":"N1","serviceTag":"ST","marca":"Marca","modelo":"M","tipo":"Desktop","processador":"P","memoria":"8 GiB","armazenamento":"SSD"}'
result() { CURRENT_TEST="$1" CURRENT_TITLE="$2"; make_result "$3" "$4" '' "${5:-}"; }
{ result system Sistema OK ok; result memory Memória FALHA 'RAM com erro' 'Trocar o pente'
  result storage Discos ATENCAO 'Pouco espaço'; result logs Logs INCONCLUSIVO 'Sem permissão'; } > "$TMP/before.jsonl"
before="$(ons_write_reports "$TMP/out" '0.0.0' "$fixture" 'Cliente' 'CH-1' 'Ana' '' 0 "$TMP/before.jsonl" notebook)"
summary="$(cat "$before/resumo-chamado.txt")"
assert_true  'resumo com chamado'         grep -qF 'Chamado: CH-1 · Cliente: Cliente · Técnico: Ana' <<<"$summary"
assert_equals 'pendências em ordem de gravidade' \
  $'- [FALHA] Memória: RAM com erro Orientação: Trocar o pente\n- [ATENCAO] Discos: Pouco espaço\n- [INCONCLUSIVO] Logs: Sem permissão' \
  "$(grep '^- \[' <<<"$summary")"
assert_false 'resumo sem marcações'       grep -qF '{{' <<<"$summary"
assert_equals 'perfil registrado no laudo' notebook "$(jq -r .perfil "$before/relatorio.json")"
assert_equals 'resumo 0600'               600 "$(stat -c %a "$before/resumo-chamado.txt")"
assert_true  'laudo com perfil segue o schema' schema_ok report.schema.json "$before/relatorio.json"

{ result system Sistema OK ok; result memory Memória OK ok; result storage Discos FALHA 'Cheio'
  result logs Logs NAO_SUPORTADO 'n/a'; result usb USB OK ok; } > "$TMP/after.jsonl"
after="$(ons_write_reports "$TMP/out" '0.0.0' "$fixture" 'Cliente' 'CH-1' 'Ana' '' 0 "$TMP/after.jsonl" '' "$before/relatorio.json")"
comparison="$after/comparacao.json"
assert_equals 'mudança por teste' 'system:igual memory:melhorou storage:piorou logs:melhorou usb:novo' \
  "$(jq -r '[.tests[] | "\(.id):\(.change)"] | join(" ")' "$comparison")"
assert_equals 'resumo da comparação' '{"melhorou":2,"piorou":1,"igual":1,"alterado":0,"novo":1,"ausente":0}' "$(jq -c .summary "$comparison")"
assert_true  'comparação segue o schema'  schema_ok report-comparison.schema.json "$comparison"
assert_true  'laudo aponta a comparação'  jq_ok '.comparacao.arquivo=="comparacao.json" and .comparacao.summary.piorou==1' "$after/relatorio.json"
assert_true  'laudo comparado segue o schema' schema_ok report.schema.json "$after/relatorio.json"
assert_false 'sem perfil, sem campo perfil' jq_ok 'has("perfil")' "$after/relatorio.json"
assert_true  'HTML com tabela de comparação' grep -qF '<td>Discos</td><td class="ATENCAO">ATENCAO</td><td class="FALHA">FALHA</td><td>piorou</td>' "$after/relatorio.html"
assert_true  'TXT com linha de comparação'  grep -qF -- '- USB: — -> OK (novo)' "$after/relatorio.txt"
assert_true  'resumo do chamado com comparação' grep -qF 'melhorou 2 · piorou 1' "$after/resumo-chamado.txt"
assert_false 'HTML sem marcações'          grep -qF '{{' "$after/relatorio.html"

{ result memory Memória OK ok; } > "$TMP/one.jsonl"
gone="$(ons_write_reports "$TMP/out2" '0.0.0' "$fixture" '' '' '' '' 0 "$TMP/one.jsonl" '' "$before/relatorio.json")"
assert_equals 'teste removido vira ausente' 'memory:melhorou system:ausente storage:ausente logs:ausente' \
  "$(jq -r '[.tests[] | "\(.id):\(.change)"] | join(" ")' "$gone/comparacao.json")"
clean="$(ons_write_reports "$TMP/out2" '0.0.0' "$fixture" '' '' '' '' 0 "$TMP/one.jsonl")"
assert_true  'sem pendências' grep -qF -- '- Nenhuma pendência' "$clean/resumo-chamado.txt"
assert_false 'sem comparacao.json' test -e "$clean/comparacao.json"

# --- Histórico e último laudo pela CLI -------------------------------------------------------
history="$("$ROOT/onsite.sh" --history --output "$TMP/out")"
assert_true  'histórico lista o chamado'   grep -qF 'chamado: CH-1 | cliente: Cliente' <<<"$history"
assert_equals 'histórico com dois laudos'  2 "$(grep -c '^ *[0-9]*\. ' <<<"$history")"
assert_equals 'mais recente primeiro'      "$after" "$(ons_history_latest "$TMP/out")"
assert_true  'histórico vazio avisa'       grep -q 'Nenhum laudo' <<<"$("$ROOT/onsite.sh" --history --output "$TMP/vazio")"
assert_true  'sem gráfico mostra caminho'  grep -qF "Laudo mais recente: $after/relatorio.html" \
  <<<"$(env -u DISPLAY -u WAYLAND_DISPLAY "$ROOT/onsite.sh" --open-last --output "$TMP/out")"
mkdir -p "$TMP/bin"
# shellcheck disable=SC2016 # $1 pertence ao script gerado, não a este
printf '#!/bin/sh\nprintf "%%s" "$1" > "%s/opened"\n' "$TMP" > "$TMP/bin/xdg-open"
chmod +x "$TMP/bin/xdg-open"
PATH="$TMP/bin:$PATH" DISPLAY=:99 "$ROOT/onsite.sh" --open-last --output "$TMP/out" >/dev/null
assert_equals 'abre com xdg-open'          "$after/relatorio.html" "$(cat "$TMP/opened" 2>/dev/null)"
assert_false '--open-last sem laudos falha' "$ROOT/onsite.sh" --open-last --output "$TMP/vazio"

# --- CLI de ponta a ponta: perfil e comparação ----------------------------------------------
cli="$("$ROOT/onsite.sh" --profile rede --ticket CH-2 --output "$TMP/cli" --compare-with "$before/relatorio.json" --quiet)"
assert_true  'CLI grava perfil e comparação' jq_ok '.perfil=="rede" and (.comparacao.summary|type)=="object"' "$cli/relatorio.json"
assert_true  'CLI grava resumo do chamado'   test -s "$cli/resumo-chamado.txt"
assert_true  'tela final mostra pendências'  grep -q 'Pendências:' <<<"$("$ROOT/onsite.sh" --tests system --output "$TMP/cli")"

assert_finish 'uso diário (perfis, atendimento, resumo, histórico e comparação)'
