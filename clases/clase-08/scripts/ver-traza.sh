#!/usr/bin/env bash
# Clase 8 · OPCIONAL · Radica una solicitud y dibuja su TRAZA: en qué paso se fue el tiempo.
# Requiere el laboratorio con trazas: docker compose -f compose.yaml -f trazas.yaml up -d --build
# Uso:
#   bash scripts/ver-traza.sh               # radica una solicitud nueva y muestra su traza
#   bash scripts/ver-traza.sh TRACE_ID      # muestra una traza que ya existe
# Lo mismo, con pantallas: http://localhost:3000 → Explore → Tempo → pega el TRACE_ID
source "$(dirname "$0")/comun.sh"
cd "$LAB"
GRAFANA="${GRAFANA:-http://localhost:3000}"
TID="${1:-}"
if [ -z "$TID" ]; then
  ID="traza-$(date +%H%M%S)-$RANDOM"
  echo "Radico una solicitud (request_id $ID)…"
  radicar -H "X-Request-ID: $ID" >/dev/null
  sleep 2
  TID=$(docker compose logs --no-log-prefix --since 5m api-1 api-2 2>/dev/null | grep "\"$ID\"" | grep -o '"trace_id": "[0-9a-f]*"' | head -1 | cut -d'"' -f4)
  if [ -z "$TID" ]; then
    echo "La API no escribió trace_id. ¿Encendiste el laboratorio con trazas.yaml?"; exit 1
  fi
fi
echo "trace_id: $TID"
for _ in $(seq 1 15); do   # Tempo tarda unos segundos en recibirla
  curl -s --max-time 5 "$GRAFANA/api/datasources/proxy/uid/tempo/api/traces/$TID" -o /tmp/c8_traza.json
  py tramos.py < /tmp/c8_traza.json > /tmp/c8_tramos.txt 2>/dev/null && { cat /tmp/c8_tramos.txt; exit 0; }
  sleep 2
done
echo "No encontré la traza en Tempo. Respuesta: $(head -c 300 /tmp/c8_traza.json)"
exit 1
