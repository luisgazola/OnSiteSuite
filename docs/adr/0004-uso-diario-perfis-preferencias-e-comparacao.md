# ADR 0004 — Uso diário: perfis, preferências locais, resumo do chamado e comparação de laudos

**Status:** aceita · **Data:** 16/12/2026

## Contexto

- No dia a dia, o técnico marcava os testes um a um no menu; dados do atendimento (cliente, chamado, técnico)
  só existiam na CLI, e o nome do técnico era digitado em toda sessão.
- O fluxo por sintoma não funcionava pelo menu: o sintoma só chegava por `--symptom`.
- A tela final mostrava apenas a contagem por estado; para saber o que fazer era preciso abrir o HTML.
- A comparação entre sessões existia só para o monitor USB; não havia como provar o efeito de um reparo
  comparando o laudo de antes com o de depois.

## Decisão

- **Perfis** em `config/profiles.json`, com o mesmo formato de lista de testes do `--tests`. São dados, não código:
  um perfil novo não exige mudança em Linux nem em Windows. Os testes do perfil são validados contra o catálogo.
- **Preferências locais** fora do repositório (XDG no Linux, `%APPDATA%` no Windows, ou `ONS_CONFIG_HOME`), com só
  duas chaves de texto: `technician` e `output`. Valores inválidos ou arquivo corrompido são ignorados. A CLI
  prevalece sobre o arquivo. Nada de segredos.
- **Resumo do chamado** como mais um template compartilhado (`resumo-chamado.txt`), renderizado pelo mesmo motor do
  laudo. A tela final mostra esse mesmo texto, para que o que o técnico vê seja o que vai para o chamado.
- **Comparação de laudos** num serviço próprio (`ComparisonService`), com gravidade `FALHA 3 > ATENCAO 2 >
  INCONCLUSIVO 1 > OK = NAO_SUPORTADO 0`. A mudança de um teste é `melhorou`, `piorou`, `igual`, `alterado` (estados
  diferentes com a mesma gravidade), `novo` ou `ausente`. O detalhe fica em `comparacao.json` (schema próprio,
  `schemaVersion` 1.0); o `relatorio.json` ganha só um resumo opcional em `comparacao`.
- O contrato do laudo continua `schemaVersion` 2.0: `perfil` e `comparacao` são opcionais e leitores antigos os ignoram.
- No Windows o parâmetro do perfil chama-se `-TestProfile`, porque `$Profile` é variável automática do PowerShell.

## Consequências

- O menu ganhou teclas (`f`, `d`, `h`); as Views continuam sem coletar hardware e o Controller continua sem desenhar
  telas (mensagens no Windows passam pela dependência `Notify`).
- Os testes isolam as preferências com `ONS_CONFIG_HOME` para não ler nem gravar a configuração de quem os executa.
- `NAO_SUPORTADO` conta como gravidade 0: sair de `INCONCLUSIVO` para `NAO_SUPORTADO` aparece como `melhorou`. É uma
  simplificação consciente; o estado anterior e o atual ficam visíveis em cada linha da comparação.
- A comparação não exige o mesmo equipamento: `sameHost` informa se o host coincide, e a interpretação fica com o técnico.
