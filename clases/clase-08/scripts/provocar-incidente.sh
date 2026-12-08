#!/usr/bin/env bash
# Clase 8 · Provoca un incidente CONTROLADO para practicar (y lo deshace).
# Uso:
#   bash scripts/provocar-incidente.sh lenta        # (no leas este archivo antes del ejercicio:
#   bash scripts/provocar-incidente.sh base-datos   #  en la vida real nadie te dice qué falló)
#   bash scripts/provocar-incidente.sh copia
#   bash scripts/provocar-incidente.sh ninguno      # todo vuelve a como dice compose.yaml
source "$(dirname "$0")/comun.sh"
cd "$LAB"
case "${1:-}" in
  lenta)
    docker compose -f compose.yaml -f incidentes/lenta.yaml up -d --no-deps api-2 2>&1 | grep -v -i 'warn' | tail -2
    echo "Incidente «lenta» provocado. No te digo qué ni dónde: eso lo descubres con el runbook." ;;
  base-datos)
    docker compose stop base-datos 2>&1 | tail -1
    echo "Incidente «base-datos» provocado. No te digo qué ni dónde: eso lo descubres con el runbook." ;;
  copia)
    docker compose stop api-1 2>&1 | tail -1
    echo "Incidente «copia» provocado. No te digo qué ni dónde: eso lo descubres con el runbook." ;;
  ninguno)
    docker compose up -d --wait 2>&1 | grep -E 'Recreated|Started|Healthy' | grep -E 'api|base' | tail -4
    echo "Sin incidentes: el laboratorio quedó como dice compose.yaml."
    echo "Fíjate: el arreglo se hizo volviendo al archivo, no a mano dentro de un contenedor." ;;
  *)
    echo "Uso: bash scripts/provocar-incidente.sh lenta|base-datos|copia|ninguno"; exit 1 ;;
esac
echo "Ahora genera tráfico (bash scripts/trafico.sh 90) y observa: bash scripts/alertas.sh y bash scripts/metricas.sh"
