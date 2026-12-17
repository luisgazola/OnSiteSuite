#!/usr/bin/env bash
# Pacote de campo: contém só o necessário, nada de testes, docs ou arquivos de agentes, e roda depois de extraído.
set -Euo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/tests/lib/assert.sh"
TMP="$(mktemp -d)"; trap 'rm -rf -- "$TMP"' EXIT
version="$(tr -d '\r\n' < "$ROOT/VERSION")"; name="OnSiteSuite-$version"

if ! command -v zip >/dev/null 2>&1 || ! command -v unzip >/dev/null 2>&1; then
  printf 'AVISO: zip/unzip ausentes; teste do pacote de campo ignorado.\n'; exit 0
fi
package() { bash "$ROOT/scripts/package.sh" "$@" >/dev/null 2>&1; }
assert_true 'empacotador conclui' package "$TMP/out"
assert_true 'gera .tar.gz' test -f "$TMP/out/$name.tar.gz"
assert_true 'gera .zip' test -f "$TMP/out/$name.zip"
assert_true 'SHA256SUMS confere' bash -c "cd '$TMP/out' && sha256sum -c --quiet SHA256SUMS"

tar_list="$(tar -tzf "$TMP/out/$name.tar.gz" | sed "s#^$name/##" | grep -v '/$' | sort)"
zip_list="$(unzip -Z1 "$TMP/out/$name.zip" | sed "s#^$name/##" | grep -v '/$' | sort)"
assert_equals 'zip e tar.gz têm os mesmos arquivos' "$tar_list" "$zip_list"
has() { grep -qxF -- "$1" <<<"$tar_list"; }
lacks() { ! grep -qE -- "$1" <<<"$tar_list"; }
for file in onsite.sh OnSiteSuite.ps1 OnSiteSuite.cmd VERSION LICENSE NOTICE.md LEIA-ME.txt \
            config/tests.json config/profiles.json config/report.schema.json \
            src/linux/App/Bootstrap.sh src/windows/App/Bootstrap.ps1 src/templates/report/relatorio.html \
            Reports/.gitkeep Logs/.gitkeep; do
  assert_true "contém $file" has "$file"
done
for pattern in '^AGENTS\.md$' '^CLAUDE\.md$' '^HANDOFF\.md$' '^REPORT\.md$' '^README' '^CONTRIBUTING' \
               '^CHANGELOG' '^MAINTAINERS' '^CODE_OF_CONDUCT' '^SECURITY' '^\.' '^tests/' '^docs/' \
               '^scripts/' '^PSScriptAnalyzer'; do
  assert_true "não contém $pattern" lacks "$pattern"
done
assert_equals 'único .md é o NOTICE.md' 'NOTICE.md' "$(grep -E '\.md$' <<<"$tar_list")"

mkdir -p "$TMP/x"
tar -xzf "$TMP/out/$name.tar.gz" -C "$TMP/x"
pkg="$TMP/x/$name"
assert_true 'onsite.sh executável no pacote' test -x "$pkg/onsite.sh"
assert_true 'LEIA-ME com a versão' grep -q "OnSiteSuite $version - pacote de campo" "$pkg/LEIA-ME.txt"
assert_false 'LEIA-ME sem marcador pendente' grep -q '@VERSION@' "$pkg/LEIA-ME.txt"
assert_true 'pacote lista perfis' bash -c "cd '$pkg' && ./onsite.sh --list-profiles | grep -q notebook"
assert_true 'pacote gera laudo' bash -c "cd '$pkg' && ./onsite.sh --tests system --quiet --output '$TMP/rep' >/dev/null"
assert_true 'laudo do pacote tem resumo do chamado' bash -c "compgen -G '$TMP/rep/*/*/*/*/resumo-chamado.txt' >/dev/null"
assert_false 'empacotador sem destino falha' package
assert_finish 'pacote de campo'
