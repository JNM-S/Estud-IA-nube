#!/usr/bin/env bash
# Clase 6 · Observa quién atiende a los usuarios mientras actualizas
# Hace una petición cada medio segundo y muestra el código HTTP y la VERSIÓN que respondió.
#
# Uso, desde la carpeta clases/clase-06 (deja minikube service ... --url abierto en otra terminal):
#   bash scripts/observar.sh http://127.0.0.1:PUERTO              mira /salud hasta que presiones Ctrl+C
#   bash scripts/observar.sh http://127.0.0.1:PUERTO --radicar    radica solicitudes (la operación del usuario)
#   bash scripts/observar.sh http://127.0.0.1:PUERTO --radicar 40 hace 40 peticiones y muestra un resumen
#
# También sirve URL=http://... bash scripts/observar.sh

URL="${URL:-}"
MODO="salud"; VECES=0
for arg in "$@"; do
  case "$arg" in
    http*) URL="$arg" ;;
    --radicar) MODO="radicar" ;;
    [0-9]*) VECES="$arg" ;;
  esac
done
if [ -z "$URL" ]; then
  echo "Falta la URL. En otra terminal escribe:  minikube service villa-nube --url"
  echo "y copia la dirección:  bash scripts/observar.sh http://127.0.0.1:PUERTO"
  exit 1
fi

resumen=$(mktemp)
trap 'mostrar_resumen; rm -f "$resumen"; exit 0' INT

mostrar_resumen() {
  [ -s "$resumen" ] || return
  echo
  echo "Resumen (código · versión · cuántas):"
  sort "$resumen" | uniq -c | awk '{printf "  %s · %s · %s\n", $2, $3, $1}'
}

echo "Observando $URL ($MODO) · Ctrl+C para terminar"
i=0
while :; do
  i=$((i+1))
  if [ "$MODO" = "radicar" ]; then
    salida=$(curl -s -m 3 -o /dev/null -D - -w "CODIGO:%{http_code}" -X POST "$URL/solicitudes" \
      -H "Content-Type: application/json" \
      -d "{\"ciudadano\":\"Persona de prueba\",\"fecha_documento\":\"$(date +%F)\"}")
  else
    salida=$(curl -s -m 3 -o /dev/null -D - -w "CODIGO:%{http_code}" "$URL/salud")
  fi
  codigo=$(echo "$salida" | sed -n 's/.*CODIGO:\([0-9]*\).*/\1/p')
  version=$(echo "$salida" | tr -d '\r' | sed -n 's/^[Xx]-[Vv]ersion: *//p')
  [ -z "$version" ] && version="-"
  [ "$codigo" = "000" ] && codigo="sin-respuesta"
  marca="✔"; case "$codigo" in 2*) ;; *) marca="✘" ;; esac
  printf "%s %s  %-14s versión %s\n" "$(date +%H:%M:%S)" "$marca" "$codigo" "$version"
  echo "$codigo $version" >> "$resumen"
  if [ "$VECES" -gt 0 ] && [ "$i" -ge "$VECES" ]; then mostrar_resumen; rm -f "$resumen"; exit 0; fi
  sleep 0.5
done
