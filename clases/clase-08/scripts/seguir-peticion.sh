#!/usr/bin/env bash
# Clase 8 · Sigue UNA petición por todas las piezas, usando su identificador (request_id).
# Uso:
#   bash scripts/seguir-peticion.sh            # radica una solicitud nueva y la sigue
#   bash scripts/seguir-peticion.sh ID         # sigue una petición que ya ocurrió (el X-Request-ID)
source "$(dirname "$0")/comun.sh"
cd "$LAB"

ID="${1:-}"
if [ -z "$ID" ]; then
  ID="prueba-$(date +%H%M%S)-$RANDOM"
  titulo "1 · Radico una solicitud y le pongo nombre a la petición: $ID"
  curl -s -D /tmp/c8_cab -o /tmp/c8_cuerpo --max-time 15 -X POST "$URL/solicitudes" \
    -H "Content-Type: application/json" -H "X-Request-ID: $ID" \
    -d "{\"ciudadano\":\"Ciudadana de prueba\",\"tipo\":\"certificado_residencia\",\"fecha_documento\":\"$(date +%F)\"}"
  echo "  Respuesta: $(head -1 /tmp/c8_cab | tr -d '\r')"
  grep -i '^x-' /tmp/c8_cab | tr -d '\r' | sed 's/^/  /'
  sleep 1
fi

titulo "2 · Todo lo que se escribió sobre la petición $ID"
docker compose logs --no-log-prefix --since 30m balanceador api-1 api-2 2>/dev/null | py registros.py "request_id=$ID"
echo
echo "Léelo de arriba abajo: la API guardó la solicitud, respondió, y el balanceador anotó qué copia atendió."
echo "La diferencia entre el tiempo del balanceador y el de la API es lo que tardó la red entre ellos."
