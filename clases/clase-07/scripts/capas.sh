#!/usr/bin/env bash
# Clase 7 · El mismo balanceador por dos puertas: capa 7 (8080) y capa 4 (9000).
# Las peticiones salen de un contenedor en la zona de aplicación (desde tu computador no se ven).
# Uso (con el laboratorio encendido): bash scripts/capas.sh
source "$(dirname "$0")/comun.sh"

PEDIR='
import sys, urllib.request, urllib.error
url = sys.argv[1]
try:
    r = urllib.request.urlopen(url, timeout=5); cod = r.status; cab = r.headers; cuerpo = r.read().decode()
except urllib.error.HTTPError as e:
    cod = e.code; cab = e.headers; cuerpo = e.read().decode()
capa = cab.get("X-Balanceador") or "-"; atendio = cab.get("X-Atendido-Por") or "-"
print(f"{cod}|{capa}|{atendio}|{cuerpo.strip()[:60]}")
'
APP="villa-nube-red_aplicacion"

fila() { # RUTA
  for puerto in 8080 9000; do
    r=$(docker run --rm --network "$APP" "$IMAGEN" python -c "$PEDIR" "http://balanceador:$puerto$1" 2>/dev/null)
    IFS='|' read -r cod capa atendio cuerpo <<< "$r"
    printf '  %-22s %-6s %-5s %-9s %-20s %s\n' "$1" "$puerto" "$cod" "$capa" "$atendio" "$cuerpo"
  done
  echo
}

titulo "Mismas rutas, dos puertas"
printf '  %-22s %-6s %-5s %-9s %-20s %s\n' "Ruta" "Puerta" "Cód." "Capa" "X-Atendido-Por" "Respuesta"
fila "/salud"
fila "/balanceador/salud"
fila "/interno/reportes"
echo "Capa 7 (8080) lee la ruta: contesta él mismo /balanceador/salud, niega /interno y agrega cabeceras."
echo "Capa 4 (9000) no lee nada: todo pasa a la API, que no conoce esas rutas (404) y no hay cabeceras nuevas."
