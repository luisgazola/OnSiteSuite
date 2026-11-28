#!/usr/bin/env bash
# Constantes de domínio compartilhadas pelas camadas Linux.
# shellcheck disable=SC2034 # usadas por outros módulos carregados no Bootstrap
ONS_COMPANY_NAME='Excelsior Soluções em Tecnologia'
ONS_DEVELOPER_NAME='Luís Gazola'
ONS_NOT_IDENTIFIED='Não identificado'
ONS_DEFAULT_TESTS='system,cpu,memory,storage,battery,network,usb,printer,drivers,security'
ONS_STATUSES=(OK ATENCAO FALHA INCONCLUSIVO NAO_SUPORTADO)

# Carimbo de data/hora UTC no formato ISO 8601 usado em todo o contrato JSON.
ons_utc_now() { date -u +%Y-%m-%dT%H:%M:%SZ; }

ons_read_version() { tr -d '\r\n' < "$1/VERSION"; }
