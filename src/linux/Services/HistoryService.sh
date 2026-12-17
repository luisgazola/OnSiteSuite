#!/usr/bin/env bash
# Histórico local de laudos: lê os relatorio.json já gravados na pasta de saída.
ONS_HISTORY_LIMIT=10

# Laudos mais recentes primeiro, um por linha:
# createdAt<TAB>chamado<TAB>cliente<TAB>ok<TAB>atencao<TAB>falha<TAB>pasta.
ons_history_list() {
  local output="$1" limit="${2:-$ONS_HISTORY_LIMIT}" file
  [[ -d "$output" ]] || return 0
  while IFS= read -r file; do
    jq -r --arg folder "${file%/relatorio.json}" '
      select(.product=="OnSiteSuite" and (.summary|type)=="object")
      | [.createdAt, (.atendimento.chamado // ""), (.atendimento.cliente // ""),
         .summary.ok, .summary.atencao, .summary.falha, $folder] | @tsv' "$file" 2>/dev/null || true
  done < <(find "$output" -mindepth 1 -maxdepth 5 -type f -name relatorio.json -printf '%T@\t%p\n' 2>/dev/null \
            | sort -t $'\t' -k1,1nr -k2,2r | head -n "$limit" | cut -f2-)
}

# Pasta do laudo mais recente; retorna 1 se não houver.
ons_history_latest() {
  local line
  line="$(ons_history_list "$1" 1)"
  [[ -n "$line" ]] || return 1
  printf '%s' "${line##*$'\t'}"
}
