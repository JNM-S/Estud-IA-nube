#!/usr/bin/env bash
# Clase 8 · Ensayo de la parte OPCIONAL de trazas (OpenTelemetry → Tempo → Grafana).
# Uso: bash scripts/ensayo-trazas.sh
set -uo pipefail
source "$(dirname "$0")/comun.sh"
S="$CLASE/scripts"; SALIDAS="$CLASE/ejercicios/salidas"; mkdir -p "$SALIDAS"
errores=0
guardar() { { echo "# $2"; echo "# Ensayo real del laboratorio · $(date -u '+%Y-%m-%d %H:%M UTC')"; echo; cat; } > "$SALIDAS/$1"; echo "  → $1"; }
revisar() { if eval "$2"; then ok "$1"; else mal "$1"; errores=$((errores+1)); fi; }
cd "$LAB"
docker compose -f compose.yaml -f trazas.yaml down -v >/dev/null 2>&1

titulo "1 · Encender con trazas"
docker compose -f compose.yaml -f trazas.yaml up -d --build --wait --quiet-pull 2>&1 | tail -3
revisar "la API responde /listo" "esperar_listo"
for _ in $(seq 1 60); do [ "$(codigo http://localhost:3000/api/health)" = 200 ] && break; sleep 2; done
revisar "Grafana responde en 127.0.0.1:3000" "[ \"\$(codigo http://localhost:3000/api/health)\" = 200 ]"
sleep 15   # el colector y Tempo terminan de arrancar después de Grafana

titulo "2 · Una traza normal"
bash "$S/ver-traza.sh" 2>&1 | tee /tmp/c8_traza_normal | guardar 20-traza-normal.txt "bash scripts/ver-traza.sh  (normal)"
revisar "la traza tiene el tramo guardar_solicitud" "grep -q guardar_solicitud /tmp/c8_traza_normal"
revisar "la traza muestra la consulta a PostgreSQL" "grep -qiE 'INSERT|tramites|postgres' /tmp/c8_traza_normal"

titulo "3 · Una traza en la copia lenta"
docker compose -f compose.yaml -f trazas.yaml -f incidentes/lenta.yaml up -d --no-deps --wait api-2 >/dev/null 2>&1
for i in 1 2 3 4; do
  bash "$S/ver-traza.sh" > /tmp/c8_traza_$i 2>&1
  grep -q 'api-2' /tmp/c8_traza_$i && break
done
cat /tmp/c8_traza_$i | tee /tmp/c8_traza_lenta | guardar 21-traza-lenta.txt "bash scripts/ver-traza.sh  (incidente lenta, atendió api-2)"
revisar "en api-2 el tramo guardar_solicitud dura más de 1 s" "grep -E 'guardar_solicitud +api-2 .* +1[0-9]{3}\.[0-9]ms' /tmp/c8_traza_lenta >/dev/null"

docker compose -f compose.yaml -f trazas.yaml down -v >/dev/null 2>&1
echo
if [ "$errores" -eq 0 ]; then echo "ENSAYO DE TRAZAS: todo se comportó como dice la guía."; else echo "ENSAYO DE TRAZAS CON $errores PROBLEMA(S)."; exit 1; fi
