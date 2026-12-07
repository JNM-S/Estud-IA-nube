#!/usr/bin/env bash
# Clase 7 · ¿Qué puertos de los contenedores están publicados en tu computador?
# Uso: bash scripts/que-esta-expuesto.sh
echo "Contenedor                          Puertos publicados"
docker ps --format '{{.Names}}\t{{.Ports}}' | while IFS=$'\t' read -r nombre puertos; do
  publicados=$(echo "$puertos" | tr ',' '\n' | grep -- '->' | sed 's/^ *//' | grep -v '^\[::\]' | tr '\n' ' ')
  printf '%-35s %s\n' "$nombre" "${publicados:-(ninguno)}"
done
echo
echo "0.0.0.0:PUERTO quiere decir: cualquiera que alcance tu computador por la red (wifi, oficina) puede entrar."
echo "127.0.0.1:PUERTO quiere decir: solo desde tu propio computador."
