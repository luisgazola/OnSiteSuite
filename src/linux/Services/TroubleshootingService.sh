#!/usr/bin/env bash
# Guia de troubleshooting derivado da base de conhecimento; não executa reparos.
# Entradas por escopo dinâmico: SYMPTOM e ROOT_DIR (definidos por ons_run_tests).

ons_troubleshooting_steps() {
  local flows_file="$1" symptom_key="$2"
  jq -r --arg symptom "$symptom_key" '
    .[$symptom] // empty
    | if type=="array" then to_entries | map("\(.key+1). \(.value)") | join("\n") else "" end
  ' "$flows_file"
}

probe_troubleshooting() {
  if [[ -z "${SYMPTOM:-}" ]]; then
    make_result "INCONCLUSIVO" "Sintoma não informado (--symptom)" '' \
      "Use --symptom com um destes: $(jq -r 'keys | join(", ")' "$ROOT_DIR/config/troubleshooting-flows.json")."
    return
  fi
  local symptom_key steps
  symptom_key="$(ons_normalize_symptom "$SYMPTOM")"
  steps="$(ons_troubleshooting_steps "$ROOT_DIR/config/troubleshooting-flows.json" "$symptom_key")"
  if [[ -z "$steps" ]]; then
    make_result "INCONCLUSIVO" "Sintoma sem fluxo específico na base de conhecimento" "Sintoma: $SYMPTOM" 'Defina novo fluxo e revise com o responsável técnico.'
  else
    make_result "INCONCLUSIVO" "Plano orientativo criado para: $symptom_key (etapas ainda dependem do técnico)" "$steps" 'Registre verificações e resultados reais antes de atribuir causa e reparo.'
  fi
}
