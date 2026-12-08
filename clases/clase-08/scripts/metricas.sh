#!/usr/bin/env bash
# Clase 8 · Las cuatro cifras de Villa Nube según Prometheus: en total y por copia.
# Uso: bash scripts/metricas.sh
# Lo mismo, con gráficas: http://localhost:9090 → pestaña Query → pega una consulta de la guía.
source "$(dirname "$0")/comun.sh"
py metricas.py || echo "  No pude hablar con Prometheus. ¿Está encendido? docker compose ps prometheus"
