<p align="right">
  <strong>Português</strong> | <a href="GUIDE.en-US.md">English</a>
</p>

<h1 align="center">O N S I T E S U I T E</h1>

<p align="center">
  <strong>Diagnóstico, troubleshooting e evidências técnicas para Field Service e suporte de TI — local, offline e multiplataforma.</strong>
  <br/>
  <sub>Bash + jq no Linux, PowerShell 7 no Windows. Relatórios JSON, TXT e HTML sem servidor, conta ou internet.</sub>
</p>

<p align="center">
  <a href="../CHANGELOG.md"><img alt="Versão 2.4.0" src="https://img.shields.io/badge/vers%C3%A3o-2.4.0-2563eb?style=flat-square"></a>
  <a href="https://github.com/luisgazola/OnSiteSuite/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/luisgazola/OnSiteSuite/ci.yml?branch=main&style=flat-square&label=CI"></a>
  <a href="../LICENSE"><img alt="Licença MIT" src="https://img.shields.io/badge/licen%C3%A7a-MIT-16a34a?style=flat-square"></a>
  <img alt="Plataformas Windows e Linux" src="https://img.shields.io/badge/plataformas-Windows%20%7C%20Linux-475569?style=flat-square">
  <img alt="Bash 5.2+ e PowerShell 7" src="https://img.shields.io/badge/Bash%205.2%2B%20%7C%20PowerShell%207-7c3aed?style=flat-square">
  <img alt="Execução local e offline" src="https://img.shields.io/badge/execu%C3%A7%C3%A3o-local%20%7C%20offline-0891b2?style=flat-square">
</p>

<p align="center">
  <a href="#por-que-o-onsitesuite">Por quê</a> ·
  <a href="#início-rápido">Início rápido</a> ·
  <a href="#o-que-o-projeto-oferece">Recursos</a> ·
  <a href="#relatórios-e-evidências">Relatórios</a> ·
  <a href="#arquitetura">Arquitetura</a> ·
  <a href="#estado-e-testes">Estado e testes</a> ·
  <a href="#desenvolvimento">Desenvolvimento</a>
</p>

**O OnSiteSuite reúne num único fluxo a identificação do equipamento, sondagens de hardware e sistema, monitoramento USB, testes de impressão supervisionados e a geração de laudos — mantendo o técnico responsável pela interpretação e pelas decisões.**

Nasceu da experiência prática de **Luís Fernando Gazola** com Field Service e evoluiu do FieldServiceToolkit. É um projeto pessoal, integrado ao ecossistema de iniciativas da **Excelsior Soluções em Tecnologia**, e funciona de forma independente: não exige ExcelsiorDesk, servidor, banco de dados, conta nem internet.

> **Maturidade:** a linha Linux tem suíte automatizada executada localmente e na CI. No Windows, os testes automatizados usam CIM, spooler e USB simulados; o uso prático da linha 2.1.0 foi relatado pelo mantenedor, e os recursos da 2.2.0 em diante ainda não foram homologados em Windows real. Impressão física e guilhotina não são consideradas homologadas por testes simulados.

---

## Por que o OnSiteSuite?

| Problema | O que acontece | Como o OnSiteSuite resolve |
| :--- | :--- | :--- |
| Diagnóstico espalhado em comandos, utilitários e anotações | Cada técnico investiga de um jeito e o registro se perde | Catálogo único de testes (`config/tests.json`) com os mesmos IDs no Linux e no Windows |
| "Funciona" sem evidência | Chamado encerrado sem prova do que foi verificado | Laudo JSON/TXT/HTML com estado, evidência e recomendação por teste |
| Sondagem confundida com teste físico | Impressora listada vira "impressora OK" | Estados `OK`, `ATENCAO`, `FALHA`, `INCONCLUSIVO` e `NAO_SUPORTADO`, e limites explícitos em cada resultado |
| Desconexões USB intermitentes | Difícil provar quando e quantas vezes o dispositivo caiu | Monitor USB por amostragem com eventos, reconexões por dispositivo e comparação entre sessões |
| Ações físicas acidentais | Papel gasto ou guilhotina acionada sem querer | Impressão exige `--yes-print`; corte exige RAW ESC/POS, `--cut-after-each` e `--yes-cut` |
| Mesmo tipo de atendimento todo dia | Marcar teste por teste a cada chamado | Perfis prontos (`rapido`, `notebook`, `pdv`, `rede`, `entrega`) no menu ou com `--profile` |
| "Resolveu?" sem prova | Difícil mostrar o que mudou depois do reparo | `--compare-with` compara o laudo de antes com o de depois, teste a teste |
| Ferramenta que exige servidor ou nuvem | Não funciona em campo, sem rede | Execução local; rede externa só com `--online` / `-Online` |

---

## Início rápido

### Requisitos

| Plataforma | Requisitos |
| :--- | :--- |
| **Linux** | Bash **5.2+** e `jq` **1.7+**; ferramentas de diagnóstico adicionais conforme o teste (`lsblk`, `smartctl`, `lpstat`, `journalctl`…). |
| **Windows 10/11** | **PowerShell 7** (`pwsh.exe`); versão de referência **7.4.6**. Há lançador para CMD. |

Não requer Docker, serviço web, banco de dados nem privilégios administrativos para iniciar. Algumas leituras de hardware (SMART, logs) dependem de permissões.

### 1. Baixar o código

```bash
git clone --branch v2.4.0 --depth 1 https://github.com/luisgazola/OnSiteSuite.git
cd OnSiteSuite
```

Para uso em campo, baixe o pacote de campo (`.zip` ou `.tar.gz`) nas [releases](https://github.com/luisgazola/OnSiteSuite/releases) e confira com `sha256sum -c SHA256SUMS`. Ele traz só o necessário para executar e um `LEIA-ME.txt` com os comandos do dia a dia; testes, documentação de desenvolvimento e arquivos de agentes ficam no repositório. Gere o mesmo pacote localmente com `bash scripts/package.sh dist/`.

### 2. Linux

Instale o `jq` com o comando da sua distribuição:

```bash
sudo apt update && sudo apt install -y jq   # Debian / Ubuntu
sudo dnf install -y jq                      # Fedora
sudo pacman -S --needed jq                  # Arch Linux
sudo emerge -av app-misc/jq                 # Gentoo
```

Na pasta do projeto:

```bash
chmod +x onsite.sh
./onsite.sh                                  # menu interativo
./onsite.sh --info                           # identificação do equipamento
./onsite.sh --list-tests                     # catálogo de testes
./onsite.sh --tests system,cpu,memory,storage
./onsite.sh --all                            # todas as sondagens passivas
./onsite.sh --profile notebook --ticket CH-123  # perfil pronto (veja --list-profiles)
./onsite.sh --profile notebook --compare-with Reports/AAAA/MM/DD/<sessão>/relatorio.json   # antes/depois
./onsite.sh --history                        # últimos laudos
./onsite.sh --open-last                      # abre o laudo HTML mais recente
./onsite.sh --tests troubleshooting --symptom "notebook lento"
./onsite.sh --usb-monitor                    # monitor USB em outra janela
./onsite.sh --usb-monitor --foreground       # monitor no terminal atual
```

No monitor USB, digite **`\q` e ENTER** para encerrar e salvar as evidências. Com GNOME Console, escolha o terminal com `--usb-terminal kgx`.

### 3. Windows — PowerShell 7 e CMD

```powershell
pwsh --version
.\OnSiteSuite.ps1
.\OnSiteSuite.ps1 -InfoOnly
.\OnSiteSuite.ps1 -ListTests
.\OnSiteSuite.ps1 -Tests 'system,cpu,memory,storage' -NonInteractive
.\OnSiteSuite.ps1 -TestProfile notebook -Ticket CH-123 -NonInteractive
.\OnSiteSuite.ps1 -TestProfile notebook -CompareWith .\Reports\AAAA\MM\DD\<sessão>\relatorio.json
.\OnSiteSuite.ps1 -History
.\OnSiteSuite.ps1 -UsbMonitor -UsbTerminal PowerShell
```

```bat
OnSiteSuite.cmd -InfoOnly
OnSiteSuite.cmd -UsbMonitor -UsbTerminal CMD
```

O CMD é só um lançador: o motor continua sendo o PowerShell 7. O OnSiteSuite não altera políticas de execução nem pede elevação de privilégios.

### Atalhos do menu

| Atalho | Ação |
| :--- | :--- |
| Números | Alternar os testes desejados |
| `f` | Escolher um perfil de atendimento |
| `a` | Selecionar todas as sondagens passivas |
| `d` | Informar cliente, chamado, técnico e serial (ENTER mantém, `-` apaga) |
| `r` | Executar a seleção (com o fluxo por sintoma marcado, o menu pergunta o sintoma) |
| `h` | Ver os últimos laudos |
| `u` | Iniciar o monitoramento USB em outra janela |
| `p` | Abrir o assistente de testes de impressão |
| `q` | Sair |

<details>
<summary><strong>Todas as opções da linha de comando (Linux)</strong></summary>

| Opção | Efeito |
| :--- | :--- |
| `--list-tests` | Lista os códigos de testes |
| `--info` / `--show-info` | Mostra a identificação do equipamento e sai / mostra também em execução não interativa |
| `--tests a,b,c` / `--all` | Seleciona testes / todas as sondagens passivas |
| `--profile ID` / `--list-profiles` | Usa um perfil de `config/profiles.json` / lista os perfis |
| `--compare-with ARQUIVO` | Compara com um `relatorio.json` anterior e gera `comparacao.json` |
| `--history` / `--open-last` | Lista os últimos laudos / abre o HTML mais recente |
| `--interactive` | Abre a seleção no terminal |
| `--online` | Autoriza sondagens de rede externas (ping e DNS) |
| `--client`, `--ticket`, `--technician`, `--serial` | Dados opcionais do atendimento |
| `--symptom TEXTO` | Fluxo guiado por sintoma, em texto natural ("notebook lento", "sem internet", "impressora", "sem som"); fluxos em `config/troubleshooting-flows.json` |
| `--output DIRETÓRIO` | Destino dos relatórios (padrão: `Reports/`) |
| `--print-test FILA --yes-print` | Envia comprovantes de teste à fila CUPS |
| `--print-count N` | 1 a 100 comprovantes (padrão: 1) |
| `--print-brand`, `--print-model` | Marca e modelo da impressora no comprovante |
| `--escpos-raw` | Envio RAW ESC/POS, só para impressora compatível |
| `--cut-after-each --yes-cut` / `--cut-mode full\|partial` | Guilhotina após cada comprovante / tipo de corte |
| `--usb-monitor` / `--foreground` | Monitor USB em outra janela / no terminal atual |
| `--usb-terminal NOME` | `auto`, `kgx`, `gnome-terminal`, `konsole`, `xfce4-terminal` ou `xterm` |
| `--usb-interval S` / `--usb-samples N` | Intervalo de 0.2 a 60 s / limite de amostras (0 a 100000) |
| `--usb-baseline ARQUIVO` | Compara com um `usb-resumo.json` anterior |
| `--quiet` | Mostra apenas o caminho do relatório |

No Windows, os parâmetros equivalentes estão em `Get-Help .\OnSiteSuite.ps1 -Full`.

</details>

---

## O que o projeto oferece

| Área | Capacidades | Estado |
| :--- | :--- | :--- |
| **Inventário** | Sistema operacional, fabricante, modelo, número de série / Service Tag quando disponíveis, CPU, memória e armazenamento | Implementado (Linux e Windows) |
| **Hardware e sistema** | CPU, RAM, discos, SMART opcional, bateria, rede local, drivers, áudio, monitores, logs e indicadores de segurança | Implementado; depende do que o equipamento expõe |
| **Periféricos** | Enumeração de USB, impressoras, áudio e monitores | Implementado; enumeração não é teste físico |
| **Monitoramento USB** | Eventos de conexão/desconexão, reconexões por dispositivo, `usb-resumo.json` e comparação com sessão anterior | Implementado; amostragem pode perder eventos breves |
| **Troubleshooting** | 7 fluxos por sintoma (lentidão, internet, bateria, impressão, áudio, tela, disco cheio) e checklist físico supervisionado, sem reparos automáticos | Implementado (orientativo) |
| **Impressão** | Lotes numerados de 1 a 100 comprovantes via CUPS (Linux) ou spooler (Windows); RAW ESC/POS e guilhotina opcionais | Implementado; aceite pelo spooler não confirma impressão nem corte físicos |
| **Uso diário** | Perfis de atendimento, dados do atendimento pelo menu, técnico padrão salvo, resumo do chamado com pendências, histórico e comparação antes/depois | Implementado (Linux e Windows) |
| **Laudos** | JSON (`schemaVersion` 2.0), TXT e HTML com escape de conteúdo, iguais nas duas plataformas (templates em `src/templates/report/`) | Implementado |

> **Limites:** identificar uma impressora não comprova impressão; listar áudio não comprova reprodução; observar uma desconexão USB não identifica o componente defeituoso. Os relatórios preservam essas distinções.

Mais detalhes nas notas da [v2.1.0](RELEASE_2.1.0.md), [v2.2.0](RELEASE_2.2.0.md), [v2.3.0](RELEASE_2.3.0.md) e [v2.4.0](RELEASE_2.4.0.md).

---

## Relatórios e evidências

Cada execução grava em `Reports/AAAA/MM/DD/<sessão>/` ou no diretório de `--output`.

| Arquivo | Conteúdo |
| :--- | :--- |
| `relatorio.json` | Registro estruturado ([`config/report.schema.json`](../config/report.schema.json), `schemaVersion` 2.0) |
| `relatorio.txt` | Resumo legível para anexar a um chamado |
| `relatorio.html` | Laudo para o navegador local |
| `resumo-chamado.txt` | Texto curto para colar no chamado: contagem por estado e pendências com orientação (também mostrado na tela) |
| `comparacao.json` | Com `--compare-with`: mudança de cada teste em relação ao laudo anterior ([`config/report-comparison.schema.json`](../config/report-comparison.schema.json)) |
| `usb-eventos.jsonl` | Eventos do monitor USB |
| `usb-resumo.json` | Estatísticas por dispositivo ([`config/usb-summary.schema.json`](../config/usb-summary.schema.json), `schemaVersion` 1.0) |
| `usb-comparacao.json` | Diferenças em relação à sessão de referência ([`config/usb-comparison.schema.json`](../config/usb-comparison.schema.json)) |
| `comprovante-impressao.txt` | Texto dos comprovantes enviados |

No Linux, a pasta da sessão recebe permissão `0700` e os arquivos `0600`. No Windows, valem as permissões herdadas da pasta de destino.

**Preferências locais (opcional):** ao informar o técnico pelo menu, o OnSiteSuite pergunta se deve salvá-lo como padrão. O arquivo fica fora do projeto — `~/.config/onsitesuite/config.json` no Linux e `%APPDATA%\OnSiteSuite\config.json` no Windows (ou na pasta de `ONS_CONFIG_HOME`) — e aceita só `technician` e `output` (pasta padrão dos laudos). Opções da linha de comando sempre prevalecem.

**Privacidade:** os laudos podem conter número de série, nomes de equipamentos, dados de rede e identificadores de dispositivos. Revise antes de compartilhar e siga as regras de proteção de dados aplicáveis (LGPD).

---

## Arquitetura

**MVC adaptado ao terminal + Service Layer**, com a mesma divisão nas duas plataformas:

```text
onsite.sh | OnSiteSuite.ps1 | OnSiteSuite.cmd   entradas
App/Bootstrap        composição das dependências
Controllers          opções da sessão, validação da combinação e fluxo
Views                menu, painel, perguntas e mensagens
Services             diagnósticos, monitor USB, impressão e relatórios
Domain               contrato de resultado, constantes e regras de validação
Adapters             Linux (/proc, /sys, CUPS) e Windows (CIM, WinSpool)
config/              catálogo de testes, perfis, fluxos de troubleshooting e JSON Schemas
src/templates/report templates HTML e TXT do laudo, compartilhados
```

As regras de entrada (fila de impressão, quantidade, intervalo e amostras USB, lista de testes, sintoma) ficam em `Domain/Validation.sh` e `Domain/Validation.ps1`, como funções puras com testes próprios. Detalhes em [`docs/ARCHITECTURE.md`](ARCHITECTURE.md) e nas decisões em [`docs/adr/`](adr/0001-validacao-de-dominio-e-controller-modular.md).

---

## Estado e testes

| Tipo | Escopo | Onde roda |
| :--- | :--- | :--- |
| Unitário (Linux) | Validação, Controller, View, ReportService, paridade de catálogo e release | Local e CI |
| Unitário (Windows, Pester 6.2.0) | Validação, Controller, ReportService e templates | CI (`windows-2022`) e local com `pwsh` no Linux |
| Integração com dublês | CLI, relatórios, contrato JSON e JSON Schemas, monitor USB com sysfs simulado, impressão com `lp` simulado, terminal `kgx` simulado | Local e CI (Linux) |
| Serviços Windows com dublês | CIM, spooler, USB e terminais simulados | CI (`windows-2022`) e local com `pwsh` no Linux |
| Análise estática | ShellCheck nos scripts Linux; PSScriptAnalyzer no PowerShell | Local e CI |
| Homologação em hardware real | Impressoras, guilhotina, USB físico, Windows real | **Não realizada** — roteiro em [`docs/HOMOLOGACAO.md`](HOMOLOGACAO.md) |

```bash
bash tests/run-linux.sh        # suíte Linux (inclui lint se o ShellCheck estiver instalado)
bash tests/lint-linux.sh       # ShellCheck
```

```powershell
pwsh -NoProfile -File .\tests\run-windows.ps1   # Pester 6.2.0 (inclui lint se o PSScriptAnalyzer estiver instalado)
pwsh -NoProfile -File .\tests\lint-windows.ps1  # PSScriptAnalyzer
```

A CI ([`.github/workflows/ci.yml`](../.github/workflows/ci.yml)) roda em pull requests e em pushes no `main`. Nenhum teste automatizado imprime de verdade, aciona guilhotina ou acessa a rede. Uma tag `vX.Y.Z` publica a release pela CI ([`release.yml`](../.github/workflows/release.yml)). Registros de validação por versão: [2.0.3](VALIDATION_2.0.3.md), [2.1.0](VALIDATION_2.1.0.md), [2.2.0](VALIDATION_2.2.0.md), [2.3.0](VALIDATION_2.3.0.md), [2.4.0](VALIDATION_2.4.0.md).

---

## Documentação

- [`docs/ARCHITECTURE.md`](ARCHITECTURE.md) — camadas, responsabilidades e evolução
- [`docs/adr/`](adr/0001-validacao-de-dominio-e-controller-modular.md) — decisões de arquitetura
- [`docs/SECURITY.md`](SECURITY.md) — consentimento, rede, impressão e privacidade
- [`docs/HOMOLOGACAO.md`](HOMOLOGACAO.md) — roteiro de homologação em hardware real
- [`docs/ROADMAP.md`](ROADMAP.md) — entregue e planejado
- [`CHANGELOG.md`](../CHANGELOG.md) — histórico de versões
- [`REPORT.md`](../REPORT.md) e [`HANDOFF.md`](../HANDOFF.md) — estado atual e próximos passos

---

## Solução de problemas

| Sintoma | Causa provável | O que fazer |
| :--- | :--- | :--- |
| `Erro: jq é obrigatório` | `jq` não instalado | Instale com o comando da sua distribuição |
| Monitor USB não abre outra janela | Sem ambiente gráfico ou terminal não instalado | Use `--usb-monitor --foreground` ou escolha `--usb-terminal` |
| `Recusado: --print-test exige --yes-print` | Proteção contra impressão acidental | Acrescente `--yes-print` se a impressão for intencional |
| SMART ou logs `INCONCLUSIVO` | Falta de permissão ou de `smartmontools` | Instale a ferramenta; execute com permissões autorizadas só se necessário |
| `A seleção interativa requer terminal` | Execução sem TTY (automação) | Use `--tests` ou `--all` |

---

## Desenvolvimento

Leia [`CONTRIBUTING.md`](../CONTRIBUTING.md). Resumo: uma regra nova de entrada começa por um teste em `tests/unit-validation-linux.sh` (ou `tests/windows/Validation.Tests.ps1`); mantenha Linux e Windows em paridade de contrato; preserve os IDs de `config/tests.json` e o `schemaVersion` 2.0; use Conventional Commits. Instruções para agentes de IA em [`AGENTS.md`](../AGENTS.md).

Não publique números de série, dados de clientes, logs sensíveis ou credenciais em issues e PRs. Vulnerabilidades: [`SECURITY.md`](../SECURITY.md).

---

## Colaboradores e origem

Projeto pessoal de **Luís Fernando Gazola** ([luisgazola](https://github.com/luisgazola)), derivado do FieldServiceToolkit e parte do ecossistema de iniciativas da Excelsior Soluções em Tecnologia. Mantenedores em [`MAINTAINERS.md`](../MAINTAINERS.md); titularidade e dependências em [`NOTICE.md`](../NOTICE.md). Código de conduta em [`CODE_OF_CONDUCT.md`](../CODE_OF_CONDUCT.md).

## Licença

Código sob a [licença MIT](../LICENSE). Os resultados são auxiliares ao diagnóstico e não substituem validação física, ferramentas oficiais de fabricantes nem certificação de hardware.

---

<p align="center">
  <em>Medir, registrar e explicar o que foi verificado — e deixar a decisão com quem está em campo.</em>
</p>
