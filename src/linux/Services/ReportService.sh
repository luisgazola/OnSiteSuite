#!/usr/bin/env bash
# Service Layer: monta o contrato do laudo (JSON) e o apresenta em TXT/HTML a partir dos
# templates compartilhados em src/templates/report (os mesmos usados pelo Windows).
# Não lê stdin nem imprime menu; o chamador recebe o diretório.

ons_report_template_dir() { printf '%s/src/templates/report' "$ROOT_DIR"; }

# Cria a pasta da sessão (0700) e imprime o caminho.
ons_report_folder() {
  local output="$1" ticket="$2" label folder
  label="$(printf '%s' "${ticket:-sem-os}" | sed -E 's/[^[:alnum:]_-]+/_/g' | cut -c1-35)"
  [[ -n "$label" ]] || label='sem-os'
  folder="$output/$(date -u +%Y/%m/%d)/${label}-$(date -u +%H%M%S)-$$"
  mkdir -p -- "$folder"
  chmod 700 -- "$folder" || true
  printf '%s' "$folder"
}

# Monta o relatorio.json (schemaVersion 2.0) em stdout.
ons_report_build_json() {
  local version="$1" equipment_json="$2" client="$3" ticket="$4" technician="$5" serial="$6" online="$7" results_file="$8"
  jq -n \
   --arg version "$version" --arg timestamp "$(ons_utc_now)" \
   --arg client "$client" --arg ticket "$ticket" --arg technician "$technician" --arg serial "$serial" \
   --arg hostname "$(hostname 2>/dev/null || true)" --argjson online "$online" \
   --argjson equipment "$equipment_json" --slurpfile tests "$results_file" '
   {schemaVersion:"2.0",product:"OnSiteSuite",version:$version,createdAt:$timestamp,
    platform:"linux",host:$hostname,equipamento:$equipment,onlineChecksAuthorized:($online==1),
    atendimento:{cliente:$client,chamado:$ticket,tecnico:$technician,serial:$serial},
    tests:$tests,
    summary:{total:($tests|length),ok:([$tests[]|select(.status=="OK")]|length),
     atencao:([$tests[]|select(.status=="ATENCAO")]|length),
     falha:([$tests[]|select(.status=="FALHA")]|length),
     inconclusivo:([$tests[]|select(.status=="INCONCLUSIVO")]|length),
     naoSuportado:([$tests[]|select(.status=="NAO_SUPORTADO")]|length)},
    disclaimer:"Resultado diagnóstico auxiliar; não substitui validação física e julgamento profissional."}'
}

# Renderiza um template numa única passada: {{campo}} recebe o valor de $2 (objeto JSON),
# escapado quando o modo é "html"; {{{campo}}} recebe o valor de $4 sem escape.
# Valores não são reprocessados, então um valor com "{{x}}" aparece literalmente.
ons_render_template() {
  local template="$1" fields_json="$2" mode="$3" raw_json="${4:-}"
  [[ -n "$raw_json" ]] || raw_json='{}'
  jq -rn --rawfile template "$template" --argjson fields "$fields_json" --argjson raw "$raw_json" --arg mode "$mode" '
    def text: if . == null then "" elif type == "string" then . else tostring end;
    $template | sub("\n$"; "")
    | gsub("\\{\\{(?<rawslot>\\{)?(?<key>[A-Za-z]+)\\}?\\}\\}";
        if .rawslot then ($raw[.key] | text)
        elif $mode == "html" then ($fields[.key] | text | @html)
        else ($fields[.key] | text) end)'
}

# Campos da página a partir do relatorio.json.
ons_report_page_fields() {
  jq -c --arg company "$ONS_COMPANY_NAME" '{
    version, company:$company, createdAt, host,
    marca:.equipamento.marca, modelo:.equipamento.modelo, numeroSerie:.equipamento.numeroSerie,
    serviceTag:.equipamento.serviceTag, tipo:.equipamento.tipo, processador:.equipamento.processador,
    memoria:.equipamento.memoria, armazenamento:.equipamento.armazenamento,
    cliente:.atendimento.cliente, chamado:.atendimento.chamado, tecnico:.atendimento.tecnico,
    serialInformado:.atendimento.serial} + .summary' "$1"
}

# Renderiza o laudo ("html" ou "text") a partir do relatorio.json.
ons_report_render() {
  local json="$1" mode="$2" extension sections='' test_fields
  local templates
  templates="$(ons_report_template_dir)"
  if [[ "$mode" == html ]]; then extension=html; else extension=txt; fi
  while IFS= read -r test_fields; do
    sections+="$(ons_render_template "$templates/secao.$extension" "$test_fields" "$mode")"$'\n'
  done < <(jq -c '.tests[] | {title, status, summary, evidence:.evidence.details, recommendations:(.recommendations|join("; "))}' "$json")
  ons_render_template "$templates/relatorio.$extension" "$(ons_report_page_fields "$json")" "$mode" \
    "$(jq -cn --arg sections "${sections%$'\n'}" '{secoes:$sections}')"
}

ons_write_reports() {
  local output="$1" version="$2" equipment_json="$3" client="$4" ticket="$5" technician="$6" serial="$7" online="$8" results_file="$9"
  local folder json
  folder="$(ons_report_folder "$output" "$ticket")"
  json="$folder/relatorio.json"
  ons_report_build_json "$version" "$equipment_json" "$client" "$ticket" "$technician" "$serial" "$online" "$results_file" > "$json"
  ons_report_render "$json" text > "$folder/relatorio.txt"
  ons_report_render "$json" html > "$folder/relatorio.html"
  chmod 600 -- "$json" "$folder/relatorio.txt" "$folder/relatorio.html" || true
  printf '%s\n' "$folder"
}
