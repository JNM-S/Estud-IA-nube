#!/usr/bin/env bash
# Clase 7 · Sigue el recorrido de una petición por las cuatro capas.
# Uso (con el laboratorio encendido): bash scripts/recorrido.sh
source "$(dirname "$0")/comun.sh"
cd "$LAB"

titulo "1 · Seis peticiones a $URL/salud: ¿quién las atendió?"
printf '  %-4s %-7s %-8s %-22s %s\n' "#" "Código" "Copia" "X-Atendido-Por" "X-Version"
for i in 1 2 3 4 5 6; do
  cabeceras=$(curl -s -D - -o /tmp/c7_cuerpo --max-time 5 "$URL/salud")
  cod=$(echo "$cabeceras" | head -1 | awk '{print $2}')
  copia=$(sed -n 's/.*"pod":"\([^"]*\)".*/\1/p' /tmp/c7_cuerpo)
  atendio=$(echo "$cabeceras" | tr -d '\r' | sed -n 's/^[Xx]-[Aa]tendido-[Pp]or: //p')
  version=$(echo "$cabeceras" | tr -d '\r' | sed -n 's/^[Xx]-[Vv]ersion: //p')
  printf '  %-4s %-7s %-8s %-22s %s\n' "$i" "$cod" "$copia" "$atendio" "$version"
done

titulo "2 · Lo que anotó cada capa (últimas líneas de su registro)"
echo "-- borde (WAF) --"
docker compose logs --no-log-prefix --tail 200 borde 2>/dev/null | grep -E '"GET /salud' | tail -2 | cut -c1-220
echo "-- balanceador --"
docker compose logs --no-log-prefix --tail 50 balanceador 2>/dev/null | grep capa7 | tail -3
echo "-- api-1 --"
docker compose logs --no-log-prefix --tail 50 api-1 2>/dev/null | grep -E '"GET /salud' | tail -2 | cut -c1-160
echo "-- api-2 --"
docker compose logs --no-log-prefix --tail 50 api-2 2>/dev/null | grep -E '"GET /salud' | tail -2 | cut -c1-160

titulo "3 · ¿Y la base de datos?"
echo "  /salud no la toca. /listo sí: le pregunta «¿respondes?»"
echo "  $(curl -s --max-time 5 "$URL/listo")"
echo
echo "Fíjate en la columna «desde» del balanceador: no es tu computador, es el BORDE."
echo "Y la API ve al balanceador. Cada capa solo conoce a su vecina."
