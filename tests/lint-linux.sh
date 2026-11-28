#!/usr/bin/env bash
# Análise estática dos scripts Linux com ShellCheck (padrão: severidade info ou maior).
# Sem ShellCheck instalado: falha, a menos que ONS_LINT_OPTIONAL=1.
set -Eeuo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
if ! command -v shellcheck >/dev/null 2>&1; then
  if [[ "${ONS_LINT_OPTIONAL:-0}" == 1 ]]; then printf 'AVISO: shellcheck ausente; lint ignorado.\n'; exit 0; fi
  printf 'Erro: shellcheck não instalado.\n' >&2; exit 1
fi
# O ShellCheck resolve 'source "$ROOT/src/..."' relativo ao diretório atual: sem este cd,
# rodar de outra pasta perde as definições dos módulos e gera falsos SC2034/SC2329.
cd -- "$ROOT"
mapfile -d '' -t files < <(find src/linux tests scripts -name '*.sh' -print0 | sort -z)
files+=(onsite.sh)
shellcheck --shell=bash --severity="${ONS_LINT_SEVERITY:-info}" "${files[@]}"
printf 'OK: ShellCheck sem avisos em %d scripts.\n' "${#files[@]}"
