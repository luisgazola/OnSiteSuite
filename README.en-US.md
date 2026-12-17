<p align="right">
  <a href="README.md">Português</a> · <strong>English</strong>
</p>

<p align="center">
  <img src="https://skillicons.dev/icons?i=bash,powershell,linux,windows,githubactions" alt="Bash, PowerShell, Linux, Windows and GitHub Actions" />
</p>

<h1 align="center">OnSiteSuite</h1>

<p align="center">
  Diagnostics, troubleshooting and technical-evidence toolkit for Field Service and IT support. It brings equipment identification, hardware and system probes, USB monitoring, supervised print tests and JSON, TXT and HTML reports together in a single flow — local, offline and cross-platform (Bash + jq on Linux, PowerShell 7 on Windows), while the technician stays in charge of interpretation and decisions.
</p>

<p align="center">
  <a href="https://github.com/luisgazola/OnSiteSuite/releases"><img alt="Version" src="https://img.shields.io/github/v/release/luisgazola/OnSiteSuite?style=flat-square&label=version&color=2563eb"></a>
  <a href="https://github.com/luisgazola/OnSiteSuite/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/luisgazola/OnSiteSuite/ci.yml?branch=main&style=flat-square&label=CI&logo=githubactions&logoColor=white"></a>
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-16a34a?style=flat-square"></a>
  <img alt="Bash 5.2+" src="https://img.shields.io/badge/Bash-5.2%2B-4EAA25?style=flat-square&logo=gnubash&logoColor=white">
  <img alt="PowerShell 7" src="https://img.shields.io/badge/PowerShell-7-5391FE?style=flat-square">
  <img alt="Local and offline" src="https://img.shields.io/badge/runs-local%20%7C%20offline-0891b2?style=flat-square">
</p>

<p align="center">
  <a href="#-getting-started">Getting started</a> ·
  <a href="#️-running-the-tests">Tests</a> ·
  <a href="#-deployment">Deployment</a> ·
  <a href="#️-built-with">Built with</a> ·
  <a href="#️-contributing">Contributing</a> ·
  <a href="#-license">License</a>
</p>

> [!NOTE]
> **Maturity:** the Linux line has an automated suite run locally and in CI. On Windows, tests use simulated CIM, spooler and USB; features from 2.2.0 onward have not yet been validated on real Windows. Physical printing and the cutter are not considered validated by simulated tests.

## 🚀 Getting started

These instructions will get you a copy of the project up and running on your local machine for development and testing purposes.

See **[Deployment](#-deployment)** for how to take OnSiteSuite to equipment in the field. The full technical guide (architecture, principles, roadmap and troubleshooting) is in [`docs/GUIDE.en-US.md`](docs/GUIDE.en-US.md).

### 📋 Prerequisites

| Platform | Requirements |
| :--- | :--- |
| <img src="https://skillicons.dev/icons?i=linux" width="16" /> **Linux** | Bash **5.2+** and `jq` **1.7+**; extra tools depending on the test (`lsblk`, `smartctl`, `lpstat`, `journalctl`…) |
| <img src="https://skillicons.dev/icons?i=windows" width="16" /> **Windows 10/11** | **PowerShell 7** (`pwsh.exe`), reference version **7.4.6**. A CMD launcher is included |

No Docker, web service, database, account, internet or admin rights are needed to start. Some hardware reads (SMART, logs) depend on permissions.

Install `jq` with your distribution's command:

```bash
sudo apt update && sudo apt install -y jq   # Debian / Ubuntu
sudo dnf install -y jq                      # Fedora
sudo pacman -S --needed jq                  # Arch Linux
sudo emerge -av app-misc/jq                 # Gentoo
```

### 🔧 Installing

Download the stable version:

```bash
git clone --branch v2.4.0 --depth 1 https://github.com/luisgazola/OnSiteSuite.git
cd OnSiteSuite
```

On **Linux**, make it executable and open the interactive menu:

```bash
chmod +x onsite.sh
./onsite.sh
```

On **Windows**, from PowerShell 7 (or the CMD launcher):

```powershell
.\OnSiteSuite.ps1
```

```bat
OnSiteSuite.cmd -InfoOnly
```

For a quick demo, identify the equipment and run the basic probes:

```bash
./onsite.sh --info                              # equipment identification
./onsite.sh --tests system,cpu,memory,storage   # selected probes
./onsite.sh --tests troubleshooting --symptom "notebook lento"
./onsite.sh --profile notebook --ticket CH-123   # ready-made profile (see --list-profiles)
./onsite.sh --history                           # latest reports
```

The report is saved to `Reports/YYYY/MM/DD/<session>/` as `relatorio.json`, `relatorio.txt` and `relatorio.html`.

<details>
<summary><strong>All command-line options (Linux)</strong></summary>

| Option | Effect |
| :--- | :--- |
| `--list-tests` | Lists the test codes |
| `--info` / `--show-info` | Shows equipment identification and exits / also shows it in non-interactive runs |
| `--tests a,b,c` / `--all` | Selects tests / all passive probes |
| `--interactive` | Opens the selection in the terminal |
| `--online` | Allows external network probes (ping and DNS) |
| `--client`, `--ticket`, `--technician`, `--serial` | Optional service-call data |
| `--symptom TEXT` | Symptom-guided flow ("notebook lento", "sem internet", "impressora", "sem som") |
| `--output DIRECTORY` | Report destination (default: `Reports/`) |
| `--print-test QUEUE --yes-print` | Sends test receipts to the CUPS queue |
| `--print-count N` | 1 to 100 receipts (default: 1) |
| `--escpos-raw` | RAW ESC/POS output, only for compatible printers |
| `--cut-after-each --yes-cut` / `--cut-mode full\|partial` | Cutter after each receipt / cut type |
| `--usb-monitor` / `--foreground` | USB monitor in another window / in the current terminal |
| `--usb-terminal NAME` | `auto`, `kgx`, `gnome-terminal`, `konsole`, `xfce4-terminal` or `xterm` |
| `--usb-interval S` / `--usb-samples N` | Interval from 0.2 to 60 s / sample limit |
| `--usb-baseline FILE` | Compares with a previous `usb-resumo.json` |
| `--profile ID` / `--list-profiles` | Uses a profile from `config/profiles.json` / lists the profiles |
| `--compare-with FILE` | Compares with a previous `relatorio.json` and writes `comparacao.json` |
| `--history` / `--open-last` | Lists the latest reports / opens the most recent HTML |
| `--quiet` | Prints only the report path |

On Windows, the equivalent parameters are in `Get-Help .\OnSiteSuite.ps1 -Full`.

</details>

<details>
<summary><strong>Generated reports and evidence</strong></summary>

| File | Content |
| :--- | :--- |
| `relatorio.json` | Structured record ([`config/report.schema.json`](config/report.schema.json), `schemaVersion` 2.0) |
| `relatorio.txt` | Readable summary to attach to a ticket |
| `relatorio.html` | Report for the local browser |
| `usb-eventos.jsonl` | USB monitor events |
| `usb-resumo.json` | Per-device statistics |
| `usb-comparacao.json` | Differences from the reference session |
| `comprovante-impressao.txt` | Text of the receipts sent |
| `resumo-chamado.txt` | Short text to paste into the ticket, with pending items and guidance for each |
| `comparacao.json` | With `--compare-with`: change of each test relative to the previous report ([`config/report-comparison.schema.json`](config/report-comparison.schema.json)) |

**Privacy:** reports may contain serial numbers, equipment names and network data. Review them before sharing and follow applicable data-protection rules.

</details>

## ⚙️ Running the tests

The suite runs locally and in CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) on every pull request and push to `main`. No automated test actually prints, fires the cutter or touches the network.

```bash
bash tests/run-linux.sh                          # full Linux suite
```

```powershell
pwsh -NoProfile -File .\tests\run-windows.ps1    # Windows suite (Pester 6.2.0)
```

### 🔩 Break down into end to end tests

Integration tests drive the CLI end to end with test doubles: they generate real reports, validate the JSON contract against the JSON Schemas, and simulate the USB monitor via sysfs, printing via `lp` and the `kgx` terminal. This ensures the report the technician receives always has the same shape on Linux and Windows.

```bash
bash tests/contract-linux.sh          # report contract and JSON Schemas
bash tests/catalog-parity-linux.sh    # Linux × Windows catalog parity
```

Validation on real hardware (printers, cutter, physical USB, real Windows) follows [`docs/HOMOLOGACAO.md`](docs/HOMOLOGACAO.md).

### ⌨️ And coding style tests

ShellCheck on the Bash scripts and PSScriptAnalyzer on PowerShell, to catch quoting pitfalls, uninitialized variables and bad scripting practices.

```bash
bash tests/lint-linux.sh                         # ShellCheck
```

```powershell
pwsh -NoProfile -File .\tests\lint-windows.ps1   # PSScriptAnalyzer
```

## 📦 Deployment

OnSiteSuite has no server: deploying means taking the project folder to the equipment.

1. Download the field package `OnSiteSuite-X.Y.Z.zip` (or `.tar.gz`) from [releases](https://github.com/luisgazola/OnSiteSuite/releases).
2. Check integrity with `sha256sum -c SHA256SUMS`.
3. Copy the folder to a USB drive or the equipment and run `onsite.sh` or `OnSiteSuite.cmd`. The package's `LEIA-ME.txt` (in Portuguese) summarizes the everyday commands.

The field package carries only what is needed to run: launchers, `src/`, `config/`, `VERSION`, `LICENSE`, `NOTICE.md` and `LEIA-ME.txt`. Tests, development docs and agent files (`AGENTS.md`, `CLAUDE.md`…) are left out; the full source code remains in the release's *Source code* archives and in `git clone`.

To build the same package locally: `bash scripts/package.sh dist/`. A `vX.Y.Z` tag publishes the release automatically through CI ([`release.yml`](.github/workflows/release.yml)).

## 🛠️ Built with

* [Bash](https://www.gnu.org/software/bash/) + [jq](https://jqlang.github.io/jq/) - Engine and reports on Linux
* [PowerShell 7](https://learn.microsoft.com/powershell/) - Windows engine (CIM and WinSpool)
* [Pester](https://pester.dev/) - Automated tests on Windows
* [ShellCheck](https://www.shellcheck.net/) and [PSScriptAnalyzer](https://github.com/PowerShell/PSScriptAnalyzer) - Static analysis
* [GitHub Actions](https://github.com/features/actions) - CI and release publishing

Architecture (terminal-adapted MVC + Service Layer) in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) and decisions in [`docs/adr/`](docs/adr/).

## 🖇️ Contributing

Please read [CONTRIBUTING.md](CONTRIBUTING.md) for details on our [code of conduct](CODE_OF_CONDUCT.md) and the process for submitting pull requests. Vulnerabilities: [SECURITY.md](SECURITY.md).

## 📌 Versioning

We use [SemVer](https://semver.org/) for versioning. For the versions available, see the [tags on this repository](https://github.com/luisgazola/OnSiteSuite/tags) and the [CHANGELOG](CHANGELOG.md).

## ✒️ Authors

* **Luís Fernando Gazola** - *Creator and maintainer* - [luisgazola](https://github.com/luisgazola)

See also the list of [contributors](https://github.com/luisgazola/OnSiteSuite/graphs/contributors) who participated in this project. Maintainers in [MAINTAINERS.md](MAINTAINERS.md); origin and ownership in [NOTICE.md](NOTICE.md).

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details. Results support diagnosis and do not replace physical validation, official manufacturer tools or hardware certification.

## 🎁 Acknowledgements

* Leave a ⭐ on the repository if it helped you in the field;
* Tell other technicians about this project 📢;
* Open an [issue](https://github.com/luisgazola/OnSiteSuite/issues) describing your use case 🐛;
* Say thanks publicly 🫂.

---

<p align="center">
  ⌨️ with ❤️ by <a href="https://github.com/luisgazola">Luís Fernando Gazola</a> 😊
</p>
