#!/usr/bin/env bash
# Perfis de atendimento (config/profiles.json): conjuntos prontos de testes do catálogo.
ons_profiles_file() { printf '%s/config/profiles.json' "$1"; }

# Uma linha por perfil: id<TAB>título<TAB>testes<TAB>descrição.
ons_profile_list() { jq -r '.profiles[] | [.id, .title, .tests, .description] | @tsv' "$1"; }

# Testes do perfil em stdout; retorna 1 se o perfil não existe.
ons_profile_tests() {
  local tests
  tests="$(jq -r --arg id "$2" '.profiles[] | select(.id==$id) | .tests' "$1")"
  [[ -n "$tests" ]] || return 1
  printf '%s' "$tests"
}

ons_profile_title() { jq -r --arg id "$2" '.profiles[] | select(.id==$id) | .title' "$1"; }
