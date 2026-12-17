#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
# Isola as preferências locais do técnico (~/.config/onsitesuite) durante os testes.
ONS_CONFIG_HOME="$(mktemp -d)"; export ONS_CONFIG_HOME
trap 'rm -rf -- "$ONS_CONFIG_HOME"' EXIT
ONS_LINT_OPTIONAL=1 bash "$ROOT/tests/lint-linux.sh"
for test in check-catalog unit-validation-linux controller-linux view-linux catalog-parity-linux report-linux release-linux regression-linux equipment-linux architecture-linux smoke-linux contract-linux troubleshooting-linux daily-use-linux package-linux cleanup-linux; do
  bash "$ROOT/tests/$test.sh"
done

bash "$ROOT/tests/usb-monitor-linux.sh"
bash "$ROOT/tests/usb-analysis-linux.sh"
bash "$ROOT/tests/terminal-linux.sh"
bash "$ROOT/tests/printing-linux.sh"
printf 'OK: suíte completa Linux v%s.\n' "$(tr -d '\r\n' < "$ROOT/VERSION")"
