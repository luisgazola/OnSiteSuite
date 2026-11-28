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
# Saída em $4 (array associativo): [action]=tests|usb|print e [tests]=ids separados por vírgula.
# Retorna 10 quando o técnico sai (q) ou a entrada termina.
ons_select_tests() {
 local current="$1" version="$2" catalog="$3" id title answer mark i
 local -n _ons_choice="$4"
 # shellcheck disable=SC2154 # chaves de array associativo via nameref (ShellCheck lê como índice)
 _ons_choice=([action]='' [tests]='')
 local -a ids initial
 local -A chosen=() titles=()
 # Uma leitura do catálogo por menu (antes: um processo jq por item a cada redesenho).
 while IFS=$'\t' read -r id title; do ids+=("$id"); titles["$id"]="$title"; done \
   < <(jq -r '.tests[] | "\(.id)\t\(.title)"' "$catalog")
 IFS=',' read -r -a initial <<<"$current"
 for id in "${initial[@]}"; do chosen["$id"]=1; done
 while :; do
   printf '\n--- MENU DE TESTES | OnSiteSuite v%s ---\n' "$version"
   for i in "${!ids[@]}"; do
      id="${ids[$i]}"; [[ "${chosen[$id]:-}" == 1 ]] && mark='x' || mark=' '
      printf '%2d. [%s] %s\n' "$((i+1))" "$mark" "${titles[$id]}"
   done
   printf 'a=Todos passivos | r=Executar | u=Monitor USB (nova janela) | p=Imprimir recibos | q=Sair\n'
   read -r -p 'Escolha: ' answer || return 10
   case "$answer" in
     u|U) _ons_choice[action]=usb; return 0 ;;
     p|P) _ons_choice[action]=print; return 0 ;;
     r|R) _ons_choice[action]=tests
           for id in "${ids[@]}"; do
             if [[ "${chosen[$id]:-}" == 1 ]]; then _ons_choice[tests]+="${_ons_choice[tests]:+,}$id"; fi
           done
           return 0 ;;
     q|Q) return 10 ;;
     a|A) while IFS= read -r id; do chosen["$id"]=1; done < <(jq -r '.tests[] | select(.kind == "read-only") | .id' "$catalog") ;;
     *) if [[ "$answer" =~ ^[0-9]+$ ]] && ((10#$answer >= 1 && 10#$answer <= ${#ids[@]})); then
          id="${ids[$((10#$answer-1))]}"
          if [[ "${chosen[$id]:-}" == 1 ]]; then unset 'chosen[$id]'; else chosen["$id"]=1; fi
        else printf 'Opção inválida.\n'; fi ;;
   esac
 done
}
ons_progress() { printf '[%s] %s...\n' "$1" "$2"; }
ons_report_saved() {
 local json="$1" folder="$2"
 jq -r '"\nResumo: \(.summary.total) testes; OK=\(.summary.ok); atenção=\(.summary.atencao); falhas=\(.summary.falha); inconclusivos=\(.summary.inconclusivo); não suportados=\(.summary.naoSuportado)"' "$json"
 printf 'Relatórios gerados em:\n%s\n' "$folder"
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
