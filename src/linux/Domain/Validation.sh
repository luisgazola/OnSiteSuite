#!/usr/bin/env bash
# Regras de validação de entrada (puras, sem I/O): fonte única para Controller e Views.
# Cada função retorna 0 (válido) ou 1 (inválido) e não imprime mensagens.

ONS_SUPPORTED_TERMINALS=(auto kgx gnome-terminal konsole xfce4-terminal xterm)
ONS_PRINT_COUNT_MAX=100
ONS_USB_SAMPLES_MAX=100000
# Intervalo USB em microssegundos para comparação inteira (0.2 s .. 60 s).
ONS_USB_INTERVAL_MIN_US=200000
ONS_USB_INTERVAL_MAX_US=60000000

ONS_QUEUE_NAME_REGEX='^[A-Za-z0-9._-]+$'
ONS_TEST_LIST_REGEX='^[a-z_]+(,[a-z_]+)*$'
ONS_INTERVAL_REGEX='^([0-9]{1,3})([.]([0-9]{1,6}))?$'

ons_is_valid_queue_name() { [[ "${1:-}" =~ $ONS_QUEUE_NAME_REGEX ]]; }

ons_is_valid_print_count() {
  [[ "${1:-}" =~ ^[0-9]{1,3}$ ]] && ((10#$1 >= 1 && 10#$1 <= ONS_PRINT_COUNT_MAX))
}

ons_is_valid_usb_samples() {
  [[ "${1:-}" =~ ^[0-9]{1,6}$ ]] && ((10#$1 <= ONS_USB_SAMPLES_MAX))
}

ons_is_valid_usb_interval() {
  [[ "${1:-}" =~ $ONS_INTERVAL_REGEX ]] || return 1
  local integer_part="${BASH_REMATCH[1]}" fraction_part="${BASH_REMATCH[3]:-0}000000"
  local microseconds=$((10#$integer_part * 1000000 + 10#${fraction_part:0:6}))
  ((microseconds >= ONS_USB_INTERVAL_MIN_US && microseconds <= ONS_USB_INTERVAL_MAX_US))
}

ons_is_valid_cut_mode() { [[ "${1:-}" == full || "${1:-}" == partial ]]; }

ons_is_valid_terminal() {
  local candidate="${1:-}" terminal
  for terminal in "${ONS_SUPPORTED_TERMINALS[@]}"; do
    [[ "$candidate" == "$terminal" ]] && return 0
  done
  return 1
}

ons_is_valid_test_list() { [[ "${1:-}" =~ $ONS_TEST_LIST_REGEX ]]; }

ons_is_valid_checklist_answer() { [[ "${1:-}" =~ ^(s|n|na)$ ]]; }

# Converte texto livre em chave de fluxo: "  Notebook Lento " -> notebook_lento.
ons_normalize_symptom() {
  local value
  value="$(printf '%s' "${1:-}" | sed -E \
    -e 's/á|à|â|ã|Á|À|Â|Ã/a/g' -e 's/é|ê|É|Ê/e/g' -e 's/í|Í/i/g' \
    -e 's/ó|ô|õ|Ó|Ô|Õ/o/g' -e 's/ú|ü|Ú|Ü/u/g' -e 's/ç|Ç/c/g')"
  value="${value,,}"
  value="$(printf '%s' "$value" | LC_ALL=C sed -E -e 's/[^a-z0-9]+/_/g' -e 's/^_+|_+$//g')"
  case "$value" in
    lento|lentidao|notebook_lento|computador_lento) printf 'notebook_lento' ;;
    wifi|wi_fi|rede|sem_rede|sem_internet) printf 'sem_internet' ;;
    impressora|nao_imprime|sem_impressao|impressao) printf 'sem_impressao' ;;
    audio|som|sem_som|sem_audio) printf 'sem_audio' ;;
    tela|video|monitor|sem_video|tela_com_problema) printf 'tela_com_problema' ;;
    disco|disco_cheio|sem_espaco|armazenamento_cheio) printf 'disco_cheio' ;;
    *) printf '%s' "$value" ;;
  esac
}

# Perfil de atendimento (config/profiles.json): minúsculas, dígitos e "_", começando por letra.
ONS_PROFILE_ID_REGEX='^[a-z][a-z0-9_]{0,31}$'
ons_is_valid_profile_id() { [[ "${1:-}" =~ $ONS_PROFILE_ID_REGEX ]]; }

# Dados do atendimento (cliente, chamado, técnico, serial): até 200 caracteres, sem controle.
ONS_SESSION_TEXT_MAX=200
ons_is_valid_session_text() {
  local value="${1-}"
  ((${#value} <= ONS_SESSION_TEXT_MAX)) && [[ ! "$value" =~ [[:cntrl:]] ]]
}
