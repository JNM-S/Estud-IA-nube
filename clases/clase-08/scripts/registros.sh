#!/usr/bin/env bash
# Clase 8 · Busca en los registros de Villa Nube (los de los últimos 10 minutos).
# Uso:
#   bash scripts/registros.sh                       # las últimas 40 líneas de todo
#   bash scripts/registros.sh "estado>=500"         # solo errores del sistema
#   bash scripts/registros.sh instancia=api-2       # solo lo que escribió api-2
#   bash scripts/registros.sh evento=peticion "duracion_ms>=1000"   # peticiones lentas
#   bash scripts/registros.sh nivel=ERROR
#   bash scripts/registros.sh --martes "estado>=500"   # en los registros del incidente del martes (ejercicio 5)
#   bash scripts/registros.sh --martes "estado>=500" --primeras 3     # las 3 más antiguas: el PRIMER error
source "$(dirname "$0")/comun.sh"
if [ "${1:-}" = "--martes" ]; then
  shift
  M="$CLASE/ejercicios/incidente-del-martes"
  cat "$M/balanceador.log" "$M/api-1.log" "$M/api-2.log" | py registros.py "$@"
  exit
fi
cd "$LAB"
docker compose logs --no-log-prefix --since "${DESDE:-10m}" balanceador api-1 api-2 2>/dev/null | py registros.py "$@"
