#!/usr/bin/env bash
# Clase 8 · ¿Qué alertas están sonando?
# Uso: bash scripts/alertas.sh
# Lo mismo, en el navegador: http://localhost:9090/alerts
source "$(dirname "$0")/comun.sh"
py alertas.py "$@" || { [ "${1:-}" = "--esperar" ] && exit 1; echo "  No pude hablar con Prometheus. ¿Está encendido? docker compose ps prometheus"; }
