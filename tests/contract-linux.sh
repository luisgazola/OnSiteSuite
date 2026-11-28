#!/usr/bin/env bash
# Contrato de relatório v2: validado por JSON Schema quando há validador (python3 jsonschema ou pwsh).
set -Eeuo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '\r\n' < "$ROOT/VERSION")"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
folder="$("$ROOT/onsite.sh" --tests system --quiet --output "$TMP")"
file="$folder/relatorio.json"
jq -e --arg version "$VERSION" '.schemaVersion=="2.0" and .product=="OnSiteSuite" and .version==$version and
  .equipamento.numeroSerie and (.tests|length==1) and .summary.total==1' "$file" >/dev/null
source "$ROOT/tests/lib/json-schema.sh"
status=0; ons_test_validate_schema "$ROOT/config/report.schema.json" "$file" || status=$?
case "$status" in
  0) echo "OK: contrato JSON 2.0 + JSON Schema 2020-12 ($ONS_SCHEMA_VALIDATOR)." ;;
  77) echo 'OK: contrato JSON 2.0 (sem validador de JSON Schema: instale python3-jsonschema ou PowerShell 7).' ;;
  *) echo 'Falha: relatorio.json não segue config/report.schema.json.' >&2; exit 1 ;;
esac
