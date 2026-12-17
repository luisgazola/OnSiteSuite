# AGENTS.md — OnSiteSuite

Complementa o `AGENTS.md` da raiz do workspace.

## Stack

- Linux: Bash 5.2+ e `jq` 1.7+ (`src/linux`). Windows: PowerShell 7.4.6 (`src/windows`).
- Arquitetura MVC + Service Layer: `Controllers`, `Views`, `Services`, `Domain`, `Adapters`, `App/Bootstrap` (ver `docs/ARCHITECTURE.md`).

## Comandos

```bash
bash tests/run-linux.sh              # suíte Linux completa (sem rede, impressão ou hardware real)
bash tests/unit-validation-linux.sh  # regras de validação
bash tests/controller-linux.sh       # parsing e combinação de opções
bash tests/view-linux.sh             # menu e assistente de impressão
bash tests/daily-use-linux.sh        # perfis, preferências, resumo, histórico e comparação
bash tests/package-linux.sh          # pacote de campo (exige zip/unzip)
bash scripts/package.sh dist/        # gera o pacote de campo localmente
bash tests/lint-linux.sh             # ShellCheck (exige shellcheck instalado)
```

```bash
pwsh -NoProfile -File tests/run-windows.ps1   # Pester 6.2.0 (tests/windows) + lint opcional
pwsh -NoProfile -File tests/lint-windows.ps1  # PSScriptAnalyzer 1.25.0
```

## Regras do projeto

- Novas regras de entrada entram em `src/linux/Domain/Validation.sh` e `src/windows/Domain/Validation.ps1`, com teste em `tests/unit-validation-linux.sh` / `tests/windows/Validation.Tests.ps1` antes da implementação.
- Layout do laudo: `src/templates/report/` (compartilhado). Cmdlets só do Windows em testes Pester viram funções dublê, não `Mock`.
- PowerShell 7.6.6 (`app-shells/pwsh`, compilado no Gentoo) está instalado nesta máquina: rode `pwsh -NoProfile -File tests/run-windows.ps1` antes do push. Os testes usam dublês; a CI (`windows-2022`) continua sendo a verificação no Windows real do runner.
- Rede desta máquina: IPv6 até a PowerShell Gallery não completa; para `Find-PSResource`/`Install-PSResource`, use `DOTNET_SYSTEM_NET_DISABLEIPV6=1` no processo do `pwsh`.
- PowerShell: não reutilize o nome de um parâmetro tipado como variável local (nomes não diferenciam maiúsculas).
- Views devolvem escolhas por nameref (array associativo do chamador), sem variáveis globais.
- Evidência multilinha usa `$'\n'` ou `printf`, nunca `"\n"` entre aspas duplas.
- Adapters não imprimem menus; Views não coletam hardware; Services não leem stdin.
- Nunca imprimir de verdade nem acionar guilhotina em testes: use os mocks de `lp`/`kgx`.
- Preferências locais: testes que passam pelo `ConfigService` usam `ONS_CONFIG_HOME` temporário (o `run-linux.sh` já exporta um); nunca leia nem grave a configuração real de quem roda os testes.
- Perfis são dados (`config/profiles.json`): um perfil novo não exige código, mas os testes conferem que todo ID existe no catálogo.
- Releases: `scripts/release.sh X.Y.Z` cria a tag localmente; `--push` envia a tag e a CI (`release.yml`) publica. Só com pedido explícito.
- Pacote de campo: `scripts/package.sh DIR` gera o `.zip`/`.tar.gz` da release a partir da lista `ONS_PACKAGE_PATHS` (só o necessário para executar) mais `scripts/package/LEIA-ME.txt`. Arquivo novo necessário em execução fora de `src/` ou `config/` precisa entrar nessa lista; `tests/package-linux.sh` roda o pacote extraído.
