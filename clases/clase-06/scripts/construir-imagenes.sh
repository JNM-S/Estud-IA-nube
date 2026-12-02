#!/usr/bin/env bash
# Clase 6 · Construye las versiones de Villa Nube DENTRO de minikube
# Uso, desde la carpeta clases/clase-06:
#   bash scripts/construir-imagenes.sh          (1.0.0, 1.1.0 y 1.2.0)
#   bash scripts/construir-imagenes.sh --todas  (además 2.0.0, para el reto de datos)
#
# ¿Por qué dentro de minikube? El clúster tiene su propio motor de contenedores: no ve las
# imágenes de tu Docker Desktop. "minikube image build" construye directamente donde
# Kubernetes las busca.
#
# Cada versión se arma en una copia de villa-nube/ (carpeta .imagenes/, no se sube a GitHub)
# con su APP_VERSION y su ESCENARIO escritos en el Dockerfile. Así funciona igual con
# cualquier motor que use tu minikube (Docker o containerd).
# La primera imagen tarda 1 o 2 minutos (descarga Python); las demás, menos.
set -e
cd "$(dirname "$0")/.."

versiones="1.0.0:estable 1.1.0:falta-config 1.2.0:error-oculto"
[ "${1:-}" = "--todas" ] && versiones="$versiones 2.0.0:migracion"

for par in $versiones; do
  version="${par%%:*}"; escenario="${par##*:}"
  carpeta=".imagenes/villa-nube-$version"
  rm -rf "$carpeta" && mkdir -p "$carpeta"
  cp -r villa-nube/app villa-nube/Dockerfile villa-nube/.dockerignore "$carpeta/"
  sed -i.bak -e "s/^ARG APP_VERSION=.*/ARG APP_VERSION=$version/" \
             -e "s/^ARG ESCENARIO=.*/ARG ESCENARIO=$escenario/" "$carpeta/Dockerfile"
  rm -f "$carpeta/Dockerfile.bak"
  echo "→ villa-nube:$version  ($escenario)"
  minikube image build -t "villa-nube:$version" "$carpeta"
done

echo
echo "Imágenes de Villa Nube en minikube:"
minikube image ls | grep "villa-nube:" | sort
