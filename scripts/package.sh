#!/usr/bin/env bash
# Monta o pacote de campo da versão em VERSION: só o necessário para executar
# (lançadores, src, config, VERSION, LICENSE, NOTICE.md e LEIA-ME.txt), sem testes,
# documentação de desenvolvimento nem arquivos de agentes.
# Gera OnSiteSuite-X.Y.Z.tar.gz, OnSiteSuite-X.Y.Z.zip e SHA256SUMS no diretório informado.
# Uso: scripts/package.sh DIRETÓRIO_DE_SAÍDA
set -Eeuo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fail() { printf 'Pacote recusado: %s\n' "$1" >&2; exit 1; }
out="${1:-}"
[[ -n "$out" ]] || { printf 'Uso: scripts/package.sh DIRETÓRIO_DE_SAÍDA\n' >&2; exit 2; }
for tool in git tar zip sha256sum; do command -v "$tool" >/dev/null 2>&1 || fail "ferramenta ausente: $tool"; done
git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail 'execute a partir de um clone Git do OnSiteSuite'

# Lista explícita do que vai a campo; o resto do repositório fica de fora.
readonly ONS_PACKAGE_PATHS=(onsite.sh OnSiteSuite.ps1 OnSiteSuite.cmd VERSION LICENSE NOTICE.md config src Reports/.gitkeep Logs/.gitkeep)
readonly ONS_PACKAGE_EXCLUDES=(':(exclude)src/templates/report/README.md')

version="$(tr -d '\r\n' < "$ROOT/VERSION")"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "VERSION inválida: '$version'"
name="OnSiteSuite-$version"
mkdir -p -- "$out"; out="$(CDPATH='' cd -- "$out" && pwd)"
stage="$(mktemp -d)"; trap 'rm -rf -- "$stage"' EXIT
dest="$stage/$name"; mkdir -- "$dest"

# Arquivos versionados ou novos (não ignorados) dentro da lista; lixo local ignorado não entra.
while IFS= read -r -d '' file; do
  [[ -f "$ROOT/$file" ]] || continue
  mkdir -p -- "$dest/$(dirname -- "$file")"
  cp -p -- "$ROOT/$file" "$dest/$file"
done < <(git -C "$ROOT" ls-files -z --cached --others --exclude-standard -- "${ONS_PACKAGE_PATHS[@]}" "${ONS_PACKAGE_EXCLUDES[@]}")
[[ -f "$dest/onsite.sh" && -d "$dest/src" && -d "$dest/config" ]] || fail 'arquivos essenciais ausentes'
chmod 0755 -- "$dest/onsite.sh"
sed "s/@VERSION@/$version/g" "$ROOT/scripts/package/LEIA-ME.txt" > "$dest/LEIA-ME.txt"

rm -f -- "$out/$name.tar.gz" "$out/$name.zip" "$out/SHA256SUMS"
( cd -- "$stage"
  tar --sort=name --owner=0 --group=0 --numeric-owner -czf "$out/$name.tar.gz" "$name"
  zip -qrX "$out/$name.zip" "$name" )
( cd -- "$out" && sha256sum "$name.tar.gz" "$name.zip" > SHA256SUMS )
printf '%s\n' "$out/$name.tar.gz" "$out/$name.zip" "$out/SHA256SUMS"
