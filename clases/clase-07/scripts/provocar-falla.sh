#!/usr/bin/env bash
# Clase 7 · Cambia la configuración de las dos copias de la API para provocar una falla.
# Uso: bash scripts/provocar-falla.sh  a|b|c|ninguna
#   (las letras no dicen cuál es cuál: primero predice, después diagnostica)
source "$(dirname "$0")/comun.sh"
cd "$LAB"

case "${1:-}" in
  a) extra="-f fallas/dns.yaml" ;;
  b) extra="-f fallas/puerta.yaml" ;;
  c) extra="-f fallas/permiso.yaml" ;;
  ninguna) extra="" ;;
  *) echo "Uso: bash scripts/provocar-falla.sh a|b|c|ninguna"; exit 1 ;;
esac

echo "Aplicando la configuración «${1}» a api-1 y api-2…"
# shellcheck disable=SC2086
docker compose -f compose.yaml $extra up -d --no-build --wait api-1 api-2 >/dev/null 2>&1
# Espera a que las copias nuevas respondan antes de mirar
for _ in $(seq 1 40); do [ "$(codigo "$URL/salud")" = "200" ] && break; sleep 1; done
sleep 3
echo
echo "Lo que ve un ciudadano:"
echo "  GET /salud  → $(codigo "$URL/salud")"
respuesta=$(curl -s --max-time 5 -w ' %{http_code}' "$URL/listo")
echo "  GET /listo  → ${respuesta##* }   ${respuesta% *}"
echo
echo "Ahora: ¿qué crees que pasa? Escríbelo ANTES de correr  bash scripts/tres-preguntas.sh"
