#!/usr/bin/env bash
# Preferências locais do técnico (fora do repositório): técnico padrão e pasta de laudos.
# Arquivo: $ONS_CONFIG_HOME/config.json, ou $XDG_CONFIG_HOME/onsitesuite/config.json,
# ou ~/.config/onsitesuite/config.json. Pasta 0700, arquivo 0600. Nunca guarda segredos.
ONS_CONFIG_KEYS=(technician output)

ons_config_dir() {
  if [[ -n "${ONS_CONFIG_HOME:-}" ]]; then printf '%s' "$ONS_CONFIG_HOME"; return; fi
  printf '%s/onsitesuite' "${XDG_CONFIG_HOME:-${HOME:-.}/.config}"
}
ons_config_file() { printf '%s/config.json' "$(ons_config_dir)"; }

ons_config_is_key() {
  local key
  for key in "${ONS_CONFIG_KEYS[@]}"; do [[ "$1" == "$key" ]] && return 0; done
  return 1
}

# Valor da chave em stdout; vazio se o arquivo, a chave ou o valor forem inválidos.
ons_config_get() {
  local key="$1" file value
  ons_config_is_key "$key" || return 1
  file="$(ons_config_file)"
  [[ -r "$file" ]] || return 0
  value="$(jq -r --arg key "$key" 'if type=="object" and (.[$key]|type)=="string" then .[$key] else empty end' "$file" 2>/dev/null)" || return 0
  ons_is_valid_session_text "$value" && printf '%s' "$value"
  return 0
}

# Grava a chave preservando as demais (escrita atômica).
ons_config_set() {
  local key="$1" value="$2" dir file tmp current='{}'
  ons_config_is_key "$key" && ons_is_valid_session_text "$value" || return 1
  dir="$(ons_config_dir)"; file="$dir/config.json"
  mkdir -p -- "$dir" && chmod 700 -- "$dir" || return 1
  if [[ -r "$file" ]] && jq -e 'type=="object"' "$file" >/dev/null 2>&1; then current="$(cat -- "$file")"; fi
  tmp="$(mktemp "$dir/.config.XXXXXX")" || return 1
  if jq --arg key "$key" --arg value "$value" '.[$key]=$value' <<<"$current" > "$tmp"; then
    chmod 600 -- "$tmp" && mv -f -- "$tmp" "$file"
  else
    rm -f -- "$tmp"; return 1
  fi
}
