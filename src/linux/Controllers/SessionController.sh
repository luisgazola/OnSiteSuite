#!/usr/bin/env bash
# Controller: interpreta parâmetros, valida a combinação de opções e decide o fluxo.
# Não acessa hardware, não gera laudos e não desenha telas (delegados a Services/Views).
#
# As opções da sessão ficam num array associativo do chamador, acessado por nameref
# (local -n). Os helpers recebem o NOME do array, sem estado global.
#
# ShellCheck não acompanha namerefs para arrays associativos: lê _ons_opts[chave] como
# índice aritmético (SC2154) e a atribuição como string (SC2178). ONS_TEMP_DIR é lido em
# ons_cleanup (Bootstrap).
# shellcheck disable=SC2154,SC2178,SC2034

# Opções booleanas: flag da CLI -> chave em options.
declare -gA ONS_CLI_FLAGS=(
  [--list-tests]=list [--all]=all [--interactive]=interactive [--info]=info_only
  [--show-info]=show_info [--online]=online [--yes-print]=confirm_print [--quiet]=quiet
  [--usb-monitor]=usb_monitor [--foreground]=usb_foreground [--escpos-raw]=print_raw
  [--cut-after-each]=print_cut [--yes-cut]=confirm_cut
)
# Opções com valor: flag da CLI -> chave em options.
declare -gA ONS_CLI_VALUES=(
  [--tests]=tests [--client]=client [--ticket]=ticket [--technician]=technician
  [--serial]=serial [--symptom]=symptom [--output]=output [--print-test]=print_queue
  [--print-count]=print_count [--print-brand]=print_brand [--print-model]=print_model
  [--cut-mode]=cut_mode [--usb-interval]=usb_interval [--usb-samples]=usb_samples
  [--usb-terminal]=usb_terminal [--usb-baseline]=usb_baseline [--usb-launch-ack]=usb_launch_ack
)

ons_fail_usage() { printf '%s\n' "$1" >&2; return 2; }

ons_default_options() {
  local -n _ons_opts="$1"
  local root="$2" key
  for key in "${ONS_CLI_FLAGS[@]}"; do _ons_opts[$key]=0; done
  for key in "${ONS_CLI_VALUES[@]}"; do _ons_opts[$key]=''; done
  _ons_opts[help]=0
  _ons_opts[output]="$root/Reports"
  _ons_opts[print_count]=1
  _ons_opts[print_count_given]=0
  _ons_opts[print_brand]="$ONS_NOT_IDENTIFIED"
  _ons_opts[print_model]="$ONS_NOT_IDENTIFIED"
  _ons_opts[cut_mode]='full'
  _ons_opts[usb_interval]=1
  _ons_opts[usb_samples]=0
  _ons_opts[usb_terminal]='auto'
}

# Retorna 0 (ok), 2 (uso inválido). --help marca options[help]=1.
ons_parse_args() {
  local -n _ons_opts="$1"; shift
  local flag
  while (($#)); do
    flag="$1"
    if [[ -n "${ONS_CLI_FLAGS[$flag]:-}" ]]; then
      _ons_opts[${ONS_CLI_FLAGS[$flag]}]=1; shift
    elif [[ -n "${ONS_CLI_VALUES[$flag]:-}" ]]; then
      (($# >= 2)) || ons_fail_usage "Faltou valor para $flag" || return
      _ons_opts[${ONS_CLI_VALUES[$flag]}]="$2"
      [[ "$flag" == --print-count ]] && _ons_opts[print_count_given]=1
      shift 2
    elif [[ "$flag" == --help || "$flag" == -h ]]; then
      _ons_opts[help]=1; return 0
    else
      printf 'Opção desconhecida: %s\n' "$flag" >&2
      return 2
    fi
  done
}

ons_validate_usb_options() {
  local -n _ons_opts="$1"
  local baseline="${_ons_opts[usb_baseline]}"
  ons_is_valid_usb_samples "${_ons_opts[usb_samples]}" || ons_fail_usage 'Amostras USB inválidas (0..100000).' || return
  ons_is_valid_usb_interval "${_ons_opts[usb_interval]}" || ons_fail_usage 'Intervalo USB inválido (0.2..60 segundos).' || return
  [[ -n "$baseline" ]] || return 0
  if [[ ! -f "$baseline" || ! -r "$baseline" ]]; then
    ons_fail_usage "Baseline USB não encontrado ou ilegível: $baseline"; return
  fi
  baseline="$(realpath -- "$baseline")"
  _ons_opts[usb_baseline]="$baseline"
  ons_usb_check_baseline "$baseline" || return 2
  ((_ons_opts[usb_monitor])) || ons_fail_usage 'Use --usb-baseline apenas com --usb-monitor.'
}

ons_validate_print_options() {
  local -n _ons_opts="$1"
  local queue="${_ons_opts[print_queue]}"
  ons_is_valid_print_count "${_ons_opts[print_count]}" || ons_fail_usage 'Quantidade inválida: informe de 1 a 100 impressões.' || return
  ons_is_valid_cut_mode "${_ons_opts[cut_mode]}" || ons_fail_usage 'Corte inválido: full ou partial.' || return
  if [[ -z "$queue" ]] && ((_ons_opts[print_count_given] || _ons_opts[print_raw] || _ons_opts[print_cut] || _ons_opts[confirm_cut])); then
    ons_fail_usage 'Para a sequência de impressão, informe --print-test FILA.'; return
  fi
  if ((_ons_opts[print_cut])) && ((_ons_opts[print_raw] == 0 || _ons_opts[confirm_cut] == 0)); then
    ons_fail_usage 'Guilhotina exige --escpos-raw --cut-after-each --yes-cut (compatibilidade confirmada).'; return
  fi
  [[ -n "$queue" ]] || return 0
  ons_is_valid_queue_name "$queue" || ons_fail_usage 'Nome de fila CUPS inválido.' || return
  ((_ons_opts[confirm_print])) || ons_fail_usage 'Recusado: --print-test exige --yes-print (confirma saída física de papel).'
}

ons_run_usb_mode() {
  local -n _ons_opts="$1"
  local root="$2" version="$3"
  if ((_ons_opts[usb_foreground])); then
    ons_monitor_usb_foreground "$root" "${_ons_opts[output]}" "$version" "${_ons_opts[usb_interval]}" \
      "${_ons_opts[usb_samples]}" "${_ons_opts[usb_launch_ack]}" "${_ons_opts[usb_baseline]}"
  else
    ons_launch_usb_terminal "$root" "${_ons_opts[output]}" "${_ons_opts[usb_interval]}" \
      "${_ons_opts[usb_samples]}" "${_ons_opts[usb_terminal]}" "${_ons_opts[usb_baseline]}"
  fi
}

# Define options[tests] e options[interactive] conforme flags e presença de terminal.
ons_resolve_test_selection() {
  local -n _ons_opts="$1"
  local catalog="$2"
  ((_ons_opts[all])) && _ons_opts[tests]="$(ons_catalog_passive "$catalog")"
  if [[ -n "${_ons_opts[print_queue]}" && -z "${_ons_opts[tests]}" ]] && ((_ons_opts[all] == 0)); then
    _ons_opts[tests]=printer
  fi
  if [[ -z "${_ons_opts[tests]}" ]] && ((_ons_opts[interactive] == 0)) && [[ -t 0 && -t 1 ]]; then
    _ons_opts[interactive]=1
  fi
  [[ -n "${_ons_opts[tests]}" ]] || _ons_opts[tests]="$ONS_DEFAULT_TESTS"
  # Evita perder testes/relatórios por saída interativa sem terminal.
  if ((_ons_opts[interactive])) && { [[ ! -t 0 ]] || [[ ! -t 1 ]]; }; then
    ons_fail_usage 'A seleção interativa requer terminal. Use --tests ou --all.'
  fi
}

# Menu interativo. Retorna 0 para executar, 10 quando o técnico sai.
ons_run_interactive_menu() {
  local -n _ons_opts="$1"
  local root="$2" version="$3" catalog="$4"
  local -A menu_choice=() print_choice=()
  while :; do
    ons_select_tests "${_ons_opts[tests]}" "$version" "$catalog" menu_choice || return 10
    case "${menu_choice[action]}" in
      usb)
        if ! ons_launch_usb_terminal "$root" "${_ons_opts[output]}" "${_ons_opts[usb_interval]}" \
             "${_ons_opts[usb_samples]}" "${_ons_opts[usb_terminal]}" "${_ons_opts[usb_baseline]}"; then
          printf 'Não foi possível abrir uma segunda janela. Verifique o erro acima ou use --foreground.\n' >&2
        fi ;;
      print)
        ons_prompt_print_batch print_choice || continue
        _ons_opts[print_queue]="${print_choice[queue]}"; _ons_opts[print_count]="${print_choice[count]}"
        _ons_opts[print_brand]="${print_choice[brand]}"; _ons_opts[print_model]="${print_choice[model]}"
        _ons_opts[print_raw]="${print_choice[raw]}"; _ons_opts[print_cut]="${print_choice[cut]}"
        _ons_opts[confirm_print]=1; _ons_opts[confirm_cut]="${print_choice[cut]}"; _ons_opts[tests]='printer'
        return 0 ;;
      *) _ons_opts[tests]="${menu_choice[tests]}"; return 0 ;;
    esac
  done
}

# Executa diagnósticos, impressão opcional e grava laudos. Imprime a pasta do laudo.
ons_execute_session() {
  local -n _ons_opts="$1"
  local root="$2" version="$3" catalog="$4" equipment_json="$5"
  local tmp results_file folder
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/onsitesuite.XXXXXXXX")"
  ONS_TEMP_DIR="$tmp"
  trap 'ons_cleanup' EXIT
  results_file="$tmp/results.jsonl"
  ons_run_tests "$catalog" "${_ons_opts[tests]}" "$results_file" "$tmp" "${_ons_opts[online]}" \
    "${_ons_opts[symptom]}" "$root" "${_ons_opts[quiet]}" ons_progress ons_prompt_checklist
  if [[ -n "${_ons_opts[print_queue]}" ]]; then
    ons_run_print_batch "${_ons_opts[print_queue]}" "$((10#${_ons_opts[print_count]}))" \
      "${_ons_opts[print_brand]}" "${_ons_opts[print_model]}" "${_ons_opts[print_raw]}" \
      "${_ons_opts[print_cut]}" "${_ons_opts[cut_mode]}" "$version" "$tmp" "$results_file" ons_submit_print_job
  fi
  folder="$(ons_write_reports "${_ons_opts[output]}" "$version" "$equipment_json" "${_ons_opts[client]}" \
    "${_ons_opts[ticket]}" "${_ons_opts[technician]}" "${_ons_opts[serial]}" "${_ons_opts[online]}" "$results_file")"
  if [[ -n "${_ons_opts[print_queue]}" && -f "$tmp/ons-print.txt" ]]; then
    cp -- "$tmp/ons-print.txt" "$folder/comprovante-impressao.txt"
    chmod 600 "$folder/comprovante-impressao.txt" || true
  fi
  if ((_ons_opts[quiet])); then printf '%s\n' "$folder"; else ons_report_saved "$folder/relatorio.json" "$folder"; fi
}

ons_main() {
  local root="$1"; shift
  local -A options=()
  local version catalog equipment_json='' status
  version="$(ons_read_version "$root")"
  catalog="$root/config/tests.json"
  ons_default_options options "$root"

  ons_parse_args options "$@" || { status=$?; ons_usage "$version" >&2; return "$status"; }
  if ((options[help])); then ons_usage "$version"; return 0; fi
  ons_is_valid_terminal "${options[usb_terminal]}" || ons_fail_usage "Terminal invalido: ${options[usb_terminal]}" || return
  command -v jq >/dev/null 2>&1 || { printf 'Erro: jq é obrigatório (apt / dnf / pacman install jq).\n' >&2; return 3; }
  if ((options[list])); then ons_catalog_list "$catalog"; return 0; fi

  ons_validate_usb_options options || return
  if ((options[usb_monitor])); then ons_run_usb_mode options "$root" "$version"; return; fi

  ons_validate_print_options options || return
  ons_resolve_test_selection options "$catalog" || return

  if ((options[info_only] || options[interactive] || options[show_info])); then
    equipment_json="$(ons_collect_equipment)"
    if ((options[info_only] || options[quiet] == 0)); then ons_show_equipment "$equipment_json" "$version"; fi
    ((options[info_only])) && return 0
  fi
  if ((options[interactive])); then
    ons_run_interactive_menu options "$root" "$version" "$catalog" || return 0
  fi
  ons_catalog_validate "$catalog" "${options[tests]}" || return 2
  [[ -n "$equipment_json" ]] || equipment_json="$(ons_collect_equipment)"
  ons_execute_session options "$root" "$version" "$catalog" "$equipment_json"
}
