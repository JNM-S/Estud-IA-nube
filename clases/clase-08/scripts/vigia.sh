#!/usr/bin/env bash
# Clase 8 · Vigía: una alerta APLICADA para tu proyecto, hecha con los registros JSON del borde.
# No necesita Prometheus: lee las líneas del borde del último minuto y decide si hay que avisar.
# Uso:
#   bash scripts/vigia.sh proyectos/mercado-raices.yaml                      # una revisión
#   bash scripts/vigia.sh proyectos/mercado-raices.yaml --ruta /productos    # solo una ruta
#   bash scripts/vigia.sh RUTA/A/TU/compose.observacion.yaml --max-errores 5 --max-p95-ms 2000
#   CADA=15 bash scripts/vigia.sh proyectos/bici-barrio.yaml                 # revisa cada 15 s (Ctrl+C para parar)
# Otros ajustes: --minutos 5  --min-peticiones 5   ·   SERVICIO=borde (el servicio que escribe el JSON)
source "$(dirname "$0")/comun.sh"
ARCHIVO="${1:?Uso: bash scripts/vigia.sh ARCHIVO_COMPOSE [--ruta /algo] [--max-errores 5] [--max-p95-ms 1000]}"; shift
[ -f "$ARCHIVO" ] || { echo "No encuentro $ARCHIVO"; exit 1; }
revisar() {
  echo "$(date '+%H:%M:%S') · vigía de $(basename "$ARCHIVO")"
  docker compose -f "$ARCHIVO" logs --no-log-prefix --since 15m "${SERVICIO:-borde}" 2>/dev/null | py vigia.py "$@"
}
if [ -n "${CADA:-}" ]; then
  while true; do revisar "$@"; echo; sleep "$CADA"; done
else
  revisar "$@"
fi
