# NOTICE — OnSiteSuite

OnSiteSuite
Copyright (c) 2026 Luís Gazola (Luís Fernando Gazola).
Código distribuído sob a licença MIT: veja [LICENSE](LICENSE).

Projeto pessoal do autor, derivado do FieldServiceToolkit e parte do ecossistema de iniciativas da
Excelsior Soluções em Tecnologia. Os nomes "Excelsior" e "Excelsior Soluções em Tecnologia" que aparecem
na interface e nos relatórios identificam a autoria; a licença MIT cobre o código, não marcas.

## Dependências de execução

O OnSiteSuite não empacota bibliotecas de terceiros: usa programas já instalados no sistema.

| Componente | Uso | Licença | Fonte da licença |
| :--- | :--- | :--- | :--- |
| GNU Bash 5.2+ | Interpretador da linha Linux | GPL-3.0-or-later | Metadados do Portage (`app-shells/bash-5.3_p20-r1`) |
| jq 1.7+ | Montagem e leitura de JSON (Linux) | MIT (o pacote inclui partes sob ICU e CC-BY-3.0) | Metadados do Portage (`app-misc/jq-1.8.2`) |
| CUPS (`lp`, `lpstat`) | Opcional: filas e envio de impressão (Linux) | Apache-2.0 | Metadados do Portage (`net-print/cups-2.4.19`) |
| util-linux (`lsblk`, `script`) | Sondagem de discos; `script` usado nos testes | Várias (GPL-2.0+, LGPL-2.1+, BSD, entre outras) | Metadados do Portage (`sys-apps/util-linux-2.42.3`) |
| PowerShell 7 | Interpretador da linha Windows; `Add-Type` compila o adaptador WinSpool (C#) | MIT | Metadados do Portage (`app-shells/pwsh-7.6.6`) |
| smartmontools, journalctl, iproute2 e outros utilitários do sistema | Opcionais, conforme o teste | Não verificadas | — |

## Ferramentas de desenvolvimento

| Componente | Uso | Licença | Fonte da licença |
| :--- | :--- | :--- | :--- |
| ShellCheck 0.11.0 | Análise estática (`tests/lint-linux.sh`) | GPL-3.0-or-later | Metadados do Portage (`dev-util/shellcheck-bin-0.11.0`) |
| PSScriptAnalyzer 1.25.0 | Análise estática do PowerShell (`tests/lint-windows.ps1`) | MIT | Arquivo `LICENSE` do módulo instalado (PowerShell Gallery) |
| Pester 6.2.0 | Testes do PowerShell (`tests/windows`) | Apache-2.0 (inclui DiffPlex, ver `ThirdPartyNotices.txt` do módulo) | Manifesto do módulo instalado (PowerShell Gallery) |
| GitHub Actions (`actions/checkout@v4.2.2`) | CI e release | Não verificada localmente | — |

As licenças foram lidas dos pacotes instalados no ambiente de desenvolvimento (Gentoo) em 28/11/2026;
versões em outras distribuições podem diferir. Este inventário não é parecer jurídico.
