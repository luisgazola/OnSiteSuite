<p align="right">
  <a href="GUIA.md">Português</a> | <strong>English</strong>
</p>

<h1 align="center">O N S I T E S U I T E</h1>

<p align="center">
  <strong>Diagnostics, troubleshooting and technical evidence for Field Service and IT support — local, offline and cross-platform.</strong>
  <br/>
  <sub>Bash + jq on Linux, PowerShell 7 on Windows. JSON, TXT and HTML reports with no server, account or internet.</sub>
</p>

<p align="center">
  <a href="../CHANGELOG.md"><img alt="Version 2.4.0" src="https://img.shields.io/badge/version-2.4.0-2563eb?style=flat-square"></a>
  <a href="https://github.com/luisgazola/OnSiteSuite/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/luisgazola/OnSiteSuite/ci.yml?branch=main&style=flat-square&label=CI"></a>
  <a href="../LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-16a34a?style=flat-square"></a>
  <img alt="Windows and Linux platforms" src="https://img.shields.io/badge/platforms-Windows%20%7C%20Linux-475569?style=flat-square">
  <img alt="Bash 5.2+ and PowerShell 7" src="https://img.shields.io/badge/Bash%205.2%2B%20%7C%20PowerShell%207-7c3aed?style=flat-square">
  <img alt="Local and offline execution" src="https://img.shields.io/badge/execution-local%20%7C%20offline-0891b2?style=flat-square">
</p>

<p align="center">
  <a href="#why-onsitesuite">Why</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#what-the-project-offers">Features</a> ·
  <a href="#reports-and-evidence">Reports</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#status-and-tests">Status and tests</a> ·
  <a href="#development">Development</a>
</p>

**OnSiteSuite brings equipment identification, hardware and system probes, USB monitoring, supervised print tests and report generation into a single flow — while keeping the technician responsible for interpretation and decisions.**

It grew out of **Luís Fernando Gazola**'s hands-on Field Service experience and evolved from FieldServiceToolkit. It is a personal project, part of the **Excelsior Soluções em Tecnologia** ecosystem of initiatives, and runs independently: it does not require ExcelsiorDesk, a server, a database, an account or internet access.

> **Maturity:** the Linux line has an automated suite that runs locally and in CI. On Windows, automated tests use simulated CIM, spooler and USB; practical use of the 2.1.0 line was reported by the maintainer, and the features from 2.2.0 onwards have not yet been validated on real Windows hardware. Physical printing and cutting are not considered validated by simulated tests.

---

## Why OnSiteSuite?

| Problem | What happens | How OnSiteSuite solves it |
| :--- | :--- | :--- |
| Diagnostics scattered across commands, utilities and notes | Each technician investigates differently and the record is lost | Single test catalog (`config/tests.json`) with the same IDs on Linux and Windows |
| "It works" without evidence | Ticket closed with no proof of what was checked | JSON/TXT/HTML report with status, evidence and recommendation per test |
| A probe mistaken for a physical test | A listed printer becomes a "working printer" | `OK`, `ATENCAO`, `FALHA`, `INCONCLUSIVO` and `NAO_SUPORTADO` statuses, with explicit limits in each result |
| Intermittent USB disconnections | Hard to prove when and how often the device dropped | Sampling USB monitor with events, per-device reconnections and session comparison |
| Accidental physical actions | Paper wasted or cutter triggered by mistake | Printing requires `--yes-print`; cutting requires RAW ESC/POS, `--cut-after-each` and `--yes-cut` |
| The same kind of service call every day | Ticking test by test on every call | Ready-made profiles (`rapido`, `notebook`, `pdv`, `rede`, `entrega`) in the menu or with `--profile` |
| "Is it fixed?" without proof | Hard to show what changed after the repair | `--compare-with` compares the before and after reports, test by test |
| Tools that need a server or the cloud | Useless in the field without a network | Local execution; external network only with `--online` / `-Online` |

---

## Quick start

### Requirements

| Platform | Requirements |
| :--- | :--- |
| **Linux** | Bash **5.2+** and `jq` **1.7+**; additional diagnostic tools depending on the test (`lsblk`, `smartctl`, `lpstat`, `journalctl`…). |
| **Windows 10/11** | **PowerShell 7** (`pwsh.exe`); reference version **7.4.6**. A CMD launcher is included. |

No Docker, web service, database or administrative privileges are needed to start. Some hardware reads (SMART, logs) depend on permissions.

### 1. Get the code

```bash
git clone --branch v2.4.0 --depth 1 https://github.com/luisgazola/OnSiteSuite.git
cd OnSiteSuite
```

For field use, download the field package (`.zip` or `.tar.gz`) from [releases](https://github.com/luisgazola/OnSiteSuite/releases) and verify it with `sha256sum -c SHA256SUMS`. It carries only what is needed to run plus a `LEIA-ME.txt` (in Portuguese) with the everyday commands; tests, development docs and agent files stay in the repository. Build the same package locally with `bash scripts/package.sh dist/`.

### 2. Linux

Install `jq` with your distribution's command:

```bash
sudo apt update && sudo apt install -y jq   # Debian / Ubuntu
sudo dnf install -y jq                      # Fedora
sudo pacman -S --needed jq                  # Arch Linux
sudo emerge -av app-misc/jq                 # Gentoo
```

From the project folder:

```bash
chmod +x onsite.sh
./onsite.sh                                  # interactive menu
./onsite.sh --info                           # equipment identification
./onsite.sh --list-tests                     # test catalog
./onsite.sh --tests system,cpu,memory,storage
./onsite.sh --all                            # all passive probes
./onsite.sh --profile notebook --ticket CH-123  # ready-made profile (see --list-profiles)
./onsite.sh --profile notebook --compare-with Reports/YYYY/MM/DD/<session>/relatorio.json   # before/after
./onsite.sh --history                        # latest reports
./onsite.sh --open-last                      # opens the most recent HTML report
./onsite.sh --tests troubleshooting --symptom "notebook lento"
./onsite.sh --usb-monitor                    # USB monitor in another window
./onsite.sh --usb-monitor --foreground       # monitor in the current terminal
```

In the USB monitor, type **`\q` and ENTER** to stop and save the evidence. With GNOME Console, choose the terminal with `--usb-terminal kgx`.

### 3. Windows — PowerShell 7 and CMD

```powershell
pwsh --version
.\OnSiteSuite.ps1
.\OnSiteSuite.ps1 -InfoOnly
.\OnSiteSuite.ps1 -ListTests
.\OnSiteSuite.ps1 -Tests 'system,cpu,memory,storage' -NonInteractive
.\OnSiteSuite.ps1 -TestProfile notebook -Ticket CH-123 -NonInteractive
.\OnSiteSuite.ps1 -TestProfile notebook -CompareWith .\Reports\YYYY\MM\DD\<session>\relatorio.json
.\OnSiteSuite.ps1 -History
.\OnSiteSuite.ps1 -UsbMonitor -UsbTerminal PowerShell
```

```bat
OnSiteSuite.cmd -InfoOnly
OnSiteSuite.cmd -UsbMonitor -UsbTerminal CMD
```

CMD is only a launcher: the engine is still PowerShell 7. OnSiteSuite does not change execution policies or request privilege elevation.

### Menu shortcuts

| Shortcut | Action |
| :--- | :--- |
| Numbers | Toggle the desired tests |
| `f` | Choose a service profile |
| `a` | Select all passive probes |
| `d` | Enter client, ticket, technician and serial (ENTER keeps, `-` clears) |
| `r` | Run the selection (with the symptom flow ticked, the menu asks for the symptom) |
| `h` | Show the latest reports |
| `u` | Start USB monitoring in another window |
| `p` | Open the print test wizard |
| `q` | Quit |

<details>
<summary><strong>All command-line options (Linux)</strong></summary>

| Option | Effect |
| :--- | :--- |
| `--list-tests` | Lists the test codes |
| `--info` / `--show-info` | Shows equipment identification and exits / also shows it in non-interactive runs |
| `--tests a,b,c` / `--all` | Selects tests / all passive probes |
| `--profile ID` / `--list-profiles` | Uses a profile from `config/profiles.json` / lists the profiles |
| `--compare-with FILE` | Compares with a previous `relatorio.json` and writes `comparacao.json` |
| `--history` / `--open-last` | Lists the latest reports / opens the most recent HTML |
| `--interactive` | Opens the selection in the terminal |
| `--online` | Authorizes external network probes (ping and DNS) |
| `--client`, `--ticket`, `--technician`, `--serial` | Optional service-call data |
| `--symptom TEXT` | Symptom-guided flow in natural Portuguese text ("notebook lento", "sem internet", "impressora", "sem som"); flows in `config/troubleshooting-flows.json` |
| `--output DIRECTORY` | Report destination (default: `Reports/`) |
| `--print-test QUEUE --yes-print` | Sends test receipts to the CUPS queue |
| `--print-count N` | 1 to 100 receipts (default: 1) |
| `--print-brand`, `--print-model` | Printer brand and model on the receipt |
| `--escpos-raw` | RAW ESC/POS output, only for compatible printers |
| `--cut-after-each --yes-cut` / `--cut-mode full\|partial` | Cutter after each receipt / cut type |
| `--usb-monitor` / `--foreground` | USB monitor in another window / in the current terminal |
| `--usb-terminal NAME` | `auto`, `kgx`, `gnome-terminal`, `konsole`, `xfce4-terminal` or `xterm` |
| `--usb-interval S` / `--usb-samples N` | Interval from 0.2 to 60 s / sample limit (0 to 100000) |
| `--usb-baseline FILE` | Compares with a previous `usb-resumo.json` |
| `--quiet` | Prints only the report path |

On Windows, the equivalent parameters are listed by `Get-Help .\OnSiteSuite.ps1 -Full`.

</details>

---

## What the project offers

| Area | Capabilities | Status |
| :--- | :--- | :--- |
| **Inventory** | Operating system, manufacturer, model, serial number / Service Tag when available, CPU, memory and storage | Implemented (Linux and Windows) |
| **Hardware and system** | CPU, RAM, disks, optional SMART, battery, local network, drivers, audio, displays, logs and security indicators | Implemented; depends on what the equipment exposes |
| **Peripherals** | Enumeration of USB devices, printers, audio and displays | Implemented; enumeration is not a physical test |
| **USB monitoring** | Connect/disconnect events, per-device reconnections, `usb-resumo.json` and comparison with a previous session | Implemented; sampling may miss brief events |
| **Troubleshooting** | 7 symptom-based flows (slowness, internet, battery, printing, audio, display, full disk) and a supervised physical checklist, with no automatic repairs | Implemented (guidance only) |
| **Printing** | Numbered batches of 1 to 100 receipts via CUPS (Linux) or the spooler (Windows); optional RAW ESC/POS and cutter | Implemented; spooler acceptance does not confirm physical printing or cutting |
| **Daily use** | Service profiles, service-call data in the menu, saved default technician, ticket summary with pending items, history and before/after comparison | Implemented (Linux and Windows) |
| **Reports** | JSON (`schemaVersion` 2.0), TXT and HTML with content escaping, identical on both platforms (templates in `src/templates/report/`) | Implemented |

> **Limits:** identifying a printer does not prove it prints; listing audio devices does not prove playback; observing a USB disconnection does not identify the faulty component. Reports preserve these distinctions.

More details in the [v2.1.0](RELEASE_2.1.0.md), [v2.2.0](RELEASE_2.2.0.md), [v2.3.0](RELEASE_2.3.0.md) and [v2.4.0](RELEASE_2.4.0.md) notes (in Portuguese).

---

## Reports and evidence

Each run writes to `Reports/YYYY/MM/DD/<session>/` or to the `--output` directory.

| File | Content |
| :--- | :--- |
| `relatorio.json` | Structured record ([`config/report.schema.json`](../config/report.schema.json), `schemaVersion` 2.0) |
| `relatorio.txt` | Readable summary to attach to a ticket |
| `relatorio.html` | Report for the local browser |
| `resumo-chamado.txt` | Short text to paste into the ticket: count per status and pending items with guidance (also shown on screen) |
| `comparacao.json` | With `--compare-with`: change of each test relative to the previous report ([`config/report-comparison.schema.json`](../config/report-comparison.schema.json)) |
| `usb-eventos.jsonl` | USB monitor events |
| `usb-resumo.json` | Per-device statistics ([`config/usb-summary.schema.json`](../config/usb-summary.schema.json), `schemaVersion` 1.0) |
| `usb-comparacao.json` | Differences from the reference session ([`config/usb-comparison.schema.json`](../config/usb-comparison.schema.json)) |
| `comprovante-impressao.txt` | Text of the receipts sent |

On Linux, the session folder gets `0700` permissions and the files `0600`. On Windows, the destination folder's inherited permissions apply.

**Local preferences (optional):** when the technician is entered through the menu, OnSiteSuite asks whether to save it as the default. The file lives outside the project — `~/.config/onsitesuite/config.json` on Linux and `%APPDATA%\OnSiteSuite\config.json` on Windows (or in the `ONS_CONFIG_HOME` folder) — and accepts only `technician` and `output` (default report folder). Command-line options always take precedence.

**Privacy:** reports may contain serial numbers, equipment names, network data and device identifiers. Review them before sharing and follow the applicable data protection rules (such as Brazil's LGPD).

---

## Architecture

**Terminal-adapted MVC + Service Layer**, with the same split on both platforms:

```text
onsite.sh | OnSiteSuite.ps1 | OnSiteSuite.cmd   entry points
App/Bootstrap        dependency composition
Controllers          session options, option-combination validation and flow
Views                menu, panel, prompts and messages
Services             diagnostics, USB monitor, printing and reports
Domain               result contract, constants and validation rules
Adapters             Linux (/proc, /sys, CUPS) and Windows (CIM, WinSpool)
config/              test catalog, profiles, troubleshooting flows and JSON Schemas
src/templates/report shared HTML and TXT report templates
```

Input rules (print queue, count, USB interval and samples, test list, symptom) live in `Domain/Validation.sh` and `Domain/Validation.ps1` as pure functions with their own tests. Details in [`docs/ARCHITECTURE.md`](ARCHITECTURE.md) and the decisions in [`docs/adr/`](adr/0001-validacao-de-dominio-e-controller-modular.md) (in Portuguese).

---

## Status and tests

| Type | Scope | Where it runs |
| :--- | :--- | :--- |
| Unit (Linux) | Validation, Controller, View, ReportService, catalog parity and release tooling | Local and CI |
| Unit (Windows, Pester 6.2.0) | Validation, Controller, ReportService and templates | CI (`windows-2022`) and locally with `pwsh` on Linux |
| Integration with test doubles | CLI, reports, JSON contract and JSON Schemas, USB monitor with simulated sysfs, printing with simulated `lp`, simulated `kgx` terminal | Local and CI (Linux) |
| Windows services with test doubles | Simulated CIM, spooler, USB and terminals | CI (`windows-2022`) and locally with `pwsh` on Linux |
| Static analysis | ShellCheck on Linux scripts; PSScriptAnalyzer on PowerShell | Local and CI |
| Real hardware validation | Printers, cutter, physical USB, real Windows | **Not performed** — plan in [`docs/HOMOLOGACAO.md`](HOMOLOGACAO.md) (in Portuguese) |

```bash
bash tests/run-linux.sh        # Linux suite (includes lint when ShellCheck is installed)
bash tests/lint-linux.sh       # ShellCheck
```

```powershell
pwsh -NoProfile -File .\tests\run-windows.ps1   # Pester 6.2.0 (includes lint when PSScriptAnalyzer is installed)
pwsh -NoProfile -File .\tests\lint-windows.ps1  # PSScriptAnalyzer
```

CI ([`.github/workflows/ci.yml`](../.github/workflows/ci.yml)) runs on pull requests and on pushes to `main`. No automated test prints for real, triggers the cutter or accesses the network. A `vX.Y.Z` tag publishes the release through CI ([`release.yml`](../.github/workflows/release.yml)). Validation records per version: [2.0.3](VALIDATION_2.0.3.md), [2.1.0](VALIDATION_2.1.0.md), [2.2.0](VALIDATION_2.2.0.md), [2.3.0](VALIDATION_2.3.0.md), [2.4.0](VALIDATION_2.4.0.md) (in Portuguese).

---

## Documentation

- [`docs/ARCHITECTURE.md`](ARCHITECTURE.md) — layers, responsibilities and evolution
- [`docs/adr/`](adr/0001-validacao-de-dominio-e-controller-modular.md) — architecture decisions
- [`docs/SECURITY.md`](SECURITY.md) — consent, network, printing and privacy
- [`docs/HOMOLOGACAO.md`](HOMOLOGACAO.md) — real hardware validation plan
- [`docs/ROADMAP.md`](ROADMAP.md) — delivered and planned
- [`CHANGELOG.md`](../CHANGELOG.md) — version history
- [`REPORT.md`](../REPORT.md) and [`HANDOFF.md`](../HANDOFF.md) — current status and next steps

The documents above are in Portuguese.

---

## Troubleshooting

| Symptom | Likely cause | What to do |
| :--- | :--- | :--- |
| `Erro: jq é obrigatório` | `jq` is not installed | Install it with your distribution's command |
| USB monitor does not open another window | No graphical session or terminal not installed | Use `--usb-monitor --foreground` or pick `--usb-terminal` |
| `Recusado: --print-test exige --yes-print` | Protection against accidental printing | Add `--yes-print` if printing is intended |
| SMART or logs `INCONCLUSIVO` | Missing permission or `smartmontools` | Install the tool; run with authorized permissions only if needed |
| `A seleção interativa requer terminal` | Running without a TTY (automation) | Use `--tests` or `--all` |

Program messages are in Portuguese; they are quoted here as printed.

---

## Development

Read [`CONTRIBUTING.md`](../CONTRIBUTING.md). In short: a new input rule starts with a test in `tests/unit-validation-linux.sh` (or `tests/windows/Validation.Tests.ps1`); keep Linux and Windows in contract parity; preserve the IDs in `config/tests.json` and `schemaVersion` 2.0; use Conventional Commits. Instructions for AI agents are in [`AGENTS.md`](../AGENTS.md).

Do not post serial numbers, customer data, sensitive logs or credentials in issues and PRs. Vulnerabilities: [`SECURITY.md`](../SECURITY.md).

---

## Contributors and origin

A personal project by **Luís Fernando Gazola** ([luisgazola](https://github.com/luisgazola)), derived from FieldServiceToolkit and part of the Excelsior Soluções em Tecnologia ecosystem of initiatives. Maintainers in [`MAINTAINERS.md`](../MAINTAINERS.md); ownership and dependencies in [`NOTICE.md`](../NOTICE.md). Code of conduct in [`CODE_OF_CONDUCT.md`](../CODE_OF_CONDUCT.md).

## License

Code under the [MIT license](../LICENSE). Results support diagnosis and do not replace physical validation, official manufacturer tools or hardware certification.

---

<p align="center">
  <em>Measure, record and explain what was checked — and leave the decision with whoever is in the field.</em>
</p>
