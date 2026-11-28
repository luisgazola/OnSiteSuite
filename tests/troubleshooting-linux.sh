#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '\r\n' < "$ROOT/VERSION")"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
folder="$("$ROOT/onsite.sh" --tests troubleshooting --symptom sem_internet --quiet --output "$TMP")"
jq -e --arg version "$VERSION" '.schemaVersion=="2.0" and .version==$version and .summary.total==1 and
  .tests[0].id=="troubleshooting" and .tests[0].status=="INCONCLUSIVO" and
  (.tests[0].evidence.details|length>15)' "$folder/relatorio.json" >/dev/null
folder="$("$ROOT/onsite.sh" --tests troubleshooting --symptom sintoma_desconhecido --quiet --output "$TMP")"
jq -e '.tests[0].status=="INCONCLUSIVO" and (.tests[0].summary|contains("sem fluxo"))' "$folder/relatorio.json" >/dev/null
# Todo sintoma da base gera um plano numerado terminando em "Conclusão".
while IFS= read -r symptom; do
  folder="$("$ROOT/onsite.sh" --tests troubleshooting --symptom "$symptom" --quiet --output "$TMP")"
  jq -e --arg s "$symptom" '.tests[0].summary | contains("Plano orientativo criado para: " + $s)' "$folder/relatorio.json" >/dev/null
  jq -e '.tests[0].evidence.details | test("^1\\. ") and test("Conclusão$")' "$folder/relatorio.json" >/dev/null
done < <(jq -r 'keys[]' "$ROOT/config/troubleshooting-flows.json")
jq -e 'keys == ["bateria","disco_cheio","notebook_lento","sem_audio","sem_impressao","sem_internet","tela_com_problema"]' "$ROOT/config/troubleshooting-flows.json" >/dev/null
jq -e 'all(.[]; type=="array" and length>=4 and (last=="Conclusão"))' "$ROOT/config/troubleshooting-flows.json" >/dev/null
printf 'OK: troubleshooting: %s fluxos válidos e sintomas sem fluxo tratados.\n' "$(jq 'length' "$ROOT/config/troubleshooting-flows.json")"
