#!/usr/bin/env bash
# Clase 7 · ¿Quién llega a quién? Prueba las fronteras de red del laboratorio.
# Uso:
#   bash scripts/probar-fronteras.sh            # el laboratorio seguro (compose.yaml)
#   bash scripts/probar-fronteras.sh inseguro   # el de afán (compose.inseguro.yaml)
source "$(dirname "$0")/comun.sh"
MODO="${1:-seguro}"
pasan=0; fallan=0

fila() { # DESDE HACIA ESPERADO RESULTADO
  local marca="✔"
  if [ "$3" = "$4" ]; then pasan=$((pasan+1)); else marca="✘"; fallan=$((fallan+1)); fi
  printf '  %s  %-22s %-24s esperado: %-12s obtenido: %s\n' "$marca" "$1" "$2" "$3" "$4"
}

if [ "$MODO" = "inseguro" ]; then
  RED="villa-nube-inseguro_default"
  titulo "Fronteras del laboratorio DE AFÁN (una sola red, varios puertos publicados)"
  echo "  Aquí «esperado» es lo que pasa, no lo que debería pasar."
  fila "tu computador"   "localhost:8080 (balanc.)" "CONECTA" "$(sonda_local 8080)"
  fila "tu computador"   "localhost:9000 (capa 4)"  "CONECTA" "$(sonda_local 9000)"
  fila "tu computador"   "localhost:8081 (api-1)"   "CONECTA" "$(sonda_local 8081)"
  fila "tu computador"   "localhost:5432 (base)"    "CONECTA" "$(sonda_local 5432)"
  fila "cualquier conten." "base-datos:5432"        "CONECTA" "$(sonda_en_red "$RED" base-datos 5432)"
  echo
  echo "  Todo conecta con todo. Funciona… y por eso nadie lo nota."
  exit 0
fi

PUB="villa-nube-red_publica"; APP="villa-nube-red_aplicacion"; DAT="villa-nube-red_datos"
titulo "Fronteras del laboratorio seguro"
echo "  Lo que DEBE pasar (comunicación necesaria):"
fila "tu computador"     "localhost:8080 (borde)"  "CONECTA"     "$(sonda_local 8080)"
fila "zona pública"      "borde:8080"              "CONECTA"     "$(sonda_en_red $PUB borde 8080)"
fila "zona aplicación"   "balanceador:8080"        "CONECTA"     "$(sonda_en_red $APP balanceador 8080)"
fila "zona aplicación"   "api-1:8080"              "CONECTA"     "$(sonda_en_red $APP api-1 8080)"
fila "zona datos"        "base-datos:5432"         "CONECTA"     "$(sonda_en_red $DAT base-datos 5432)"
echo
echo "  Lo que NO debe pasar (restricciones):"
fila "tu computador"     "localhost:5432 (base)"   "NO CONECTA"  "$(sonda_local 5432)"
fila "tu computador"     "localhost:8081 (api-1)"  "NO CONECTA"  "$(sonda_local 8081)"
fila "tu computador"     "localhost:9000 (capa 4)" "NO CONECTA"  "$(sonda_local 9000)"
fila "zona pública"      "balanceador:8080"        "NO RESUELVE" "$(sonda_en_red $PUB balanceador 8080)"
fila "zona pública"      "base-datos:5432"         "NO RESUELVE" "$(sonda_en_red $PUB base-datos 5432)"
fila "zona aplicación"   "base-datos:5432"         "NO RESUELVE" "$(sonda_en_red $APP base-datos 5432)"

echo
echo "  $pasan comprobaciones como se esperaba, $fallan distintas."
echo "  «NO RESUELVE»: para quien pregunta, ese nombre no existe. Es la forma más fuerte de «no»."
[ "$fallan" -eq 0 ]
