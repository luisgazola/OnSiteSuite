# Política de segurança — OnSiteSuite

## Versões suportadas

| Versão | Suporte |
| :--- | :--- |
| 2.2.x (e o `main`) | Correções de segurança |
| < 2.2 | Sem suporte: atualize para a versão mais recente |

## Como relatar uma vulnerabilidade

- **Não abra issue pública** com detalhes de uma vulnerabilidade, nem anexe laudos, logs de host, dados de clientes ou números de série.
- O relato privado de vulnerabilidades do GitHub (*Private vulnerability reporting*) **não está habilitado** neste repositório. Até que esteja, abra uma issue pedindo um canal privado, **sem descrever a falha**, ou use um canal privado já estabelecido com o mantenedor ([MAINTAINERS.md](MAINTAINERS.md)).
- Inclua plataforma, versão (`VERSION`), passos para reproduzir e impacto esperado.

Não há prazo de resposta garantido: o projeto é mantido por uma pessoa.

## Escopo

Dentro do escopo: injeção de comandos ou de HTML pelos campos e parâmetros da CLI, exposição indevida de dados nos laudos, permissões dos arquivos gerados, contorno das confirmações de impressão e de guilhotina, e execução de rede sem `--online` / `-Online`.

Fora do escopo: resultados de diagnóstico incorretos sem impacto de segurança (abra uma issue comum) e vulnerabilidades das ferramentas do sistema operacional usadas pelos adaptadores.

## Controles existentes

- Execução offline por padrão; ping e DNS externos só com `--online` / `-Online`.
- Sem telemetria, serviço residente, conta em nuvem, `sudo` automático ou elevação silenciosa.
- No Linux, pasta da sessão com permissão `0700` e laudos com `0600` (`umask 077`). No Windows, valem as ACLs herdadas.
- Campos livres escapados no HTML (`@html` no jq, codificação no PowerShell) e removidos de caracteres de controle antes do envio RAW ESC/POS.
- Entradas validadas por regex em `Domain/Validation.sh` e `Domain/Validation.ps1` (nome de fila, quantidade, intervalo, lista de testes).
- Impressão física exige `--yes-print` / `-YesPrint`; a guilhotina exige modo RAW ESC/POS mais `--cut-after-each --yes-cut` / `-CutAfterEach -YesCut`.
- Os testes automatizados não imprimem, não cortam papel e não acessam a rede.

Regras detalhadas de consentimento, rede, impressão e privacidade em [docs/SECURITY.md](docs/SECURITY.md).
