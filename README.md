<p align="right">
  <strong>Português</strong> · <a href="README.en-US.md">English</a>
</p>

<p align="center">
  <img src="https://skillicons.dev/icons?i=bash,powershell,linux,windows,githubactions" alt="Bash, PowerShell, Linux, Windows e GitHub Actions" />
</p>

<h1 align="center">OnSiteSuite</h1>

<p align="center">
  Toolkit de diagnóstico, troubleshooting e evidências técnicas para Field Service e suporte de TI. Reúne num único fluxo a identificação do equipamento, sondagens de hardware e sistema, monitoramento USB, testes de impressão supervisionados e a geração de laudos em JSON, TXT e HTML — tudo local, offline e multiplataforma (Bash + jq no Linux, PowerShell 7 no Windows), mantendo o técnico responsável pela interpretação e pelas decisões.
</p>

<p align="center">
  <a href="https://github.com/luisgazola/OnSiteSuite/releases"><img alt="Versão" src="https://img.shields.io/github/v/release/luisgazola/OnSiteSuite?style=flat-square&label=vers%C3%A3o&color=2563eb"></a>
  <a href="https://github.com/luisgazola/OnSiteSuite/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/luisgazola/OnSiteSuite/ci.yml?branch=main&style=flat-square&label=CI&logo=githubactions&logoColor=white"></a>
  <a href="LICENSE"><img alt="Licença MIT" src="https://img.shields.io/badge/licen%C3%A7a-MIT-16a34a?style=flat-square"></a>
  <img alt="Bash 5.2+" src="https://img.shields.io/badge/Bash-5.2%2B-4EAA25?style=flat-square&logo=gnubash&logoColor=white">
  <img alt="PowerShell 7" src="https://img.shields.io/badge/PowerShell-7-5391FE?style=flat-square">
  <img alt="Execução local e offline" src="https://img.shields.io/badge/execu%C3%A7%C3%A3o-local%20%7C%20offline-0891b2?style=flat-square">
</p>

<p align="center">
  <a href="#-começando">Começando</a> ·
  <a href="#️-executando-os-testes">Testes</a> ·
  <a href="#-implantação">Implantação</a> ·
  <a href="#️-construído-com">Construído com</a> ·
  <a href="#️-colaborando">Colaborando</a> ·
  <a href="#-licença">Licença</a>
</p>

> [!NOTE]
> **Maturidade:** a linha Linux tem suíte automatizada executada localmente e na CI. No Windows, os testes usam CIM, spooler e USB simulados; os recursos da 2.2.0 em diante ainda não foram homologados em Windows real. Impressão física e guilhotina não são consideradas homologadas por testes simulados.

## 🚀 Começando

Essas instruções permitirão que você obtenha uma cópia do projeto em operação na sua máquina local para fins de desenvolvimento e teste.

Consulte **[Implantação](#-implantação)** para saber como levar o OnSiteSuite para os equipamentos em campo. O guia técnico completo (arquitetura, princípios, roadmap e solução de problemas) está em [`docs/GUIA.md`](docs/GUIA.md).

### 📋 Pré-requisitos

| Plataforma | Requisitos |
| :--- | :--- |
| <img src="https://skillicons.dev/icons?i=linux" width="16" /> **Linux** | Bash **5.2+** e `jq` **1.7+**; ferramentas adicionais conforme o teste (`lsblk`, `smartctl`, `lpstat`, `journalctl`…) |
| <img src="https://skillicons.dev/icons?i=windows" width="16" /> **Windows 10/11** | **PowerShell 7** (`pwsh.exe`), versão de referência **7.4.6**. Há lançador para CMD |

Não requer Docker, serviço web, banco de dados, conta, internet nem privilégios administrativos para iniciar. Algumas leituras de hardware (SMART, logs) dependem de permissões.

Instale o `jq` com o comando da sua distribuição:

```bash
sudo apt update && sudo apt install -y jq   # Debian / Ubuntu
sudo dnf install -y jq                      # Fedora
sudo pacman -S --needed jq                  # Arch Linux
sudo emerge -av app-misc/jq                 # Gentoo
```

### 🔧 Instalação

Baixe o código da versão estável:

```bash
git clone --branch v2.4.0 --depth 1 https://github.com/luisgazola/OnSiteSuite.git
cd OnSiteSuite
```

No **Linux**, dê permissão de execução e abra o menu interativo:

```bash
chmod +x onsite.sh
./onsite.sh
```

No **Windows**, pelo PowerShell 7 (ou pelo lançador CMD):

```powershell
.\OnSiteSuite.ps1
```

```bat
OnSiteSuite.cmd -InfoOnly
```

Para uma pequena demonstração, identifique o equipamento e rode as sondagens básicas:

```bash
./onsite.sh --info                              # identificação do equipamento
./onsite.sh --tests system,cpu,memory,storage   # sondagens selecionadas
./onsite.sh --tests troubleshooting --symptom "notebook lento"
./onsite.sh --profile notebook --ticket CH-123   # perfil pronto (veja --list-profiles)
./onsite.sh --history                           # últimos laudos
```

O laudo é gravado em `Reports/AAAA/MM/DD/<sessão>/` como `relatorio.json`, `relatorio.txt` e `relatorio.html`.

<details>
<summary><strong>Todas as opções da linha de comando (Linux)</strong></summary>

| Opção | Efeito |
| :--- | :--- |
| `--list-tests` | Lista os códigos de testes |
| `--info` / `--show-info` | Mostra a identificação do equipamento e sai / mostra também em execução não interativa |
| `--tests a,b,c` / `--all` | Seleciona testes / todas as sondagens passivas |
| `--interactive` | Abre a seleção no terminal |
| `--online` | Autoriza sondagens de rede externas (ping e DNS) |
| `--client`, `--ticket`, `--technician`, `--serial` | Dados opcionais do atendimento |
| `--symptom TEXTO` | Fluxo guiado por sintoma ("notebook lento", "sem internet", "impressora", "sem som") |
| `--output DIRETÓRIO` | Destino dos relatórios (padrão: `Reports/`) |
| `--print-test FILA --yes-print` | Envia comprovantes de teste à fila CUPS |
| `--print-count N` | 1 a 100 comprovantes (padrão: 1) |
| `--escpos-raw` | Envio RAW ESC/POS, só para impressora compatível |
| `--cut-after-each --yes-cut` / `--cut-mode full\|partial` | Guilhotina após cada comprovante / tipo de corte |
| `--usb-monitor` / `--foreground` | Monitor USB em outra janela / no terminal atual |
| `--usb-terminal NOME` | `auto`, `kgx`, `gnome-terminal`, `konsole`, `xfce4-terminal` ou `xterm` |
| `--usb-interval S` / `--usb-samples N` | Intervalo de 0.2 a 60 s / limite de amostras |
| `--usb-baseline ARQUIVO` | Compara com um `usb-resumo.json` anterior |
| `--profile ID` / `--list-profiles` | Usa um perfil de `config/profiles.json` / lista os perfis |
| `--compare-with ARQUIVO` | Compara com um `relatorio.json` anterior e gera `comparacao.json` |
| `--history` / `--open-last` | Lista os últimos laudos / abre o HTML mais recente |
| `--quiet` | Mostra apenas o caminho do relatório |

No Windows, os parâmetros equivalentes estão em `Get-Help .\OnSiteSuite.ps1 -Full`.

</details>

<details>
<summary><strong>Relatórios e evidências gerados</strong></summary>

| Arquivo | Conteúdo |
| :--- | :--- |
| `relatorio.json` | Registro estruturado ([`config/report.schema.json`](config/report.schema.json), `schemaVersion` 2.0) |
| `relatorio.txt` | Resumo legível para anexar a um chamado |
| `relatorio.html` | Laudo para o navegador local |
| `usb-eventos.jsonl` | Eventos do monitor USB |
| `usb-resumo.json` | Estatísticas por dispositivo |
| `usb-comparacao.json` | Diferenças em relação à sessão de referência |
| `comprovante-impressao.txt` | Texto dos comprovantes enviados |
| `resumo-chamado.txt` | Texto curto para colar no chamado, com as pendências e a orientação de cada uma |
| `comparacao.json` | Com `--compare-with`: mudança de cada teste em relação ao laudo anterior ([`config/report-comparison.schema.json`](config/report-comparison.schema.json)) |

**Privacidade:** os laudos podem conter número de série, nomes de equipamentos e dados de rede. Revise antes de compartilhar e siga a LGPD.

</details>

## ⚙️ Executando os testes

A suíte roda localmente e na CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) a cada pull request e push no `main`. Nenhum teste automatizado imprime de verdade, aciona guilhotina ou acessa a rede.

```bash
bash tests/run-linux.sh                          # suíte Linux completa
```

```powershell
pwsh -NoProfile -File .\tests\run-windows.ps1    # suíte Windows (Pester 6.2.0)
```

### 🔩 Analise os testes de ponta a ponta

Os testes de integração exercitam a CLI de ponta a ponta com dublês: geram relatórios reais, validam o contrato JSON contra os JSON Schemas, simulam o monitor USB via sysfs, a impressão via `lp` e o terminal `kgx`. Assim, garantem que o laudo entregue ao técnico tenha sempre o mesmo formato no Linux e no Windows.

```bash
bash tests/contract-linux.sh          # contrato do relatório e JSON Schemas
bash tests/catalog-parity-linux.sh    # paridade do catálogo Linux × Windows
```

A homologação em hardware real (impressoras, guilhotina, USB físico, Windows real) segue o roteiro em [`docs/HOMOLOGACAO.md`](docs/HOMOLOGACAO.md).

### ⌨️ E testes de estilo de codificação

ShellCheck nos scripts Bash e PSScriptAnalyzer no PowerShell, para evitar armadilhas de quoting, variáveis não inicializadas e más práticas de script.

```bash
bash tests/lint-linux.sh                         # ShellCheck
```

```powershell
pwsh -NoProfile -File .\tests\lint-windows.ps1   # PSScriptAnalyzer
```

## 📦 Implantação

O OnSiteSuite não tem servidor: implantar é levar a pasta do projeto até o equipamento.

1. Baixe o pacote de campo `OnSiteSuite-X.Y.Z.zip` (ou `.tar.gz`) nas [releases](https://github.com/luisgazola/OnSiteSuite/releases).
2. Confira a integridade com `sha256sum -c SHA256SUMS`.
3. Copie a pasta para um pendrive ou para o equipamento e execute `onsite.sh` ou `OnSiteSuite.cmd`. O `LEIA-ME.txt` do pacote resume os comandos do dia a dia.

O pacote de campo leva só o necessário para executar: lançadores, `src/`, `config/`, `VERSION`, `LICENSE`, `NOTICE.md` e `LEIA-ME.txt`. Testes, documentação de desenvolvimento e arquivos de agentes (`AGENTS.md`, `CLAUDE.md`…) ficam de fora; o código-fonte completo continua nos arquivos *Source code* da release e no `git clone`.

Para gerar o mesmo pacote localmente: `bash scripts/package.sh dist/`. Uma tag `vX.Y.Z` publica a release automaticamente pela CI ([`release.yml`](.github/workflows/release.yml)).

## 🛠️ Construído com

* [Bash](https://www.gnu.org/software/bash/) + [jq](https://jqlang.github.io/jq/) - Motor e laudos na linha Linux
* [PowerShell 7](https://learn.microsoft.com/powershell/) - Motor da linha Windows (CIM e WinSpool)
* [Pester](https://pester.dev/) - Testes automatizados no Windows
* [ShellCheck](https://www.shellcheck.net/) e [PSScriptAnalyzer](https://github.com/PowerShell/PSScriptAnalyzer) - Análise estática
* [GitHub Actions](https://github.com/features/actions) - CI e publicação de releases

Arquitetura (MVC adaptado ao terminal + Service Layer) em [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) e decisões em [`docs/adr/`](docs/adr/).

## 🖇️ Colaborando

Por favor, leia o [CONTRIBUTING.md](CONTRIBUTING.md) para obter detalhes sobre o nosso [código de conduta](CODE_OF_CONDUCT.md) e o processo para nos enviar pull requests. Vulnerabilidades: [SECURITY.md](SECURITY.md).

## 📌 Versão

Nós usamos [SemVer](https://semver.org/lang/pt-BR/) para controle de versão. Para as versões disponíveis, observe as [tags neste repositório](https://github.com/luisgazola/OnSiteSuite/tags) e o [CHANGELOG](CHANGELOG.md).

## ✒️ Autores

* **Luís Fernando Gazola** - *Criação e manutenção* - [luisgazola](https://github.com/luisgazola)

Você também pode ver a lista de todos os [colaboradores](https://github.com/luisgazola/OnSiteSuite/graphs/contributors) que participaram deste projeto. Mantenedores em [MAINTAINERS.md](MAINTAINERS.md); origem e titularidade em [NOTICE.md](NOTICE.md).

## 📄 Licença

Este projeto está sob a licença MIT - veja o arquivo [LICENSE](LICENSE) para detalhes. Os resultados são auxiliares ao diagnóstico e não substituem validação física, ferramentas oficiais de fabricantes nem certificação de hardware.

## 🎁 Expressões de gratidão

* Deixe uma ⭐ no repositório se ele te ajudou em campo;
* Conte a outros técnicos sobre este projeto 📢;
* Abra uma [issue](https://github.com/luisgazola/OnSiteSuite/issues) com o seu cenário de uso 🐛;
* Um agradecimento publicamente 🫂.

---

<p align="center">
  ⌨️ com ❤️ por <a href="https://github.com/luisgazola">Luís Fernando Gazola</a> 😊
</p>
