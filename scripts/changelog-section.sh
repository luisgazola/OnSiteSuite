#!/usr/bin/env bash
# Imprime as notas de uma versão do CHANGELOG.md (texto entre "## X.Y.Z" e o próximo "## ").
# Uso: scripts/changelog-section.sh X.Y.Z [CHANGELOG.md]. Sai com 1 se a versão não existir ou estiver vazia.
set -Eeuo pipefail
version="${1:-}"
changelog="${2:-$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)/CHANGELOG.md}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { printf 'Versão inválida: %s (use X.Y.Z)\n' "$version" >&2; exit 1; }
notes="$(awk -v version="$version" '
  /^## / { if (found) exit; split($0, words, " "); if (words[2] == version) { found = 1; next } }
  found { print }
' "$changelog" | sed -e '/./,$!d' | sed -e ':a' -e '/^\n*$/{$d;N;ba' -e '}')"
[[ -n "$notes" ]] || { printf 'Seção %s não encontrada em %s\n' "$version" "$changelog" >&2; exit 1; }
printf '%s\n' "$notes"
