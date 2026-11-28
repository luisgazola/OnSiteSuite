#!/usr/bin/env bash
# Mini biblioteca de asserções para testes unitários Bash (sem dependências externas).
ONS_ASSERT_FAILURES=0
ONS_ASSERT_TOTAL=0

assert_true() {
  local description="$1"; shift
  ONS_ASSERT_TOTAL=$((ONS_ASSERT_TOTAL + 1))
  if "$@"; then return 0; fi
  ONS_ASSERT_FAILURES=$((ONS_ASSERT_FAILURES + 1))
  printf 'FALHOU: %s (esperado sucesso: %s)\n' "$description" "$*" >&2
}

assert_false() {
  local description="$1"; shift
  ONS_ASSERT_TOTAL=$((ONS_ASSERT_TOTAL + 1))
  if ! "$@"; then return 0; fi
  ONS_ASSERT_FAILURES=$((ONS_ASSERT_FAILURES + 1))
  printf 'FALHOU: %s (esperado falha: %s)\n' "$description" "$*" >&2
}

assert_equals() {
  local description="$1" expected="$2" actual="$3"
  ONS_ASSERT_TOTAL=$((ONS_ASSERT_TOTAL + 1))
  if [[ "$expected" == "$actual" ]]; then return 0; fi
  ONS_ASSERT_FAILURES=$((ONS_ASSERT_FAILURES + 1))
  printf 'FALHOU: %s\n  esperado: %q\n  obtido:   %q\n' "$description" "$expected" "$actual" >&2
}

assert_finish() {
  local suite="$1"
  if ((ONS_ASSERT_FAILURES > 0)); then
    printf '%s: %d de %d asserções falharam.\n' "$suite" "$ONS_ASSERT_FAILURES" "$ONS_ASSERT_TOTAL" >&2
    exit 1
  fi
  printf 'OK: %s (%d asserções).\n' "$suite" "$ONS_ASSERT_TOTAL"
}
