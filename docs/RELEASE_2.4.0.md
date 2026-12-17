# OnSiteSuite 2.4.0 — Uso diário

A 2.4.0 deixa o atendimento mais rápido sem mudar o contrato do laudo (`schemaVersion` 2.0) nem os IDs de testes.
A lista completa está no [CHANGELOG](../CHANGELOG.md); a decisão está no [ADR 0004](adr/0004-uso-diario-perfis-preferencias-e-comparacao.md).

## Destaques

- **Perfis prontos:** `rapido`, `notebook`, `pdv`, `rede` e `entrega` — tecla `f` no menu ou `--profile` / `-TestProfile`.
- **Atendimento no menu:** tecla `d` para cliente, chamado, técnico e serial; o técnico pode ficar salvo como padrão.
- **Sintoma pelo menu:** o fluxo de troubleshooting pergunta o sintoma em vez de terminar `INCONCLUSIVO`.
- **Resumo do chamado:** `resumo-chamado.txt` e a tela final listam as pendências com a orientação de cada uma.
- **Antes/depois do reparo:** `--compare-with relatorio.json` / `-CompareWith` gera `comparacao.json` e um bloco no laudo.
- **Histórico:** `--history` / `-History` e `--open-last` / `-OpenLast`.
- **Pacote de campo:** o `.zip`/`.tar.gz` da release traz só o necessário para executar e um `LEIA-ME.txt`; testes, docs de desenvolvimento e arquivos de agentes ficam no repositório.

## Exemplo de atendimento

```bash
./onsite.sh --profile notebook --ticket CH-123 --client "Cliente"                 # antes do reparo
./onsite.sh --profile notebook --ticket CH-123 --compare-with Reports/.../relatorio.json   # depois
./onsite.sh --history
```

## Atualização

Não há migração: laudos anteriores continuam válidos e podem ser usados em `--compare-with`. As preferências locais
são opcionais e criadas só quando o técnico pede para salvar o nome no menu.

## Estado de homologação

Nenhum recurso foi homologado em hardware real nesta versão; o roteiro está em [HOMOLOGACAO.md](HOMOLOGACAO.md).
