#!/usr/bin/env bash
# Comparação antes/depois entre dois laudos completos (relatorio.json, schemaVersion 2.0).
# Gravidade: FALHA 3, ATENCAO 2, INCONCLUSIVO 1, OK e NAO_SUPORTADO 0.
# Mudança por teste: melhorou, piorou, igual, alterado (mesma gravidade), novo ou ausente.

# Retorna 0 se o arquivo é um laudo OnSiteSuite 2.0 legível.
ons_compare_check_reference() {
  jq -e '.product=="OnSiteSuite" and .schemaVersion=="2.0" and (.tests|type)=="array"' "$1" >/dev/null 2>&1
}

# comparacao.json em stdout. $1 = laudo de referência, $2 = laudo atual.
ons_compare_reports() {
  local reference="$1" current="$2"
  jq -n --slurpfile ref "$reference" --slurpfile cur "$current" --arg file "$reference" --arg now "$(ons_utc_now)" '
    def rank: {"FALHA":3,"ATENCAO":2,"INCONCLUSIVO":1,"OK":0,"NAO_SUPORTADO":0}[.] // 0;
    def change($before; $after):
      if $before == null then "novo" elif $after == null then "ausente"
      elif $before == $after then "igual"
      elif ($after|rank) < ($before|rank) then "melhorou"
      elif ($after|rank) > ($before|rank) then "piorou" else "alterado" end;
    $ref[0] as $b | $cur[0] as $c
    | ($b.tests | map({key:.id, value:.}) | from_entries) as $before
    | ($c.tests | map({key:.id, value:.}) | from_entries) as $after
    | ([$c.tests[].id] + [$b.tests[].id | select($after[.] == null)] | reduce .[] as $id ([]; if index([$id]) then . else . + [$id] end)) as $ids
    | [$ids[] as $id
        | {id:$id, title:($after[$id].title // $before[$id].title),
           before:($before[$id].status // null), after:($after[$id].status // null)}
        | .change = change(.before; .after)] as $tests
    | {schemaVersion:"1.0", product:"OnSiteSuite", comparisonType:"report", createdAt:$now,
       reference:{file:$file, createdAt:$b.createdAt, host:($b.host // ""), chamado:($b.atendimento.chamado // "")},
       current:{createdAt:$c.createdAt, host:($c.host // ""), chamado:($c.atendimento.chamado // "")},
       sameHost:(($b.host // "") == ($c.host // "")),
       summary:(reduce ("melhorou","piorou","igual","alterado","novo","ausente") as $k
                 ({}; .[$k] = ([$tests[] | select(.change == $k)] | length))),
       tests:$tests}'
}
