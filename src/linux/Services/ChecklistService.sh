#!/usr/bin/env bash
# Caso de uso do checklist físico; perguntas ficam na View (ONS_CHECKLIST_PROMPT).

# Conta respostas "n" no formato "Pergunta: resposta" (uma por linha).
ons_checklist_count_failures() {
  local answers="$1" line failures=0
  while IFS= read -r line; do
    [[ "$line" =~ :[[:space:]]n$ ]] && failures=$((failures + 1))
  done <<<"$answers"
  printf '%d' "$failures"
}

probe_checklist() {
  if [[ ! -t 0 ]]; then make_result 'NAO_SUPORTADO' 'Checklist requer terminal interativo' '' ''; return; fi
  local answers failures
  if ! answers="$("$ONS_CHECKLIST_PROMPT")"; then
    make_result 'INCONCLUSIVO' 'Checklist interrompido pelo técnico' '' ''
    return
  fi
  failures="$(ons_checklist_count_failures "$answers")"
  if ((failures)); then
    make_result 'ATENCAO' "$failures item(ns) marcado(s) com falha pelo técnico" "$answers" 'Registrar evidência e ação recomendada para cada falha.'
  else
    make_result 'OK' 'Checklist preenchido (respostas informadas pelo técnico)' "$answers" ''
  fi
}
