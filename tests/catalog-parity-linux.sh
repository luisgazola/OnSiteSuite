#!/usr/bin/env bash
# Paridade do catálogo: todo ID de config/tests.json tem coletor no Linux (probe_<id>)
# e um ramo no switch de Invoke-OnsWindowsProbe; nenhum ramo Windows fica órfão.
set -Euo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT_DIR="$ROOT"
source "$ROOT/tests/lib/assert.sh"
source "$ROOT/src/linux/App/Bootstrap.sh"
windows_adapter="$ROOT/src/windows/Adapters/WindowsProbeAdapter.ps1"
mapfile -t catalog_ids < <(jq -r '.tests[].id' "$ROOT/config/tests.json")
mapfile -t windows_ids < <(sed -nE "s/^[[:space:]]+'([a-z_]+)'[[:space:]]*\{.*/\1/p" "$windows_adapter" | sort -u)

has_linux_probe() { declare -F "probe_$1" >/dev/null; }
has_windows_branch() { printf '%s\n' "${windows_ids[@]}" | grep -qx -- "$1"; }
in_catalog() { printf '%s\n' "${catalog_ids[@]}" | grep -qx -- "$1"; }
dispatches_linux() { grep -qE "(^|[[:space:]])$1\) probe_$1 ;;" "$ROOT/src/linux/Services/DiagnosticService.sh"; }

for id in "${catalog_ids[@]}"; do
  assert_true "Linux define probe_$id" has_linux_probe "$id"
  assert_true "Linux despacha $id" dispatches_linux "$id"
  assert_true "Windows trata $id" has_windows_branch "$id"
done
for id in "${windows_ids[@]}"; do
  assert_true "ramo Windows '$id' existe no catálogo" in_catalog "$id"
done
assert_finish "paridade do catálogo (${#catalog_ids[@]} testes)"
