#!/usr/bin/env bash
# Clase 6 · Reto · Un despliegue que se revierte solo
# Es lo que haría un pipeline de entrega continua (CD) después de la Clase 4:
#   1. anota la versión activa (para saber a dónde volver)
#   2. actualiza la imagen y espera a que la actualización termine
#   3. corre la prueba de humo de la Clase 3 (la operación real del usuario)
#   4. si 2 o 3 fallan → rollout undo y vuelve a probar
#
# Uso, desde la carpeta clases/clase-06 (con minikube service villa-nube --url abierto):
#   URL=http://127.0.0.1:PUERTO bash scripts/desplegar-con-reversion.sh 1.2.0
#
# Pregunta para la Mesa del arquitecto: ¿qué señales usa este script para decidir?
# ¿Le darías este poder a un agente de IA? ¿Con qué límites?

VERSION_NUEVA="${1:?Indica la versión, por ejemplo: 1.2.0}"
URL="${URL:?Falta URL=http://... (minikube service villa-nube --url)}"
DEPLOY="villa-nube"
cd "$(dirname "$0")/.."

anterior=$(kubectl get deployment "$DEPLOY" -o jsonpath='{.spec.template.spec.containers[0].image}')
echo "1 · Versión activa antes del cambio: $anterior"

echo "2 · Actualizando a villa-nube:$VERSION_NUEVA"
kubectl set image deployment/"$DEPLOY" api="villa-nube:$VERSION_NUEVA"
kubectl annotate deployment/"$DEPLOY" kubernetes.io/change-cause="$VERSION_NUEVA · desplegar-con-reversion.sh" --overwrite >/dev/null

motivo=""
if ! kubectl rollout status deployment/"$DEPLOY" --timeout=75s; then
  motivo="la actualización no terminó: los pods nuevos no quedaron listos (readiness)"
else
  echo "3 · Prueba de humo contra $URL"
  if ! bash villa-nube/scripts/verificar.sh >/tmp/humo.txt 2>&1; then
    cat /tmp/humo.txt
    motivo="la prueba de humo falló: la operación del usuario no funciona"
  else
    tail -1 /tmp/humo.txt
  fi
fi

if [ -n "$motivo" ]; then
  echo
  echo "✘ DETENER: $motivo"
  echo "4 · Revirtiendo a $anterior"
  kubectl rollout undo deployment/"$DEPLOY"
  kubectl rollout status deployment/"$DEPLOY" --timeout=90s
  echo "  Comprobando la versión recuperada:"
  bash villa-nube/scripts/verificar.sh | tail -1
  echo "  Imagen activa: $(kubectl get deployment "$DEPLOY" -o jsonpath='{.spec.template.spec.containers[0].image}')"
  exit 1
fi

echo
echo "✔ CONTINUAR: villa-nube:$VERSION_NUEVA quedó activa y pasó la prueba de humo"
