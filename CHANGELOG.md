# Changelog

## 2.4.0 — Uso diário: perfis, atendimento no menu, resumo do chamado e antes/depois (16/12/2026)

### Adicionado

- **Perfis de atendimento** em `config/profiles.json`: `rapido`, `notebook`, `pdv`, `rede` e `entrega`. No menu, tecla `f`; na CLI, `--profile ID` / `-TestProfile ID` e `--list-profiles` / `-ListProfiles`. O perfil usado fica registrado no laudo (`perfil`).
- **Dados do atendimento pelo menu** (tecla `d`): cliente, chamado, técnico e serial, com ENTER para manter e `-` para apagar.
- **Técnico padrão salvo neste computador** (opcional, perguntado no menu): `~/.config/onsitesuite/config.json` no Linux e `%APPDATA%\OnSiteSuite\config.json` no Windows (ou `ONS_CONFIG_HOME`). Também aceita a chave `output` (pasta padrão dos laudos). A CLI sempre prevalece.
- **Sintoma pelo menu:** ao executar o fluxo de troubleshooting sem `--symptom`, o menu lista os 7 sintomas para escolher por número ou texto.
- **Resumo do chamado** (`resumo-chamado.txt`), mostrado também na tela ao final: identificação, contagem por estado e pendências (`FALHA`, `ATENCAO`, `INCONCLUSIVO`, nessa ordem) com a orientação de cada uma, pronto para colar no chamado.
- **Comparação antes/depois:** `--compare-with relatorio.json` / `-CompareWith` gera `comparacao.json` ([`config/report-comparison.schema.json`](config/report-comparison.schema.json)) e um bloco no laudo HTML/TXT e no resumo, com cada teste classificado como `melhorou`, `piorou`, `igual`, `alterado`, `novo` ou `ausente`.
- **Histórico:** `--history` / `-History` (e tecla `h` no menu) lista os 10 laudos mais recentes; `--open-last` / `-OpenLast` abre o HTML mais recente (ou mostra o caminho sem ambiente gráfico).
- **Pacote de campo** (`scripts/package.sh`): a release passa a publicar `OnSiteSuite-X.Y.Z.zip`/`.tar.gz` só com o necessário para executar (lançadores, `src/`, `config/`, `VERSION`, `LICENSE`, `NOTICE.md`) e um `LEIA-ME.txt` com os comandos do dia a dia. Testes, documentação de desenvolvimento e arquivos de agentes ficam no repositório e nos arquivos *Source code* da release. Coberto por `tests/package-linux.sh`, que extrai o pacote e executa a partir dele.
- Testes: `tests/daily-use-linux.sh` e `tests/windows/DailyUse.Tests.ps1`, além de novos casos em `Controller.Tests.ps1` e na validação de domínio.

### Corrigido

- Selecionar "Fluxo guiado por sintoma" pelo menu sempre resultava em `INCONCLUSIVO`, porque o sintoma só podia ser informado por `--symptom`.
- Linux: dois laudos gravados no mesmo segundo pelo mesmo processo usavam a mesma pasta; agora a pasta recebe sufixo `-2`, `-3`...
- Menu sem nenhum teste marcado: o Linux falhava com "Lista de testes inválida" e o Windows lançava erro; agora o menu avisa e continua aberto.

### Alterado

- Tela final: em vez de só contar estados, mostra o resumo do chamado com as pendências.
- Windows: o menu devolve os testes na ordem do catálogo (como no Linux) e parte da seleção atual.
- Validação de cliente, chamado, técnico e serial: até 200 caracteres e sem caracteres de controle, nas duas plataformas ([ADR 0004](docs/adr/0004-uso-diario-perfis-preferencias-e-comparacao.md)).
- `relatorio.json` ganha os campos opcionais `perfil` e `comparacao`; o `schemaVersion` continua 2.0.

### Mudanças de comportamento

- `--profile` não pode ser combinado com `--tests` nem com `--all`.
- Sem `--technician` / `--output`, valem as preferências locais quando existirem.

## 2.3.0 — Qualidade, paridade entre plataformas e release automatizada (28/11/2026)

### Adicionado

- Quatro fluxos de troubleshooting: `sem_impressao`, `sem_audio`, `tela_com_problema` e `disco_cheio`, com apelidos em português ("Não imprime", "Sem som", "Vídeo", "Sem espaço"). `--symptom` / `-Symptom` aceitam texto natural nas duas plataformas.
- Templates de laudo compartilhados em `src/templates/report/`: Linux e Windows geram o mesmo HTML e TXT. O HTML do Windows passa a trazer host, serial informado e contagem por estado.
- JSON Schemas dos anexos USB: `config/usb-summary.schema.json` e `config/usb-comparison.schema.json`.
- Release pela CI: uma tag `vX.Y.Z` publica a release com `.tar.gz`, `.zip` e `SHA256SUMS` (`.github/workflows/release.yml`); `scripts/release.sh` faz as conferências locais e cria a tag.
- Roteiro de homologação em hardware real: [`docs/HOMOLOGACAO.md`](docs/HOMOLOGACAO.md).

### Corrigido

- Evidências de `storage`, `network`, `print_batch` e `usb_monitor` gravavam a sequência literal `\n` em vez de quebra de linha nos laudos.
- O cabeçalho HTML e o resumo do terminal omitiam a contagem de `FALHA`.
- `--help` mostrava versão fixa no código; agora lê `VERSION`.
- Padrões `cond && A || B` (executavam `B` quando `A` falhava) substituídos por `if/else` nos adaptadores Linux.
- Windows: o monitor USB quebrava ao concluir, porque `$report` sobrescrevia o parâmetro `[scriptblock]$Report` (nomes de variável não diferenciam maiúsculas no PowerShell).
- Windows: o registro de eventos USB usava `$event`, variável automática do PowerShell; a coleta de armazenamento tinha `catch` vazio (agora `Write-Verbose`).
- Windows: o campo `host` do laudo vinha de `$env:COMPUTERNAME` e saía nulo fora do Windows; agora usa `[Environment]::MachineName`.
- Windows: o HTML convertia letras acentuadas em entidades numéricas (`Solu&#231;&#245;es`); agora só `& < > " '` são escapados, como no Linux.
- Teste de injeção HTML do Linux (`! grep` sob `set -e`) nunca falhava; agora falha de fato.

### Alterado

- Validação de entrada centralizada e testada: `src/linux/Domain/Validation.sh` e `src/windows/Domain/Validation.ps1` ([ADR 0001](docs/adr/0001-validacao-de-dominio-e-controller-modular.md), [ADR 0002](docs/adr/0002-paridade-de-validacao-no-windows.md)).
- Controllers modulares nas duas plataformas: opções com padrões num só lugar e etapas separadas de validação, roteamento e execução. No Windows, Views e worker USB chegam como dependências ([ADR 0003](docs/adr/0003-templates-de-laudo-e-controller-windows.md)).
- `ReportService` dividido em montagem do contrato, renderização de template e gravação, nas duas plataformas.
- View Linux devolve as escolhas por nameref, sem as globais `ONS_MENU_ACTION`, `ONS_SELECTED_TESTS` e `ONS_PRINT_*`.
- Constantes de domínio (`Domain/Constants.sh`, `Domain/Constants.ps1`); catálogo validado com uma única chamada `jq`.
- `scripts/publish-github.sh` removido (aceitava só a 2.2.0); substituído por `scripts/release.sh`.

### Mudanças de comportamento

- `--usb-interval` aceita no máximo 6 casas decimais.
- Lista de testes vazia ou malformada passa a mostrar mensagem de erro (antes saía com código 2 em silêncio).
- Valor ausente em opção (`--tests` sem valor) também exibe a ajuda; o código de saída continua 2.
- Windows: o nome da fila de impressão é validado logo na entrada.

### Testes e qualidade

- Linux: `tests/lib/assert.sh` e testes de unidade para validação, Controller, View, ReportService, paridade de catálogo e ferramentas de release; os testes leem a versão de `VERSION`.
- Windows: testes migrados para **Pester 6.2.0** (`tests/windows/*.Tests.ps1`, 109 testes), executáveis no Windows e com `pwsh` no Linux.
- Laudo e anexos USB validados contra JSON Schema 2020-12 (`tests/lib/json-schema.sh`: python3 jsonschema ou `Test-Json` do PowerShell).
- Análise estática: ShellCheck (severidade `info`) e PSScriptAnalyzer 1.25.0, com exclusões justificadas em `.shellcheckrc` e `PSScriptAnalyzerSettings.psd1`.
- CI no GitHub Actions (`.github/workflows/ci.yml`): Linux (ShellCheck + suíte) e Windows (PSScriptAnalyzer + Pester).

### Documentação

- README no padrão do workspace, com `README.en-US.md`; novos `NOTICE.md` (licenças lidas dos metadados instalados) e `MAINTAINERS.md`; `CONTRIBUTING.md`, `SECURITY.md` e `CODE_OF_CONDUCT.md` (Contributor Covenant 2.1) atualizados.
- Relato privado de vulnerabilidades habilitado no GitHub.

## 2.2.0 — USB Diagnostic Lab

- Implementado resumo por dispositivo de cada monitoramento USB, com conexões, desconexões, reconexões e estados inicial/final.
- Acrescentados `usb-resumo.json` e `usb-comparacao.json` opcionais, mantendo `usb-eventos.jsonl` e os relatórios JSON/TXT/HTML (schema principal 2.0).
- Novo parâmetro `--usb-baseline CAMINHO` (Linux) / `-UsbBaseline CAMINHO` (Windows).
- Serviços de análise separados dos adaptadores e controllers, preservando arquitetura MVC + Service Layer e a correção homologada do KGX.
- Testes Linux determinísticos, comparação de sessões, contrato e integração; testes PowerShell novos fornecidos para execução em Windows.
- Windows v2.1.0 relatado como funcional pelo responsável; novos recursos v2.2.0 ainda não homologados em Windows real.

## Correção do lançador USB v2.1.0 (sem mudança de versão)

- Corrigida mensagem de sucesso indevida: monitor USB confirma sua inicialização antes da confirmação ao usuário.
- Mensagens de erro do terminal gráfico deixam de ser descartadas, com caminho para arquivo de diagnóstico.
- O atalho `u` informa o problema e sugere `--foreground` quando a nova janela não abre.
- Adicionado teste de regressão para falha de inicialização do emulador.

## 2.1.0 — USB contínuo e impressão avançada

### Adicionado

- Monitoramento USB em segundo terminal gráfico (Linux e Windows), com interrupção por `\q`, comparação por amostragem, registro de conexões/desconexões e `usb-eventos.jsonl` junto ao laudo JSON/TXT/HTML.
- Execução limitada por amostras para testes supervisionados; intervalos configuráveis de 0,2–60 segundos.
- Sequência de impressão numerada de 1, 3, 5 ou 1–100 comprovantes, com dados de equipamento, fabricante, modelo, autoria e texto de teste.
- Modo RAW ESC/POS com comando de guilhotina após cada comprovante (`GS V 0` / `GS V 1`), com confirmação adicional de compatibilidade e consentimento.
- Integração CUPS Linux e WinSpool RAW Windows; assistentes pelo menu (`u`, `p`) e parâmetros diretos.
- Evidências `usb-eventos.jsonl` e `comprovante-impressao.txt`; testes de dispositivos e spooler simulados.

### Compatibilidade e limites

- IDs de diagnósticos anteriores, flags existentes e `schemaVersion: 2.0` preservados.
- Impressão real e corte físico não homologados; spooler aceito não significa impressão concluída.
- O Windows ainda requer testes PowerShell 7 e validação em equipamento físico.
- Não foi incluída dependência de Python no produto; C# é usado somente na integração RAW WinSpool do Windows.

## 2.0.3 — Consolidação e limpeza arquitetural

- Removidas importações em lote da base PowerShell e a dependência de `$global:FssState`.
- Migradas as quatro funcionalidades legadas ativas (hardware/desempenho, discos, bateria e drivers) para `src/windows/Adapters/WindowsDiagnosticAdapter.ps1`, sem ações destrutivas.
- Removidas as árvores PowerShell legadas e 19 documentos históricos da distribuição; histórico Git permanece íntegro.
- Centralizado o fluxo de troubleshooting em `config/troubleshooting-flows.json` para Linux e Windows, eliminando `Config/` e `KnowledgeBase/` duplicadas.
- Removidos os pontos de entrada de compatibilidade `Start.ps1`, `src/linux/probes.sh`, `src/linux/equipment.sh` e `src/windows/Equipment.ps1`. As CLIs públicas permanecem.
- Removido o componente C++ opcional, que não participava do fluxo principal e duplicava inventário; permanece recuperável no histórico Git.
- Adicionados teste de limpeza, teste de troubleshooting e testes Windows com CIM simulado (necessitam execução no PowerShell 7).
- Preservados comandos, IDs do catálogo e schemaVersion 2.0 nos relatórios JSON/TXT/HTML.
- Validados Linux e testes de regressão; Windows real continua pendente de homologação.


## 2.0.2 — Refatoração MVC + Service Layer

- Reorganizados os executores Linux e Windows em **App, Controllers, Domain, Services, Views e Adapters**.
- Reduzidos `src/linux/runner.sh` e `src/windows/Runner.ps1` a lançadores mínimos.
- Catálogo e validação de testes separados de leitura de hardware e de apresentação.
- Serviços de diagnóstico isolados de menus, coletores e persistência de relatórios.
- Relatórios JSON/TXT/HTML movidos para ReportService por plataforma, mantendo `schemaVersion: 2.0`.
- Introduzida injeção explícita de scriptblocks no PowerShell e composição central das funções Bash.
- Movidos menu, painel e checklist para as camadas de apresentação.
- Adicionados testes de Services com adapters simulados, contrato JSON e guardrails de segurança.
- Mantidos parâmetros públicos, IDs de testes e o histórico do núcleo PowerShell legado.
- **Homologação Windows real pendente.** Qt, testes físicos de USB e guilhotina continuam fora do escopo.


## 2.0.1 — Identificação do equipamento na abertura

- Painel inicial no terminal com autoria da Excelsior Soluções e crédito a Luís Gazola.
- Identificação local de SO, número de série, Service Tag, marca, modelo, tipo, CPU, RAM e discos.
- Classificação Desktop/Notebook/AIO via chassis do firmware; sem inventar informações ausentes.
- Novos comandos `--info` / `--show-info` no Linux e `-InfoOnly` / `-ShowInfo` no Windows.
- Inventário persistido nos três formatos de relatório e campo JSON `equipamento` (schema 2.0 compatível).
- Testes automatizados Linux ampliados; adaptador PowerShell requer homologação Windows.
- Publicação orientada para nova tag `v2.0.1`, preservando `v2.0.0` e histórico anterior.


## 2.0.0 — Consolidação OnSiteSuite

- Incorporado o código do FieldServiceSuite/FieldServiceToolkit 1.2.0 enviado pelo usuário.
- Renomeado produto e disponibilizados lançadores `OnSiteSuite.ps1` e `onsite.sh`.
- Criado catálogo de testes e esquema de relatórios unificados.
- Adicionados Linux CLI e adaptador Windows com testes selecionáveis, OS opcional e modo offline.
- Adicionados HTML com escape, JSON e TXT; medidas para reduzir execução não consentida.
- Incluído módulo auxiliar C++20, fluxos de troubleshooting legados e smoke tests Linux.
- Documentadas limitações de hardware e funcionalidades ainda não implementadas.

## Atualização de compatibilidade de terminais (sem mudança de versão)

- Linux GNOME: o monitor USB reconhece o **GNOME Console (`kgx`)** com `--usb-terminal kgx` e detecção automática preferencial.
- Windows: entrada `OnSiteSuite.cmd` para Prompt de Comando, com PowerShell 7 como motor obrigatório.
- Parâmetro `-UsbTerminal PowerShell|CMD|Auto` para escolher a janela do monitor, com transporte por `EncodedCommand` e sem interpolação de argumentos em comandos CMD.
- Preservados o número **2.1.0**, o contrato JSON `schemaVersion=2.0`, os relatórios e os comandos de impressão.
- `tests/terminal-linux.sh` acrescentado à suíte; `tests/terminal-windows.ps1` verifica geração de comandos sem hardware. Homologação gráfica física no Windows pendente.

## Hotfix KGX (2.1.0, sem mudança de versão)

- Corrigido `kgx --command "..."` para `kgx -- bash "${args[@]}"`, preservando o vetor de argumentos e evitando incompatibilidade de parsing do GNOME Console.
- Teste de regressão recusa expressamente o formato antigo (`--command`) e valida a confirmação por arquivo de inicialização, sem anunciar sucesso falso.
- Diagnóstico gráfico em equipamento Gentoo real depende de execução local; testes com emulador estrito aprovados.
