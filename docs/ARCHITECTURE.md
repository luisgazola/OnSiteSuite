# Arquitetura — OnSiteSuite v2.4.0

## Objetivo

Aplicativo de diagnóstico local Linux/Windows com arquitetura modular de CLI, inspirado em **MVC + Service Layer**. Não utiliza servidor HTTP, persistência central ou estrutura de framework web.

```text
onsite.sh / OnSiteSuite.ps1       Entradas públicas
             |
       App / Bootstrap            Composição de dependências
             |
     Controllers / Session        Controle do fluxo
        /         \
      Views       Services        Apresentação e casos de uso
                  /    \
               Domain   Adapters Contrato de resultado / sondagens do SO
                        |
                     Linux / Windows

config/tests.json                Catálogo de IDs por plataforma
config/profiles.json             Perfis de atendimento (conjuntos de IDs do catálogo)
config/report.schema.json        Contrato JSON de saída (schemaVersion 2.0)
config/troubleshooting-flows.json  Regras orientativas de troubleshooting
```

## Dependências e responsabilidades

- **Controllers:** parâmetros, sessão e escolha de testes. Não consultam hardware diretamente. No Linux, opções declaradas em `ONS_CLI_FLAGS`/`ONS_CLI_VALUES` e etapas separadas (`ons_parse_args`, `ons_validate_*`, `ons_execute_session`) — ver [ADR 0001](adr/0001-validacao-de-dominio-e-controller-modular.md).
- **Views:** terminal, menu, painel do equipamento e feedback; não geram relatórios. No Linux, o menu e o assistente de impressão devolvem a escolha num array associativo do Controller (nameref), sem variáveis globais.
- **Services:** validação do catálogo, diagnósticos e relatórios; recebem resultados dos Adapters.
- **Domain:** validação, estados e modelo de resultados (`OK`, `ATENCAO`, `FALHA`, `INCONCLUSIVO`, `NAO_SUPORTADO`). No Linux: `Constants.sh` (nomes, testes padrão, `ons_utc_now`), `Validation.sh` (regras `ons_is_valid_*` por regex, sem I/O) e `Result.sh` (contrato do resultado). No Windows: `Validation.ps1` (regras `Test-Ons*` e `ConvertTo-OnsSymptomKey`) e `DiagnosticResult.ps1` — ver [ADR 0002](adr/0002-paridade-de-validacao-no-windows.md).
- **Adapters:** isolamento de CIM/PowerShell no Windows e `/proc`, `/sys` e ferramentas de sistema no Linux.
- **App:** composição. No Windows usa scriptblocks para injeção; no Linux usa composição funcional por `source`.

## Evolução 2.0.3

O legado `src/{Controllers,Core,Helpers,Models,RulesEngine,Services,Validators,Views}` foi retirado da árvore atual. A coleta anteriormente implementada pelos quatro módulos PowerShell utilizados na v2.0.2 está agora no `WindowsDiagnosticAdapter.ps1`, importado explicitamente por `App/Bootstrap.ps1`. O Controller não chama mais `Initialize-OnsLegacy` e não há estado global `FssState`.

As ferramentas opcionais de suporte não são carregadas automaticamente. O coletor C++20 experimental foi retirado por não fazer parte dos diagnósticos executados; pode ser recuperado de commits históricos se houver necessidade concreta.

## Segurança e compatibilidade

- IDs de testes e argumentos públicos Linux/Windows preservados em relação à v2.0.2.
- `schemaVersion=2.0` permanece, com JSON, TXT e HTML.
- Coletas locais e passivas por padrão; rede externa exige autorização, impressão física exige consentimento.
- Sem criação de OS obrigatória, sem elevação automática de privilégios, sem reparos por padrão.
- A remoção de shims internos (`Start.ps1`, `src/linux/probes.sh`, `src/linux/equipment.sh` e `src/windows/Equipment.ps1`) pode afetar integrações não oficiais que importavam arquivos internos. Veja [`CLEANUP_2.0.3.md`](CLEANUP_2.0.3.md).
- O código PowerShell não foi executado num Windows de usuário. Os testes Pester (`tests/windows/*.Tests.ps1`) rodam na CI em `windows-2022` e com `pwsh` no Linux.

## Testes

```bash
bash tests/run-linux.sh     # unitários, integração com dublês e lint (quando o ShellCheck está instalado)
bash tests/lint-linux.sh    # ShellCheck
```

```powershell
pwsh -NoProfile -File ./tests/run-windows.ps1
```

| Arquivo | Cobertura |
| :--- | :--- |
| `tests/unit-validation-linux.sh`, `tests/windows/Validation.Tests.ps1` | Regras de `Domain/Validation.*` |
| `tests/controller-linux.sh` | Parsing e combinação de opções do `SessionController.sh` |
| `tests/view-linux.sh` | Menu e assistente de impressão devolvendo a escolha por nameref |
| `tests/regression-linux.sh` | Bugs corrigidos na refatoração |
| `tests/report-linux.sh`, `tests/windows/Report.Tests.ps1` | Templates compartilhados e laudo completo |
| `tests/windows/Controller.Tests.ps1` | Opções, validação e roteamento do Controller Windows |
| `tests/catalog-parity-linux.sh` | Todo ID do catálogo implementado nas duas plataformas |
| `tests/release-linux.sh` | Extração das notas do CHANGELOG |
| `tests/*-linux.sh` restantes, `tests/windows/*.Tests.ps1` restantes | Serviços, adaptadores e CLI com dublês (sysfs, `lp`, `kgx`, CIM, spooler) |

A CI (`.github/workflows/ci.yml`) executa as duas suítes em pull requests e pushes no `main`.

## Novos casos de uso — v2.1.0

- `UsbMonitorService`: inicia uma sessão por amostragem, compara enumerações e escreve `usb-eventos.jsonl`; a View do terminal permite `\q` para encerramento. Uma segunda janela é aberta via emulador gráfico no Linux ou `Start-Process` no Windows.
- `PrintService`: valida quantidade e consentimento, gera comprovantes numerados, orquestra o lote e registra sucesso **do envio ao spooler**. Não alega impressão física concluída.
- `UsbMonitorAdapter`: lê `sysfs` (Linux) ou PnP via CIM (Windows). Nenhum acesso elétrico ou envio de dados pela USB.
- `PrintAdapter`: enfileira tarefas normais via CUPS/Out-Printer, ou RAW ESC/POS somente com confirmação de compatibilidade e guilhotina. Windows RAW usa WinSpool via C# P/Invoke, compilado localmente pelo `Add-Type`.
- `config/report.schema.json` permanece em `schemaVersion=2.0`. As novas operações são testes com IDs `usb_monitor`/`print_batch` nos resultados da sessão; evidências completas são arquivos adicionais junto do laudo.

### Garantias e limitações

- Saída por `\q` termina a sessão e fecha a **janela secundária**; Linux exige ENTER, Windows reconhece diretamente. Falhas abruptas de energia ou encerramento forçado podem impedir geração dos laudos finais.
- A sondagem de dispositivos é periódica e pode perder eventos breves, sem medir estabilidade de sinal.
- A impressão RAW não é convertida por driver: depende de fila e firmware ESC/POS compatíveis. Com `--cut-after-each`, o comando `GS V` é inserido **após cada comprovante**.
- Máximo de 100 comprovantes; impressão/corte jamais iniciados durante os testes automatizados (adapters mockados).
- Hardware real Windows e impressoras físicas permanecem pendentes de homologação.

### Adaptadores de terminal (v2.1.0, atualização de compatibilidade)

- No Linux, a seleção de emulador ocorre em `Adapters/TerminalAdapter.sh`, com detecção preferencial de `kgx` (GNOME Console) e suporte aos terminais anteriores. A opção `--usb-terminal` permite escolher explicitamente a interface.
- No Windows, `WindowsTerminalAdapter.ps1` prepara uma chamada segura via `-EncodedCommand` (UTF-16LE), permitindo iniciar a sessão USB em **PowerShell 7** ou **CMD**. `OnSiteSuite.cmd` é apenas um ponto de entrada para CMD; o motor continua sendo PowerShell 7.
- O coletor de eventos e gerador de laudos continuam na Service Layer, independente do terminal escolhido.

## USB Diagnostic Lab v2.2.0

`UsbMonitorService` gerencia a sessão e escreve o fluxo de eventos. `UsbAnalysisService` recebe esse fluxo, uma fotografia inicial/final e os parâmetros de amostragem e gera `usb-resumo.json`. Com uma referência externa, também gera `usb-comparacao.json`. O adaptador Windows recebe PnP IDs e o Linux recebe o caminho de dispositivos do sysfs; as camadas de domínio **não inferem eletricidade nem defeitos físicos**.

Os relatórios canônicos permanecem em `schemaVersion=2.0`. Os anexos analíticos possuem `schemaVersion=1.0` e não alteram a estrutura dos laudos antigos.

## Laudo e Controller Windows — v2.3.0

- `src/templates/report/` guarda o HTML e o TXT do laudo, compartilhados: o `ReportService` de cada plataforma monta o
  contrato JSON, renderiza os templates numa única passada (`{{campo}}` com escape no HTML) e grava os arquivos.
- O Controller Windows recebe um objeto de opções (`New-OnsWindowsSessionOptions`) e as dependências, incluindo as Views;
  `OnSiteSuite.ps1` só repassa os parâmetros informados. Decisão em [ADR 0003](adr/0003-templates-de-laudo-e-controller-windows.md).
- Release: a tag `vX.Y.Z` dispara `.github/workflows/release.yml`, que reaproveita a CI e publica o pacote de campo (`scripts/package.sh`: só lançadores, `src/`, `config/`, `VERSION`, `LICENSE`, `NOTICE.md` e `LEIA-ME.txt`) com `SHA256SUMS`.

## Uso diário — v2.4.0

Decisão em [ADR 0004](adr/0004-uso-diario-perfis-preferencias-e-comparacao.md). Serviços novos, com o mesmo nome nas duas plataformas:

| Serviço | Responsabilidade |
| :--- | :--- |
| `ProfileService` | Lê `config/profiles.json` e resolve os testes de um perfil |
| `ConfigService` | Preferências locais do técnico (`technician`, `output`) fora do repositório; `ONS_CONFIG_HOME` sobrepõe o local |
| `HistoryService` | Lista os `relatorio.json` da pasta de saída, do mais recente para o mais antigo |
| `ComparisonService` | Compara dois laudos teste a teste e gera `comparacao.json` (`schemaVersion` 1.0) |

- O `ReportService` grava também `resumo-chamado.txt`, a partir do template `resumo-chamado.txt`, e o bloco de
  comparação (`comparacao.*` e `comparacao-linha.*`) quando há laudo de referência.
- Views novas: escolha de perfil, dados do atendimento, sintoma e histórico. O Controller continua sem desenhar telas;
  no Windows, mensagens passam pela dependência `Notify` e a abertura do HTML pela dependência `OpenFile`.
- Windows: `Domain/JsonValue.ps1` lê propriedades opcionais sob `Set-StrictMode` e normaliza datas que o
  `ConvertFrom-Json` do PowerShell 7.4 converte para `[datetime]`.
