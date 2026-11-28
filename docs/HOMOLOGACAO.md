# Roteiro de homologação em hardware real

Os testes automatizados do OnSiteSuite usam dublês: nenhum deles imprime, corta papel, conecta USB físico ou roda num
Windows de usuário. Este roteiro registra a validação em equipamento real, que é o que permite dizer que uma função foi
**homologada**. Enquanto um item não tiver registro aqui, ele continua "implementado, não homologado".

## Regras

- Só em equipamento com autorização do proprietário. Nada de dados de clientes nos registros.
- Registre a versão (`VERSION`), o commit (`git rev-parse --short HEAD`), o sistema e o modelo do equipamento.
- Guarde os laudos gerados fora do repositório; aqui entra só o resultado resumido.
- Um resultado diferente do esperado vira issue, com os passos para reproduzir.

## Ambientes

| Ambiente | Mínimo para homologar |
| :--- | :--- |
| Linux | Uma distribuição com systemd e outra sem (por exemplo Ubuntu LTS e Gentoo/OpenRC), Bash 5.2+ e jq 1.7+ |
| Windows | Windows 10 22H2 e Windows 11, PowerShell 7.4.6+, usuário sem privilégio administrativo |
| Impressoras | Uma impressora com driver (laser ou jato) e uma térmica ESC/POS com guilhotina |
| USB | Pendrive conhecido, hub USB e um dispositivo que permita desconectar fisicamente o cabo |

## Casos

| # | Caso | Passos | Resultado esperado |
| :--- | :--- | :--- | :--- |
| H1 | Identificação | `--info` / `-InfoOnly` | Marca, modelo e serial iguais à etiqueta; "Não identificado" quando o firmware não informa |
| H2 | Sondagens passivas | `--all` / `-All -NonInteractive` | Laudo JSON, TXT e HTML; nenhum teste `INCONCLUSIVO` por erro de execução |
| H3 | Rede online | `--tests network --online` com e sem cabo | `ATENCAO` sem conectividade; `OK` com conectividade |
| H4 | Monitor USB | Iniciar o monitor, remover e reconectar o pendrive 3 vezes, encerrar com `\q` | 3 desconexões, 3 reconexões e `usb-resumo.json` válido |
| H5 | Comparação USB | Repetir H4 com `--usb-baseline` apontando para o resumo anterior | `usb-comparacao.json` com delta coerente |
| H6 | Impressão com driver | `--print-test FILA --print-count 3 --yes-print` | 3 comprovantes numerados, legíveis, na ordem |
| H7 | ESC/POS sem corte | `--escpos-raw` na térmica, 1 comprovante | Texto legível, sem caracteres estranhos |
| H8 | Guilhotina | `--escpos-raw --cut-after-each --yes-cut`, 3 comprovantes | Um corte após cada comprovante; `--cut-mode partial` deixa a ponte |
| H9 | Recusas | `--print-test` sem `--yes-print`; corte sem `--yes-cut` | Nada impresso; mensagem de recusa |
| H10 | Checklist e troubleshooting | Menu interativo, checklist completo e `--symptom impressora` | Respostas no laudo; plano com 7 etapas |
| H11 | CMD (Windows) | `OnSiteSuite.cmd -UsbMonitor -UsbTerminal CMD` | Monitor abre numa janela do CMD e encerra com `\q` |

## Registro

| Data | Versão / commit | Ambiente | Casos | Resultado | Observações |
| :--- | :--- | :--- | :--- | :--- | :--- |
| — | — | — | — | Nenhuma homologação registrada até a 2.3.0 | — |
