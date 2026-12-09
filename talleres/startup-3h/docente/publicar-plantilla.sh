#!/usr/bin/env bash
# Publica talleres/startup-3h/plantilla como un repositorio PLANTILLA independiente en GitHub,
# para que cada equipo use el botón "Use this template" (Misión 0).
#
# Requisitos: git y GitHub CLI (gh) con sesión iniciada (gh auth login).
# Uso, desde la raíz del repositorio del curso:
#   bash talleres/startup-3h/docente/publicar-plantilla.sh [usuario/nombre-repo]
#
# Por defecto crea dlemusg/startup-3h-plantilla. Si cambias el nombre,
# actualiza la URL en la guía del estudiante (Misión 0, paso 4).

set -euo pipefail

DESTINO="${1:-dlemusg/startup-3h-plantilla}"
ORIGEN="$(cd "$(dirname "$0")/../plantilla" && pwd)"
TMP="$(mktemp -d)"

echo "Copiando la plantilla desde $ORIGEN"
cp -R "$ORIGEN"/. "$TMP"/
rm -rf "$TMP/api/node_modules" "$TMP/web/dist"

cd "$TMP"
git init -q -b main
git add .
git commit -q -m "Plantilla del taller Startup en 3 horas"

echo "Creando $DESTINO en GitHub"
gh repo create "$DESTINO" --public --source . --push \
  --description "Plantilla del taller Startup en 3 horas · Estud-IA (Vercel + Render + Supabase + GitHub Actions)"

echo "Marcándolo como plantilla (botón Use this template)"
gh api -X PATCH "repos/$DESTINO" -F is_template=true >/dev/null

echo "Listo: https://github.com/$DESTINO"
