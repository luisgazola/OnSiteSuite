#!/usr/bin/env bash
# View de terminal: ajuda, menu, progresso e perguntas. Não executa diagnósticos.
# As escolhas do técnico voltam num array associativo do chamador (nameref), sem globais.
ons_usage() {
local version="${1:-}"
printf 'OnSiteSuite %s — diagnóstico local Linux | Excelsior Soluções\n' "${version:-?}"
cat <<'HELP'
Uso: ./onsite.sh [opções]
  --list-tests                 Lista códigos de testes disponíveis
  --info                       Exibe identificação do equipamento e sai
  --show-info                  Mostra o painel também em execução não interativa
  --tests system,cpu,storage   Seleciona testes específicos
  --profile ID                 Usa um perfil pronto (rapido, notebook, pdv, rede, entrega)
  --list-profiles              Lista os perfis de config/profiles.json
  --all                        Executa todas as sondagens passivas (exceto checklist)
  --interactive                Abre seleção de testes no terminal
  --online                     Autoriza sondagens de rede externas
  --client NOME                Cliente opcional
  --ticket CODIGO              OS/chamado opcional
  --technician NOME            Técnico opcional
  --serial SERIAL              Serial opcional (não coletado automaticamente)
  --symptom TEXTO              Guia por sintoma (ex.: "notebook lento", "sem internet", impressora;
                               lista completa em config/troubleshooting-flows.json)
  --output DIRETORIO           Destino dos relatórios
  --compare-with ARQUIVO       Compara com um relatorio.json anterior (antes/depois do reparo)
  --history                    Lista os últimos laudos da pasta de saída
  --open-last                  Abre o laudo HTML mais recente
  --print-test NOME_DA_FILA    Envia página de teste CUPS, somente com --yes-print
  --print-count N              1, 3, 5 ou número de 1 a 100 (padrão: 1)
  --print-brand MARCA          Marca da impressora (opcional)
  --print-model MODELO         Modelo da impressora (opcional)
  --escpos-raw                 Envio RAW ESC/POS somente para impressora compatível
  --cut-after-each             Comando de guilhotina após cada comprovante (RAW ESC/POS)
  --cut-mode full|partial      Tipo de corte ESC/POS (padrão: full)
  --yes-cut                    Confirma autorização e compatibilidade da guilhotina
  --yes-print                  Confirma explicitamente envio físico de papel
  --usb-monitor                Abre monitor USB contínuo em OUTRO terminal gráfico
  --foreground                 Com --usb-monitor, usa o terminal atual
  --usb-terminal NOME          auto|kgx|gnome-terminal|konsole|xfce4-terminal|xterm
  --usb-interval SEGUNDOS      Intervalo das sondagens (0.2 a 60; padrão 1)
  --usb-samples N              Limita amostras em execução supervisionada / teste
  --usb-baseline ARQUIVO       Compara com usb-resumo.json de sessão anterior
  --quiet                      Mostra apenas caminho do relatório
  --help                       Exibe esta ajuda
Sem opções, abre seleção se houver terminal; em automação executa conjunto padrão.
Nenhuma elevação ou reparo automático. Rede externa exige --online.
HELP
}
# Saída em $4 (array associativo): [action]=tests|usb|print|details|history, [tests]=ids
# separados por vírgula (a seleção atual, em toda ação) e [profile]=perfil aplicado ('' se a
# seleção foi alterada à mão). $5 = config/profiles.json (opcional), $6 = perfil atual.
# Retorna 10 quando o técnico sai (q) ou a entrada termina.
ons_select_tests() {
 local current="$1" version="$2" catalog="$3" profiles="${5:-}" profile="${6:-}" id title answer mark i picked=
 local -n _ons_choice="$4"
 # shellcheck disable=SC2154 # chaves de array associativo via nameref (ShellCheck lê como índice)
 _ons_choice=([action]='' [tests]='' [profile]='')
 local -a ids initial
 local -A chosen=() titles=()
 # Uma leitura do catálogo por menu (antes: um processo jq por item a cada redesenho).
 while IFS=$'\t' read -r id title; do ids+=("$id"); titles["$id"]="$title"; done \
   < <(jq -r '.tests[] | "\(.id)\t\(.title)"' "$catalog")
 IFS=',' read -r -a initial <<<"$current"
 for id in "${initial[@]}"; do chosen["$id"]=1; done
 while :; do
   printf '\n--- MENU DE TESTES | OnSiteSuite v%s%s ---\n' "$version" "${profile:+ | perfil: $profile}"
   for i in "${!ids[@]}"; do
      id="${ids[$i]}"; [[ "${chosen[$id]:-}" == 1 ]] && mark='x' || mark=' '
      printf '%2d. [%s] %s\n' "$((i+1))" "$mark" "${titles[$id]}"
   done
   printf 'f=Perfis | a=Todos passivos | d=Dados do atendimento | r=Executar | h=Histórico\n'
   printf 'u=Monitor USB (nova janela) | p=Imprimir recibos | q=Sair\n'
   read -r -p 'Escolha: ' answer || return 10
   case "$answer" in
     u|U) _ons_choice[action]=usb ;;
     p|P) _ons_choice[action]=print ;;
     d|D) _ons_choice[action]=details ;;
     h|H) _ons_choice[action]=history ;;
     r|R) _ons_choice[action]=tests ;;
     q|Q) return 10 ;;
     f|F) if [[ -n "$profiles" ]] && ons_prompt_profile "$profiles" picked; then
            chosen=(); profile="$picked"
            IFS=',' read -r -a initial <<<"$(ons_profile_tests "$profiles" "$profile")"
            for id in "${initial[@]}"; do chosen["$id"]=1; done
          fi
          continue ;;
     a|A) profile=''
          while IFS= read -r id; do chosen["$id"]=1; done < <(jq -r '.tests[] | select(.kind == "read-only") | .id' "$catalog")
          continue ;;
     *) if [[ "$answer" =~ ^[0-9]+$ ]] && ((10#$answer >= 1 && 10#$answer <= ${#ids[@]})); then
          id="${ids[$((10#$answer-1))]}"; profile=''
          if [[ "${chosen[$id]:-}" == 1 ]]; then unset 'chosen[$id]'; else chosen["$id"]=1; fi
        else printf 'Opção inválida.\n'; fi
        continue ;;
   esac
   for id in "${ids[@]}"; do
     if [[ "${chosen[$id]:-}" == 1 ]]; then _ons_choice[tests]+="${_ons_choice[tests]:+,}$id"; fi
   done
   _ons_choice[profile]="$profile"
   return 0
 done
}

# Lista os perfis e devolve o id escolhido em $2 (nameref). Retorna 1 se cancelado.
ons_prompt_profile() {
 local profiles="$1" id title tests description answer i
 local -n _ons_profile="$2"
 local -a ids=()
 printf '\nPerfis de atendimento:\n'
 while IFS=$'\t' read -r id title tests description; do
   ids+=("$id"); printf '%2d. %-26s %s\n' "${#ids[@]}" "$title" "$description"
 done < <(ons_profile_list "$profiles")
 read -r -p 'Perfil (número; ENTER = voltar): ' answer || return 1
 if [[ "$answer" =~ ^[0-9]+$ ]] && ((10#$answer >= 1 && 10#$answer <= ${#ids[@]})); then
   i=$((10#$answer - 1)); _ons_profile="${ids[$i]}"; return 0
 fi
 [[ -z "$answer" ]] || printf 'Perfil inválido.\n'
 return 1
}

# Pergunta cliente, chamado, técnico e serial. ENTER mantém o valor atual; "-" apaga.
# $1 = nameref de entrada e saída com [client] [ticket] [technician] [serial]; ao final
# [save_technician]=1 se o técnico pediu para salvar o nome como padrão. Retorna 1 no fim da entrada.
ons_prompt_session_details() {
 local -n _ons_details="$1"
 local key label answer previous_technician="${_ons_details[technician]:-}"
 local -a keys=(client ticket technician serial) labels=('Cliente' 'Chamado/OS' 'Técnico' 'Serial informado')
 printf '\nDados do atendimento (ENTER mantém; "-" apaga):\n'
 for key in 0 1 2 3; do
   label="${labels[$key]}"; key="${keys[$key]}"
   while :; do
     read -r -p "$label [${_ons_details[$key]:-}]: " answer || return 1
     [[ -z "$answer" ]] && break
     [[ "$answer" == - ]] && answer=''
     if ons_is_valid_session_text "$answer"; then _ons_details[$key]="$answer"; break; fi
     printf 'Texto inválido (até %d caracteres, sem caracteres de controle).\n' "$ONS_SESSION_TEXT_MAX"
   done
 done
 # shellcheck disable=SC2154 # chave de array associativo via nameref (lida como índice)
 _ons_details[save_technician]=0
 if [[ -n "${_ons_details[technician]}" && "${_ons_details[technician]}" != "$previous_technician" ]]; then
   read -r -p 'Salvar este técnico como padrão neste computador? [s/N]: ' answer || return 1
   [[ "$answer" =~ ^[sS]$ ]] && _ons_details[save_technician]=1
 fi
 return 0
}

# Lista os sintomas de config/troubleshooting-flows.json e devolve a chave em $2 (nameref).
# Aceita número ou texto livre; ENTER devolve vazio (o teste fica INCONCLUSIVO).
ons_prompt_symptom() {
 local flows="$1" key answer
 local -n _ons_symptom="$2"
 local -a keys=()
 printf '\nSintoma relatado pelo cliente:\n'
 while IFS= read -r key; do keys+=("$key"); printf '%2d. %s\n' "${#keys[@]}" "${key//_/ }"; done < <(jq -r 'keys[]' "$flows")
 read -r -p 'Sintoma (número ou texto; ENTER = pular): ' answer || return 1
 if [[ "$answer" =~ ^[0-9]+$ ]] && ((10#$answer >= 1 && 10#$answer <= ${#keys[@]})); then
   _ons_symptom="${keys[$((10#$answer - 1))]}"
 else
   _ons_symptom="$answer"
 fi
}

ons_show_session_details() {
 printf '\nAtendimento: cliente=%s | chamado=%s | técnico=%s\n' "${1:--}" "${2:--}" "${3:--}"
}

# Mostra a saída de ons_history_list (TSV) vinda do stdin.
ons_show_history() {
 local output="$1" created ticket client ok attention failures folder count=0
 while IFS=$'\t' read -r created ticket client ok attention failures folder; do
   count=$((count + 1))
   ((count == 1)) && printf '\nÚltimos laudos em %s:\n' "$output"
   printf '%2d. %s | chamado: %s | cliente: %s | OK %s · Atenção %s · Falhas %s\n    %s\n' \
     "$count" "$created" "${ticket:--}" "${client:--}" "$ok" "$attention" "$failures" "$folder"
 done
 ((count)) || printf 'Nenhum laudo encontrado em %s.\n' "$output"
}

ons_progress() { printf '[%s] %s...\n' "$1" "$2"; }
ons_report_saved() {
 local folder="$1"
 printf '\n'
 cat -- "$folder/resumo-chamado.txt"
 printf '\nRelatórios gerados em:\n%s\n' "$folder"
}

# View interativa: mantém perguntas fora dos serviços de impressão.
# Saída em $1 (array associativo): queue, count, brand, model, raw e cut. Retorna 1 se cancelado.
ons_prompt_print_batch() {
 local -n _ons_print="$1"
 local queue count response raw cut brand model
 command -v lpstat >/dev/null 2>&1 && { printf '\nFilas CUPS disponíveis:\n'; lpstat -a 2>/dev/null || true; }
 read -r -p 'Nome exato da fila CUPS (vazio = cancelar): ' queue || return 1
 ons_is_valid_queue_name "$queue" || { printf 'Fila inválida ou cancelada.\n'; return 1; }
 printf 'Quantidade: [1] uma | [3] três | [5] cinco | [N] personalizada (até 100)\n'
 read -r -p 'Quantidade: ' count || return 1
 ons_is_valid_print_count "$count" || { printf 'Quantidade inválida.\n'; return 1; }
 read -r -p 'Marca da impressora (ENTER = Não identificado): ' brand || return 1
 read -r -p 'Modelo da impressora (ENTER = Não identificado): ' model || return 1
 brand="${brand:-$ONS_NOT_IDENTIFIED}"; model="${model:-$ONS_NOT_IDENTIFIED}"
 read -r -p 'Impressora comprovadamente compatível com comandos RAW ESC/POS? [s/N]: ' response || return 1
 raw=0; cut=0
 if [[ "$response" =~ ^[sS]$ ]]; then
   raw=1
   read -r -p 'A impressora possui guilhotina ESC/POS funcional? Testar corte APÓS cada impressão? [s/N]: ' response || return 1
   [[ "$response" =~ ^[sS]$ ]] && cut=1
 fi
 printf '\nATENÇÃO: Serão enviados %s comprovantes reais para %s; corte=%s.\n' "$count" "$queue" "$cut"
 read -r -p 'Autoriza gasto de papel e execução? Digite SIM: ' response || return 1
 [[ "$response" == SIM ]] || { printf 'Cancelado.\n'; return 1; }
 count="$((10#$count))"
 _ons_print=([queue]="$queue" [count]="$count" [brand]="$brand" [model]="$model" [raw]="$raw" [cut]="$cut")
}
