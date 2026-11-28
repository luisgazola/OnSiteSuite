#!/usr/bin/env bash
# Prepara uma release: confere o estado do repositório, roda as suítes e cria a tag anotada vX.Y.Z.
# A publicação (pacotes, SHA256SUMS e página da release) é feita pela CI em .github/workflows/release.yml
# quando a tag chega ao GitHub. Sem --push, nada sai desta máquina.
# Uso: scripts/release.sh X.Y.Z [--push]
set -Eeuo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
version="${1:-}"; push="${2:-}"
fail() { printf 'Release recusada: %s\n' "$1" >&2; exit 1; }
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "versão inválida '$version' (use X.Y.Z)"
[[ -z "$push" || "$push" == --push ]] || fail "opção desconhecida '$push'"
cd -- "$ROOT"
[[ "$(git branch --show-current)" == main ]] || fail 'execute a partir do branch main'
[[ -z "$(git status --porcelain)" ]] || fail 'há alterações não commitadas'
git fetch -q origin main
[[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || fail 'main local difere de origin/main'
[[ "$(tr -d '\r\n' < VERSION)" == "$version" ]] || fail "VERSION contém $(tr -d '\r\n' < VERSION), não $version"
bash scripts/changelog-section.sh "$version" >/dev/null || fail "CHANGELOG.md sem a seção ## $version"
if git rev-parse -q --verify "refs/tags/v$version" >/dev/null || git ls-remote --exit-code --tags origin "refs/tags/v$version" >/dev/null 2>&1; then
  fail "a tag v$version já existe (tags publicadas não são reescritas)"
fi
bash tests/run-linux.sh
if command -v pwsh >/dev/null 2>&1; then pwsh -NoProfile -File tests/run-windows.ps1; else printf 'AVISO: pwsh ausente; suíte Windows fica a cargo da CI.\n'; fi
git tag -a "v$version" -m "OnSiteSuite v$version"
printf 'Tag v%s criada localmente.\n' "$version"
if [[ "$push" == --push ]]; then
  git push origin "refs/tags/v$version"
  printf 'Tag enviada; a CI publica a release em https://github.com/luisgazola/OnSiteSuite/releases/tag/v%s\n' "$version"
else
  printf 'Para publicar: git push origin refs/tags/v%s\n' "$version"
fi
