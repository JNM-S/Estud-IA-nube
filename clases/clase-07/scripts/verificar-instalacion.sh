#!/usr/bin/env bash
# Clase 7 · ¿Está todo listo? Uso: bash scripts/verificar-instalacion.sh
source "$(dirname "$0")/comun.sh"
fallas=0

echo "Revisando lo que necesitas para la Clase 7"
if docker version >/dev/null 2>&1; then ok "Docker responde"; else mal "Docker no responde: abre Docker Desktop"; fallas=$((fallas+1)); fi
if docker compose version >/dev/null 2>&1; then ok "Docker Compose: $(docker compose version --short)"; else mal "Falta Docker Compose v2"; fallas=$((fallas+1)); fi
if command -v curl >/dev/null; then ok "curl instalado"; else mal "Falta curl (usa Git Bash en Windows)"; fallas=$((fallas+1)); fi
if [ "$(sonda_local 8080)" = "CONECTA" ]; then
  mal "El puerto 8080 está ocupado. ¿Quedó encendido el laboratorio de otra clase? (docker ps)"; fallas=$((fallas+1))
else
  ok "El puerto 8080 está libre"
fi

if [ "$fallas" -eq 0 ]; then
  echo; echo "Todo listo para la Clase 7."
  echo "Siguiente paso: cd laboratorio && docker compose pull && docker compose build"
else
  echo; echo "Hay $fallas cosa(s) por resolver. Revisa la tabla «Si algo falla» de la guía."
  exit 1
fi
