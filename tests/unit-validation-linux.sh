#!/usr/bin/env bash
# Testes unitários das regras de validação (Domain/Validation.sh), puras e sem I/O.
set -Euo pipefail
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/tests/lib/assert.sh"
source "$ROOT/src/linux/Domain/Validation.sh"

# Fila CUPS: somente [A-Za-z0-9._-], sem espaços, barras ou metacaracteres.
assert_true  'fila simples'            ons_is_valid_queue_name 'FILA_TESTE'
assert_true  'fila com ponto e hífen'  ons_is_valid_queue_name 'epson.tm-t20'
assert_false 'fila vazia'              ons_is_valid_queue_name ''
assert_false 'fila com espaço'         ons_is_valid_queue_name 'fila teste'
assert_false 'fila com injeção'        ons_is_valid_queue_name 'fila;rm'
assert_false 'fila com barra'          ons_is_valid_queue_name '../fila'
assert_false 'fila com quebra'         ons_is_valid_queue_name $'fila\nx'

# Quantidade de impressões: inteiro 1..100, zeros à esquerda aceitos em base 10.
assert_true  'quantidade 1'            ons_is_valid_print_count 1
assert_true  'quantidade 100'          ons_is_valid_print_count 100
assert_true  'quantidade 007'          ons_is_valid_print_count 007
assert_false 'quantidade 0'            ons_is_valid_print_count 0
assert_false 'quantidade 101'          ons_is_valid_print_count 101
assert_false 'quantidade negativa'     ons_is_valid_print_count -1
assert_false 'quantidade texto'        ons_is_valid_print_count abc
assert_false 'quantidade vazia'       ons_is_valid_print_count ''

# Amostras USB: inteiro 0..100000.
assert_true  'amostras 0'              ons_is_valid_usb_samples 0
assert_true  'amostras 100000'         ons_is_valid_usb_samples 100000
assert_false 'amostras 100001'         ons_is_valid_usb_samples 100001
assert_false 'amostras decimais'       ons_is_valid_usb_samples 1.5
assert_false 'amostras enorme'         ons_is_valid_usb_samples 99999999999999999999

# Intervalo USB: decimal 0.2..60 sem depender de awk.
assert_true  'intervalo 0.2'           ons_is_valid_usb_interval 0.2
assert_true  'intervalo 1'             ons_is_valid_usb_interval 1
assert_true  'intervalo 60'            ons_is_valid_usb_interval 60
assert_true  'intervalo 59.999'        ons_is_valid_usb_interval 59.999
assert_false 'intervalo 0.19'          ons_is_valid_usb_interval 0.19
assert_false 'intervalo 60.01'         ons_is_valid_usb_interval 60.01
assert_false 'intervalo 0'             ons_is_valid_usb_interval 0
assert_false 'intervalo vírgula'       ons_is_valid_usb_interval 0,5
assert_false 'intervalo ponto final'   ons_is_valid_usb_interval 1.
assert_false 'intervalo texto'         ons_is_valid_usb_interval abc

# Corte e terminal: listas fechadas.
assert_true  'corte full'              ons_is_valid_cut_mode full
assert_true  'corte partial'           ons_is_valid_cut_mode partial
assert_false 'corte inválido'          ons_is_valid_cut_mode half
assert_true  'terminal auto'           ons_is_valid_terminal auto
assert_true  'terminal kgx'            ons_is_valid_terminal kgx
assert_false 'terminal desconhecido'   ons_is_valid_terminal fake
assert_false 'terminal vazio'          ons_is_valid_terminal ''

# Lista de testes: ids [a-z_]+ separados por vírgula, sem vazios.
assert_true  'lista simples'           ons_is_valid_test_list 'system'
assert_true  'lista composta'          ons_is_valid_test_list 'system,cpu,usb_monitor'
assert_false 'lista vazia'             ons_is_valid_test_list ''
assert_false 'vírgula final'           ons_is_valid_test_list 'system,'
assert_false 'vírgula inicial'         ons_is_valid_test_list ',system'
assert_false 'vírgula dupla'           ons_is_valid_test_list 'system,,cpu'
assert_false 'id maiúsculo'            ons_is_valid_test_list 'System'
assert_false 'id com espaço'           ons_is_valid_test_list 'system, cpu'

# Normalização de sintoma: minúsculas, sem acento, separadores -> "_", aliases conhecidos.
assert_equals 'sintoma canônico'       'sem_internet'   "$(ons_normalize_symptom 'sem_internet')"
assert_equals 'sintoma com espaços'    'notebook_lento' "$(ons_normalize_symptom '  Notebook   Lento ')"
assert_equals 'sintoma com hífen'      'sem_internet'   "$(ons_normalize_symptom 'Sem-Internet')"
assert_equals 'alias lentidão'         'notebook_lento' "$(ons_normalize_symptom 'Lentidão')"
assert_equals 'alias wifi'             'sem_internet'   "$(ons_normalize_symptom 'WiFi')"
assert_equals 'alias rede'             'sem_internet'   "$(ons_normalize_symptom 'rede')"
assert_equals 'bateria'                'bateria'        "$(ons_normalize_symptom 'Bateria')"
assert_equals 'remove metacaracteres'  'x_y'            "$(ons_normalize_symptom 'x$;y')"
assert_equals 'alias impressora'       'sem_impressao'     "$(ons_normalize_symptom 'Impressora')"
assert_equals 'alias não imprime'      'sem_impressao'     "$(ons_normalize_symptom 'Não imprime')"
assert_equals 'alias sem som'          'sem_audio'         "$(ons_normalize_symptom 'Sem som')"
assert_equals 'alias áudio'            'sem_audio'         "$(ons_normalize_symptom 'Áudio')"
assert_equals 'alias tela'             'tela_com_problema' "$(ons_normalize_symptom 'Tela')"
assert_equals 'alias vídeo'            'tela_com_problema' "$(ons_normalize_symptom 'Vídeo')"
assert_equals 'alias sem espaço'       'disco_cheio'       "$(ons_normalize_symptom 'Sem espaço')"
assert_equals 'alias disco cheio'      'disco_cheio'       "$(ons_normalize_symptom 'Disco Cheio')"

# Respostas de checklist: s, n ou na.
assert_true  'resposta s'              ons_is_valid_checklist_answer s
assert_true  'resposta na'             ons_is_valid_checklist_answer na
assert_false 'resposta sim'            ons_is_valid_checklist_answer sim

# Perfis de atendimento: id minúsculo, começa por letra, até 32 caracteres.
assert_true  'perfil simples'          ons_is_valid_profile_id rapido
assert_true  'perfil com sublinhado'   ons_is_valid_profile_id pdv_termica
assert_false 'perfil vazio'            ons_is_valid_profile_id ''
assert_false 'perfil maiúsculo'        ons_is_valid_profile_id Notebook
assert_false 'perfil com espaço'       ons_is_valid_profile_id 'meu perfil'
assert_false 'perfil começa por dígito' ons_is_valid_profile_id 1rapido
assert_false 'perfil longo'            ons_is_valid_profile_id "$(printf 'a%.0s' {1..33})"

# Dados do atendimento: texto livre de até 200 caracteres, sem caracteres de controle.
assert_true  'texto vazio'             ons_is_valid_session_text ''
assert_true  'texto com acento'        ons_is_valid_session_text 'Padaria São João & Cia'
assert_true  'texto com 200'           ons_is_valid_session_text "$(printf 'x%.0s' {1..200})"
assert_false 'texto com 201'           ons_is_valid_session_text "$(printf 'x%.0s' {1..201})"
assert_false 'texto com quebra'        ons_is_valid_session_text $'linha\noutra'
assert_false 'texto com escape ANSI'   ons_is_valid_session_text $'\e[31mvermelho'

assert_finish 'validações de domínio'
