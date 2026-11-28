#!/usr/bin/env bash
# Leitura do catálogo config/tests.json (fonte única dos IDs de teste).
ons_catalog_list() { jq -r '.tests[] | "\(.id)\t\(.title) [\(.kind)]"' "$1"; }
ons_catalog_passive() { jq -r '[.tests[] | select(.kind=="read-only") | .id] | join(",")' "$1"; }
ons_catalog_ids() { jq -r '.tests[].id' "$1"; }
ons_catalog_title() { jq -r --arg id "$2" '.tests[] | select(.id==$id) | .title' "$1"; }

# Valida formato (regex) e existência de todos os IDs com uma única leitura do catálogo.
ons_catalog_validate() {
  local file="$1" ids="$2" unknown
  if ! ons_is_valid_test_list "$ids"; then
    printf 'Lista de testes inválida: %s (use ids separados por vírgula, ex.: system,cpu)\n' "$ids" >&2
    return 2
  fi
  unknown="$(jq -r --arg ids "$ids" '
    ([.tests[].id]) as $known | $ids | split(",") | map(select(. as $id | $known | index($id) | not)) | first // empty
  ' "$file")"
  if [[ -n "$unknown" ]]; then
    printf 'Teste desconhecido: %s\n' "$unknown" >&2
    return 2
  fi
}
