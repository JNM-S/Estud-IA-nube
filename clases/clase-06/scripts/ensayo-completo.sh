#!/usr/bin/env bash
# Clase 6 · Ensayo completo del laboratorio (para el profesor y para el pipeline)
# Recorre TODOS los momentos de la clase, comprueba que cada uno se comporte como dice la guía
# y guarda lo que muestra la terminal en ejercicios/salidas/. Esas salidas son las que lee
# quien no pudo instalar minikube.
#
# Uso, desde clases/clase-06, en Linux o Codespaces (en Windows o macOS pasa URL y URL_BG):
#   bash scripts/ensayo-completo.sh
# Tarda unos 12 minutos. Borra y vuelve a crear la base de datos del laboratorio.

set -u
cd "$(dirname "$0")/.."
SALIDAS=ejercicios/salidas
mkdir -p "$SALIDAS"
fallas=0
echo "# Resumen del ensayo completo · $(date -u +%Y-%m-%d)" > "$SALIDAS/resumen.txt"

# ---------- ayudas ----------
archivo=""
paso()     { archivo="$SALIDAS/$1.txt"; : > "$archivo"; echo; echo "=================== $1 · $2"; echo "# $2" >> "$archivo"; }
mostrar()  { echo "\$ $*" | tee -a "$archivo"; "$@" 2>&1 | tee -a "$archivo"; return "${PIPESTATUS[0]}"; }
nota()     { echo "# $*" | tee -a "$archivo"; }
comprobar(){ if eval "$1"; then echo "  ✔ $2" | tee -a "$SALIDAS/resumen.txt"; else echo "  ✘ $2" | tee -a "$SALIDAS/resumen.txt"; fallas=$((fallas+1)); fi; }
imagen()   { kubectl get deployment "${1:-villa-nube}" -o jsonpath='{.spec.template.spec.containers[0].image}'; }
listos()   { kubectl get deployment "${1:-villa-nube}" -o jsonpath='{.status.readyReplicas}'; }
reinicios(){ kubectl get pods -l app=villa-nube,track=estable -o jsonpath='{range .items[*]}{.status.containerStatuses[0].restartCount}{"\n"}{end}' | awk '{s+=$1} END {print s+0}'; }
cambiar()  { # versión, frase para el historial
  mostrar kubectl set image deployment/villa-nube api="villa-nube:$1"
  kubectl annotate deployment/villa-nube kubernetes.io/change-cause="$1 · $2" --overwrite >/dev/null
}
url_de()   { minikube service "$1" --url | head -1; }
esperar_listos() { for _ in $(seq 1 60); do [ "$(listos "$1")" = "$2" ] && return 0; sleep 3; done; return 1; }
humo()     { URL="$URL" bash villa-nube/scripts/verificar.sh; }

# ---------- 0 · preparar ----------
paso 00-instalacion "Verificación de la instalación"
kubectl wait node --all --for=condition=Ready --timeout=180s >/dev/null 2>&1
mostrar bash scripts/verificar-instalacion.sh
mostrar bash scripts/construir-imagenes.sh --todas
comprobar '[ "$(minikube image ls | grep -c "villa-nube:")" -ge 4 ]' "las 4 versiones de villa-nube están en minikube"
if [ "$fallas" -gt 0 ]; then echo "Sin imágenes no tiene sentido seguir: revisa scripts/construir-imagenes.sh"; exit 1; fi
kubectl delete -f ejercicios/canary/ -f ejercicios/blue-green/ --ignore-not-found >/dev/null 2>&1
kubectl delete -f k8s/ --ignore-not-found --wait=true >/dev/null 2>&1

# ---------- 1 · despliegue inicial ----------
paso 01-despliegue-inicial "Villa Nube 1.0.0 con 3 réplicas y su base de datos"
mostrar kubectl apply -f k8s/01-base-de-datos.yaml
mostrar kubectl rollout status deployment/villa-nube-db --timeout=240s
mostrar kubectl apply -f k8s/02-villa-nube.yaml
mostrar kubectl rollout status deployment/villa-nube --timeout=180s
mostrar kubectl get deployments,pods,services -o wide
URL="${URL:-$(url_de villa-nube)}"
nota "URL del servicio: $URL"
mostrar humo
comprobar '[ "$(listos)" = "3" ]' "3 réplicas listas de 1.0.0"
comprobar 'humo >/dev/null 2>&1' "la prueba de humo pasa con 1.0.0"

# ---------- 2 · autorreparación ----------
paso 02-autorreparacion "Borro un pod a mano y Kubernetes crea otro"
victima=$(kubectl get pods -l app=villa-nube -o jsonpath='{.items[0].metadata.name}')
mostrar kubectl delete pod "$victima"
sleep 3
mostrar kubectl get pods -l app=villa-nube
esperar_listos villa-nube 3
mostrar kubectl get pods -l app=villa-nube
comprobar '! kubectl get pod "$victima" >/dev/null 2>&1 && [ "$(listos)" = "3" ]' "el pod borrado fue reemplazado y vuelve a haber 3 listos"

# ---------- 3 · 1.1.0: la actualización se detiene sola ----------
paso 03-rolling-1.1.0-se-detiene "1.1.0 no queda lista (falta CANAL_ATENCION): la actualización se detiene"
cambiar 1.1.0 "agrega canal de atención"
mostrar kubectl rollout status deployment/villa-nube --timeout=150s
estado=$?
mostrar kubectl get pods -l app=villa-nube -o wide
nota "Mientras tanto, ¿qué ven los usuarios?"
mostrar bash scripts/observar.sh "$URL" 10
nuevo=$(kubectl get pods -l app=villa-nube --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1:].metadata.name}')
mostrar sh -c "kubectl describe pod $nuevo | sed -n '/Events:/,\$p' | tail -8"
mostrar kubectl logs "$nuevo" --tail=5
mostrar kubectl rollout history deployment/villa-nube
comprobar '[ "$estado" -ne 0 ]' "rollout status termina con error (progress deadline)"
comprobar '[ "$(listos)" = "3" ]' "siguen 3 pods listos atendiendo (los de 1.0.0)"
comprobar 'bash scripts/observar.sh "$URL" 10 | grep -q "200 · 1.0.0 · 10"' "el 100 % de las respuestas es de 1.0.0"

paso 04-reversion-1.1.0 "Vuelvo a la versión anterior"
mostrar kubectl rollout undo deployment/villa-nube
mostrar kubectl rollout status deployment/villa-nube --timeout=120s
mostrar kubectl get pods -l app=villa-nube
comprobar '[ "$(imagen)" = "villa-nube:1.0.0" ] && [ "$(listos)" = "3" ]' "de vuelta en 1.0.0 con 3 listos"

# ---------- 5 · 1.2.0: el error que las sondas no ven ----------
paso 05-1.2.0-error-oculto "1.2.0 queda lista, pero radicar falla"
cambiar 1.2.0 "nueva validación de fechas"
mostrar kubectl rollout status deployment/villa-nube --timeout=150s
estado=$?
mostrar kubectl get pods -l app=villa-nube
mostrar bash scripts/observar.sh "$URL" 6
mostrar bash scripts/observar.sh "$URL" --radicar 6
mostrar humo
humo_estado=$?
pod=$(kubectl get pods -l app=villa-nube -o jsonpath='{.items[0].metadata.name}')
mostrar sh -c "kubectl logs -l app=villa-nube --tail=100 | grep -B3 -m1 TypeError"
comprobar '[ "$estado" -eq 0 ]' "la actualización a 1.2.0 termina «con éxito»"
comprobar '[ "$humo_estado" -ne 0 ]' "la prueba de humo detecta el error"
comprobar 'bash scripts/observar.sh "$URL" --radicar 4 | grep -q "500 · 1.2.0 · 4"' "radicar responde 500 en 1.2.0"

paso 06-reversion-1.2.0 "Detener y volver a 1.0.0"
mostrar kubectl rollout undo deployment/villa-nube
mostrar kubectl rollout status deployment/villa-nube --timeout=120s
mostrar humo
mostrar kubectl rollout history deployment/villa-nube
comprobar 'humo >/dev/null 2>&1 && [ "$(imagen)" = "villa-nube:1.0.0" ]' "1.0.0 activa y la prueba de humo pasa"

# ---------- 7 · canary ----------
paso 07-canary "Canary de 1.2.0: 1 de cada 4 pods"
mostrar kubectl apply -f ejercicios/canary/villa-nube-canary.yaml
mostrar kubectl rollout status deployment/villa-nube-canary --timeout=120s
sleep 6
mostrar kubectl get pods -l app=villa-nube -L track
mostrar bash scripts/observar.sh "$URL" --radicar 40
errores=$(bash scripts/observar.sh "$URL" --radicar 60 | awk '/500 · 1.2.0/ {print $NF}'); errores=${errores:-0}
nota "En otra muestra de 60 peticiones, $errores fallaron (versión 1.2.0)"
mostrar kubectl delete -f ejercicios/canary/villa-nube-canary.yaml
sleep 5
mostrar bash scripts/observar.sh "$URL" --radicar 12
comprobar '[ "$errores" -ge 4 ] && [ "$errores" -le 30 ]' "con el canary falla una parte de las peticiones, no todas ($errores de 60)"
comprobar 'bash scripts/observar.sh "$URL" --radicar 8 | grep -q "201 · 1.0.0 · 8"' "al borrar el canary, todo vuelve a 1.0.0"

# ---------- 8 · sondas ----------
paso 08-sonda-bien-disenada "La base de datos se cae con las sondas correctas"
mostrar kubectl scale deployment villa-nube-db --replicas=0
sleep 45
mostrar kubectl get pods -l app=villa-nube
mostrar bash scripts/observar.sh "$URL" 4
comprobar '[ "$(reinicios)" = "0" ]' "ningún pod de la API se reinicia"
comprobar '[ -z "$(listos)" ] || [ "$(listos)" = "0" ]' "los pods quedan vivos pero NO listos (0/1)"
mostrar kubectl scale deployment villa-nube-db --replicas=1
esperar_listos villa-nube 3
mostrar kubectl get pods -l app=villa-nube
comprobar '[ "$(listos)" = "3" ]' "cuando vuelve la base de datos, vuelven solos a estar listos"

paso 09-sonda-mal-disenada "Liveness que pregunta por la base de datos"
mostrar kubectl patch deployment villa-nube --patch-file ejercicios/sondas/liveness-mal-disenada.yaml
mostrar kubectl rollout status deployment/villa-nube --timeout=120s
mostrar kubectl scale deployment villa-nube-db --replicas=0
sleep 80
mostrar kubectl get pods -l app=villa-nube
mostrar sh -c "kubectl get events --field-selector reason=Killing --sort-by=.lastTimestamp | tail -4"
r=$(reinicios)
nota "Reinicios acumulados de la API: $r"
comprobar '[ "$r" -ge 2 ]' "con la sonda mal diseñada, Kubernetes reinicia los pods ($r reinicios)"
mostrar kubectl scale deployment villa-nube-db --replicas=1
mostrar kubectl rollout undo deployment/villa-nube
mostrar kubectl rollout status deployment/villa-nube --timeout=180s
comprobar 'esperar_listos villa-nube 3 && humo >/dev/null 2>&1' "deshecho el parche, todo vuelve a funcionar"

# ---------- 10 · blue-green ----------
paso 10-blue-green "Blue-green: cambiar el interruptor del Service"
mostrar kubectl apply -f ejercicios/blue-green/azul-verde.yaml
kubectl rollout status deployment/villa-nube-azul --timeout=120s >/dev/null
kubectl rollout status deployment/villa-nube-verde --timeout=120s >/dev/null
URL_BG="${URL_BG:-$(url_de villa-nube-bg)}"
mostrar bash scripts/observar.sh "$URL_BG" 4
mostrar kubectl patch service villa-nube-bg -p '{"spec":{"selector":{"app":"villa-nube-bg","color":"verde"}}}'
sleep 2
mostrar bash scripts/observar.sh "$URL_BG" 4
comprobar 'bash scripts/observar.sh "$URL_BG" 4 | grep -q "200 · 1.1.0 · 4"' "con el interruptor en verde responde 1.1.0"
mostrar kubectl patch service villa-nube-bg -p '{"spec":{"selector":{"app":"villa-nube-bg","color":"azul"}}}'
sleep 2
mostrar bash scripts/observar.sh "$URL_BG" 4
comprobar 'bash scripts/observar.sh "$URL_BG" 4 | grep -q "200 · 1.0.0 · 4"' "de vuelta en azul responde 1.0.0, al instante"
kubectl delete -f ejercicios/blue-green/azul-verde.yaml >/dev/null

# ---------- 11 · datos que no se revierten ----------
paso 11-migracion-no-se-revierte "2.0.0 cambia la base de datos; volver a 1.0.0 no la devuelve"
cambiar 2.0.0 "renombra columna ciudadano"
mostrar kubectl rollout status deployment/villa-nube --timeout=150s
mostrar humo
v2=$?
mostrar sh -c "kubectl logs -l app=villa-nube --tail=50 | grep -m1 MIGRACION"
mostrar kubectl rollout undo deployment/villa-nube
mostrar kubectl rollout status deployment/villa-nube --timeout=150s
mostrar kubectl get pods -l app=villa-nube
mostrar humo
v1=$?
mostrar sh -c "kubectl logs -l app=villa-nube --tail=60 | grep -m1 -i 'column'"
comprobar '[ "$v2" -eq 0 ]' "2.0.0 funciona"
comprobar '[ "$v1" -ne 0 ] && [ "$(listos)" = "3" ]' "después del rollback, 1.0.0 está «lista» pero radicar falla: los datos no volvieron"

# ---------- 12 · reiniciar la base de datos y probar el reto ----------
paso 12-desplegar-con-reversion "Reto: un despliegue que se revierte solo"
kubectl delete -f k8s/ --wait=true >/dev/null 2>&1
kubectl apply -f k8s/ >/dev/null
kubectl rollout status deployment/villa-nube-db --timeout=180s >/dev/null
kubectl rollout status deployment/villa-nube --timeout=180s >/dev/null
URL="$(url_de villa-nube)"
mostrar env URL="$URL" bash scripts/desplegar-con-reversion.sh 1.2.0
r=$?
comprobar '[ "$r" -ne 0 ] && [ "$(imagen)" = "villa-nube:1.0.0" ] && humo >/dev/null 2>&1' "el script detecta el error de 1.2.0 y vuelve solo a 1.0.0"

# ---------- 13 · ejercicios de completar y proyectos ----------
paso 13-completa-el-deployment "La plantilla, completada, pasa el dry-run del servidor"
sed -e 's/kind: ____ /kind: Deployment /' -e 's/replicas: ____ /replicas: 2 /' -e 's/maxUnavailable: ____ /maxUnavailable: 0 /' \
    -e 's/app: ____ /app: villa-nube-practica /' -e 's/villa-nube:____ /villa-nube:1.0.0 /' -e 's/containerPort: ____ /containerPort: 8080 /' \
    -e '0,/path: ____ /s//path: \/listo /' -e '0,/path: ____ /s//path: \/salud /' ejercicios/completa-el-deployment.yaml > /tmp/completo.yaml
mostrar kubectl apply --dry-run=server -f /tmp/completo.yaml
comprobar '! sed "s/#.*//" /tmp/completo.yaml | grep -q "____" && kubectl apply --dry-run=server -f /tmp/completo.yaml >/dev/null' "la solución del ejercicio es válida"
mostrar kubectl apply --dry-run=server -f ejercicios/completa-el-deployment.yaml
nota "(el archivo sin completar debe fallar)"

paso 14-proyectos-de-practica "Los proyectos de práctica en Kubernetes"
for p in mercado-raices bici-barrio biblioteca-barrio; do
  mostrar minikube image build -t "$p:1.0.0" "../../proyectos/$p"
  mostrar kubectl apply -f "proyectos/$p.yaml"
done
for p in mercado-raices bici-barrio biblioteca-barrio; do
  mostrar kubectl rollout status deployment/"$p" --timeout=180s
  u=$(url_de "$p")
  ruta=/salud; [ "$p" = biblioteca-barrio ] && ruta=/
  codigo=$(curl -s -o /dev/null -w "%{http_code}" "$u$ruta")
  nota "$p → $u$ruta → $codigo"
  comprobar '[ "$codigo" = "200" ]' "$p responde 200 en $ruta"
done
mostrar kubectl get deployments
for p in mercado-raices bici-barrio biblioteca-barrio; do kubectl delete -f "proyectos/$p.yaml" >/dev/null; done

echo
if [ "$fallas" -eq 0 ]; then echo "ENSAYO COMPLETO: todo se comportó como dice la guía." | tee -a "$SALIDAS/resumen.txt"; else echo "ENSAYO CON $fallas COMPROBACIONES FALLIDAS" | tee -a "$SALIDAS/resumen.txt"; fi
[ "$fallas" -eq 0 ]
