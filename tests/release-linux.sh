#!/usr/bin/env bash
# Ferramentas de release: extração das notas do CHANGELOG e versão SemVer.
set -Euo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/tests/lib/assert.sh"
TMP="$(mktemp -d)"; trap 'rm -rf -- "$TMP"' EXIT
cat > "$TMP/CHANGELOG.md" <<'MD'
# Changelog

## Não lançado

- Algo em andamento.

## 2.3.0 — Evolução (28/11/2026)

### Corrigido

- Item A.

## 2.2.0 — USB Diagnostic Lab

- Item antigo.
MD
section() { bash "$ROOT/scripts/changelog-section.sh" "$1" "$TMP/CHANGELOG.md"; }
assert_equals 'extrai só a seção da versão' $'### Corrigido\n\n- Item A.' "$(section 2.3.0)"
assert_equals 'última seção vai até o fim'  '- Item antigo.' "$(section 2.2.0)"
assert_false  'versão ausente falha'         section 9.9.9
assert_false  'versão inválida falha'        section 'v2.3'
assert_false  'não confunde 2.3.0 com 2.3.00' section 2.3.00
current_has_notes() { bash "$ROOT/scripts/changelog-section.sh" "$(tr -d '\r\n' < "$ROOT/VERSION")" "$ROOT/CHANGELOG.md" >/dev/null; }
assert_true   'CHANGELOG real tem a versão atual' current_has_notes
assert_finish 'ferramentas de release'
