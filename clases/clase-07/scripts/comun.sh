# Clase 7 · funciones compartidas por los scripts (no se ejecuta solo: los otros scripts lo cargan)

# En Git Bash (Windows) evita que las rutas que empiezan por / se conviertan en rutas de Windows
export MSYS_NO_PATHCONV=1

CLASE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LAB="$CLASE/laboratorio"
URL="${URL:-http://localhost:8080}"
IMAGEN="villa-nube:clase-07"

ok()    { printf '  ✔ %s\n' "$1"; }
mal()   { printf '  ✘ %s\n' "$1"; }
titulo(){ printf '\n== %s ==\n' "$1"; }

# Una "sonda": un contenedor desechable que se conecta a UNA red y prueba si llega a un destino.
# Responde una de cuatro cosas:
#   CONECTA        resolvió el nombre y alguien atendió en esa puerta
#   RECHAZA        resolvió, llegó, pero nadie escucha en esa puerta (connection refused)
#   SIN RESPUESTA  resolvió, pero nadie contestó a tiempo (algo en el camino descarta los paquetes)
#   NO RESUELVE    el nombre no existe para quien pregunta (DNS)
SONDA='
import socket, sys
h, p = sys.argv[1], int(sys.argv[2])
try:
    socket.getaddrinfo(h, p)
except socket.gaierror:
    print("NO RESUELVE"); sys.exit()
try:
    socket.create_connection((h, p), 3).close(); print("CONECTA")
except ConnectionRefusedError:
    print("RECHAZA")
except OSError:
    print("SIN RESPUESTA")
'

# sonda_en_red RED DESTINO PUERTO
sonda_en_red() {
  docker run --rm --network "$1" "$IMAGEN" python -c "$SONDA" "$2" "$3" 2>/dev/null || echo "ERROR (¿existe la red $1?)"
}

# sonda_local PUERTO  → prueba desde TU computador (localhost)
sonda_local() {
  if timeout 3 bash -c "echo > /dev/tcp/127.0.0.1/$1" 2>/dev/null; then echo "CONECTA"; else echo "NO CONECTA"; fi
}

# codigo URL [opciones de curl]  → solo el código HTTP
codigo() { curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$@"; }

# esperar_listo  → espera hasta 90 s a que la API responda /listo a través del borde
esperar_listo() {
  for _ in $(seq 1 90); do
    [ "$(codigo "$URL/listo")" = "200" ] && return 0
    sleep 1
  done
  return 1
}
