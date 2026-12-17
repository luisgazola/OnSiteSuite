#!/usr/bin/env bash
# Adaptador de terminais graficos (GNOME Console / kgx e equivalentes).
# Adaptador de inicializacao do terminal grafico; coleta/relatorio seguem no worker.
# A escolha explicita evita fallback silencioso em terminais diferentes do solicitado.
# Resolve "auto" para o primeiro emulador instalado; valida o explícito.
ons_resolve_terminal() {
 local preferred="$1" candidate
 if [[ "$preferred" != auto ]]; then
  if command -v "$preferred" >/dev/null 2>&1; then printf '%s' "$preferred"; return 0; fi
  printf 'Terminal solicitado indisponivel: %s. Instale-o ou use --foreground.\n' "$preferred" >&2; return 2
 fi
 for candidate in "${ONS_SUPPORTED_TERMINALS[@]:1}"; do
  if command -v "$candidate" >/dev/null 2>&1; then printf '%s' "$candidate"; return 0; fi
 done
 printf 'Terminal grafico ausente: instale kgx (GNOME Console) ou use --foreground.\n' >&2; return 2
}
ons_launch_usb_terminal() {
 local root="$1" out="$2" interval="$3" samples="$4" preferred="${5:-auto}" baseline="${6:-}" terminal command_line
 local launch_dir launch_ack launch_log launcher_pid started=0 attempt
 local -a args=("$root/onsite.sh" --usb-monitor --foreground --output "$out" --usb-interval "$interval")
 ((samples>0)) && args+=(--usb-samples "$samples")
 [[ -n "$baseline" ]] && args+=(--usb-baseline "$baseline")
 if [[ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
  printf 'Ambiente grafico nao detectado. Use ./onsite.sh --usb-monitor --foreground\n' >&2; return 2
 fi
 if ! ons_is_valid_terminal "$preferred"; then
  printf 'Terminal invalido: %s (%s).\n' "$preferred" "$(IFS='|'; printf '%s' "${ONS_SUPPORTED_TERMINALS[*]}")" >&2; return 2
 fi
 terminal="$(ons_resolve_terminal "$preferred")" || return 2
 launch_dir="$(mktemp -d "${TMPDIR:-/tmp}/ons-usb-launch.XXXXXXXX")" || return 2
 chmod 700 "$launch_dir" 2>/dev/null || true
 launch_ack="$launch_dir/started"
 launch_log="$launch_dir/terminal.log"
 args+=(--usb-launch-ack "$launch_ack")
 case "$terminal" in
  kgx)
   # GNOME Console: "--" separa as opções do kgx do programa e seus argumentos.
   # Cada parâmetro segue como argv independente; evita --command e reinterpretação pelo shell.
   kgx -- bash "${args[@]}" >"$launch_log" 2>&1 & ;;
  gnome-terminal)
   gnome-terminal -- bash "${args[@]}" >"$launch_log" 2>&1 & ;;
  konsole)
   konsole -e bash "${args[@]}" >"$launch_log" 2>&1 & ;;
  xfce4-terminal)
   printf -v command_line '%q ' bash "${args[@]}"
   xfce4-terminal --disable-server --command "$command_line" >"$launch_log" 2>&1 & ;;
  xterm)
   xterm -T 'OnSiteSuite - Monitor USB' -e bash "${args[@]}" >"$launch_log" 2>&1 & ;;
 esac
 launcher_pid=$!
 # Um emulador pode retornar 0 mesmo quando o comando filho nunca é iniciado.
 # Só anunciamos sucesso após o serviço USB confirmar que está executando.
 for ((attempt=0; attempt<70; attempt++)); do
  if [[ -f "$launch_ack" ]]; then started=1; break; fi
  if ! kill -0 "$launcher_pid" 2>/dev/null; then
   wait "$launcher_pid" 2>/dev/null || true
   # A aplicação gráfica pode repassar a chamada a uma instância já em execução.
   # Mesmo nesse caso, damos tempo ao processo filho para iniciar.
  fi
  sleep 0.1
 done
 if ((started == 0)); then
  printf 'Falha: o monitor USB não confirmou abertura no terminal %s.\n' "$terminal" >&2
  if [[ -s "$launch_log" ]]; then
   printf 'Erros do terminal:\n' >&2
   sed -n '1,16p' "$launch_log" >&2
  fi
  printf 'Verifique com: %s --version\n' "$terminal" >&2
  printf 'Alternativa: ./onsite.sh --usb-monitor --foreground\n' >&2
  printf 'Arquivo de diagnóstico: %s\n' "$launch_log" >&2
  return 2
 fi
 rm -rf -- "$launch_dir"
 printf 'Monitor USB confirmado via %s. Encerre na nova janela com \q + ENTER.\n' "$terminal"
}

# Abre um arquivo no aplicativo padrão da sessão gráfica (xdg-open). Retorna 1 sem sessão
# gráfica ou sem xdg-open; o chamador mostra o caminho para o técnico abrir.
ons_open_document() {
  local file="$1"
  [[ -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ]] || return 1
  command -v xdg-open >/dev/null 2>&1 || return 1
  xdg-open "$file" >/dev/null 2>&1
}
