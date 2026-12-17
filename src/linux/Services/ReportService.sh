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
  local base suffix=1
  base="$output/$(date -u +%Y/%m/%d)/${label}-$(date -u +%H%M%S)-$$"
  mkdir -p -- "$(dirname -- "$base")"
  # Dois laudos no mesmo segundo e processo não compartilham pasta (mkdir sem -p falha se existir).
  folder="$base"
  until mkdir -- "$folder" 2>/dev/null; do suffix=$((suffix + 1)); folder="$base-$suffix"; done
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

# Bloco "Comparação com laudo anterior" ("html" ou "text"); vazio sem comparacao.json.
ons_report_comparison_block() {
  local comparison="$1" mode="$2" extension rows='' row_fields templates
  [[ -f "$comparison" ]] || return 0
  templates="$(ons_report_template_dir)"
  if [[ "$mode" == html ]]; then extension=html; else extension=txt; fi
  while IFS= read -r row_fields; do
    rows+="$(ons_render_template "$templates/comparacao-linha.$extension" "$row_fields" "$mode")"$'\n'
  done < <(jq -c '.tests[] | {title, before:(.before // "—"), after:(.after // "—"), change}' "$comparison")
  ons_render_template "$templates/comparacao.$extension" \
    "$(jq -c '.summary + {referencia:.reference.createdAt}' "$comparison")" "$mode" \
    "$(jq -cn --arg rows "${rows%$'\n'}" '{linhas:$rows}')"
}

# Renderiza o laudo ("html" ou "text") a partir do relatorio.json.
ons_report_render() {
  local json="$1" mode="$2" extension sections='' test_fields comparison
  local templates
  templates="$(ons_report_template_dir)"
  if [[ "$mode" == html ]]; then extension=html; else extension=txt; fi
  while IFS= read -r test_fields; do
    sections+="$(ons_render_template "$templates/secao.$extension" "$test_fields" "$mode")"$'\n'
  done < <(jq -c '.tests[] | {title, status, summary, evidence:.evidence.details, recommendations:(.recommendations|join("; "))}' "$json")
  comparison="$(ons_report_comparison_block "$(dirname -- "$json")/comparacao.json" "$mode")"
  ons_render_template "$templates/relatorio.$extension" "$(ons_report_page_fields "$json")" "$mode" \
    "$(jq -cn --arg sections "${sections%$'\n'}" --arg comparison "$comparison" '{secoes:$sections, comparacao:$comparison}')"
}

# Pendências (FALHA, ATENCAO, INCONCLUSIVO, nesta ordem), uma linha por teste.
ons_report_pending_lines() {
  jq -r '
    [.tests[] | select(.status|IN("FALHA","ATENCAO","INCONCLUSIVO"))]
    | sort_by({"FALHA":0,"ATENCAO":1,"INCONCLUSIVO":2}[.status])
    | if length == 0 then "- Nenhuma pendência: sem falhas, alertas ou resultados inconclusivos."
      else .[] | "- [\(.status)] \(.title): \(.summary)"
                 + (if (.recommendations|length) > 0 then " Orientação: \(.recommendations|join("; "))" else "" end)
      end' "$1"
}

# Texto curto para colar no chamado (resumo-chamado.txt).
ons_report_ticket_summary() {
  local json="$1" comparison
  comparison="$(ons_report_comparison_block "$(dirname -- "$json")/comparacao.json" text)"
  ons_render_template "$(ons_report_template_dir)/resumo-chamado.txt" "$(ons_report_page_fields "$json")" text \
    "$(jq -cn --arg pending "$(ons_report_pending_lines "$json")" --arg comparison "$comparison" '{pendencias:$pending, comparacao:$comparison}')"
}

# $10 (opcional) = perfil usado; $11 (opcional) = relatorio.json de referência para comparar.
ons_write_reports() {
  local output="$1" version="$2" equipment_json="$3" client="$4" ticket="$5" technician="$6" serial="$7" online="$8" results_file="$9"
  local profile="${10:-}" reference="${11:-}"
  local folder json file
  folder="$(ons_report_folder "$output" "$ticket")"
  json="$folder/relatorio.json"
  ons_report_build_json "$version" "$equipment_json" "$client" "$ticket" "$technician" "$serial" "$online" "$results_file" \
    | jq --arg profile "$profile" 'if $profile == "" then . else . + {perfil:$profile} end' > "$json"
  if [[ -n "$reference" ]]; then
    ons_compare_reports "$reference" "$json" > "$folder/comparacao.json"
    jq --slurpfile comparison "$folder/comparacao.json" \
      '. + {comparacao:{arquivo:"comparacao.json", referencia:$comparison[0].reference.createdAt, summary:$comparison[0].summary}}' \
      "$json" > "$json.tmp" && mv -f -- "$json.tmp" "$json"
  fi
  ons_report_render "$json" text > "$folder/relatorio.txt"
  ons_report_render "$json" html > "$folder/relatorio.html"
  ons_report_ticket_summary "$json" > "$folder/resumo-chamado.txt"
  for file in relatorio.json relatorio.txt relatorio.html resumo-chamado.txt comparacao.json; do
    [[ -f "$folder/$file" ]] && chmod 600 -- "$folder/$file"
  done
  printf '%s\n' "$folder"
}
