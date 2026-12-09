#!/usr/bin/env bash
# RETO OPCIONAL · Calcula el plan de aws-opcional SIN cuenta de AWS.
# Uso (desde la carpeta aws-opcional):
#   bash sin-cuenta/plan-sin-cuenta.sh tu-usuario-de-github [desarrollo|pruebas]
set -euo pipefail

RESPONSABLE="${1:-tu-usuario}"
ENTORNO="${2:-pruebas}"
CARPETA="$(cd "$(dirname "$0")/.." && pwd)"
OVERRIDE="$CARPETA/zz_sin_cuenta_override.tf"

cd "$CARPETA"

# Si alguien tiene llaves reales en la terminal, no las usamos por accidente
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE

# El override se borra siempre al salir, aunque el plan falle
trap 'rm -f "$OVERRIDE"' EXIT
cp sin-cuenta/proveedor_sin_cuenta.tf.ejemplo "$OVERRIDE"

echo "==> terraform init"
terraform init -input=false -no-color > /dev/null

echo "==> terraform plan (simulado: -refresh=false, llaves falsas)"
# -refresh=false: no intenta leer en AWS el estado real de los recursos
terraform plan -input=false -no-color -refresh=false \
  -var "responsable=${RESPONSABLE}" -var "entorno=${ENTORNO}" | tee plan-sin-cuenta.txt

echo
echo "Plan guardado en plan-sin-cuenta.txt. Busca la línea 'Plan: 23 to add' y cuenta: ¿cuántos son reglas de red y cuántos son servidores?"
echo "Recuerda: esto es una simulación. Nada se creó en AWS."
