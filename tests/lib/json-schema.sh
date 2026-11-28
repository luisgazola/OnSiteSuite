#!/usr/bin/env bash
# Valida um JSON contra um JSON Schema 2020-12 com o validador disponível:
# python3 jsonschema, senão PowerShell 7 (Test-Json). Saída: 0 válido, 1 inválido, 77 sem validador.
# Escreve em ONS_SCHEMA_VALIDATOR qual validador foi usado.
# shellcheck disable=SC2034 # ONS_SCHEMA_VALIDATOR é saída lida por quem chama
ons_test_validate_schema() {
  local schema="$1" document="$2"
  if python3 -c 'import jsonschema' >/dev/null 2>&1; then
    ONS_SCHEMA_VALIDATOR='python3 jsonschema'
    python3 - "$schema" "$document" <<'PY'
import json, sys
from jsonschema import Draft202012Validator
schema = json.load(open(sys.argv[1], encoding='utf-8'))
data = json.load(open(sys.argv[2], encoding='utf-8'))
errors = sorted(Draft202012Validator(schema).iter_errors(data), key=lambda e: list(e.path))
for error in errors:
    print(f"{'/'.join(map(str, error.path)) or '<raiz>'}: {error.message}", file=sys.stderr)
sys.exit(1 if errors else 0)
PY
  elif command -v pwsh >/dev/null 2>&1; then
    ONS_SCHEMA_VALIDATOR='PowerShell Test-Json'
    # shellcheck disable=SC2016 # $env:... é código PowerShell, não expansão do Bash
    ONS_SCHEMA_FILE="$schema" ONS_SCHEMA_DOCUMENT="$document" pwsh -NoProfile -NonInteractive -Command \
      'if (Test-Json -LiteralPath $env:ONS_SCHEMA_DOCUMENT -SchemaFile $env:ONS_SCHEMA_FILE -ErrorAction SilentlyContinue -ErrorVariable problems) { exit 0 }
       $problems | ForEach-Object { [Console]::Error.WriteLine($_.Exception.Message) }; exit 1'
  else
    ONS_SCHEMA_VALIDATOR=''
    return 77
  fi
}
