#!/usr/bin/env bash
# Clase 6 · ¿Está todo listo para la clase?
# Uso (en Git Bash, macOS, Linux o Codespaces), desde la carpeta clases/clase-06:
#   bash scripts/verificar-instalacion.sh
# Revisa Docker, minikube, kubectl y que el clúster responda. No instala ni borra nada.

ok=0; mal=0
bien() { echo "  ✔ $1"; ok=$((ok+1)); }
malo() { echo "  ✘ $1"; echo "    → $2"; mal=$((mal+1)); }

echo "1 · Docker"
if docker info >/dev/null 2>&1; then bien "Docker responde ($(docker version --format '{{.Server.Version}}' 2>/dev/null))"
else malo "Docker no responde" "Abre Docker Desktop y espera a que diga Running. En Codespaces ya viene listo."; fi

echo "2 · minikube"
if command -v minikube >/dev/null 2>&1; then bien "minikube instalado ($(minikube version --short 2>/dev/null))"
else malo "minikube no está instalado" "Sigue docs/guia-minikube.md (Windows: winget install Kubernetes.minikube) y abre una terminal nueva."; fi

echo "3 · kubectl"
if command -v kubectl >/dev/null 2>&1; then bien "kubectl instalado ($(kubectl version --client 2>/dev/null | head -1))"
else malo "kubectl no está instalado" "Windows: winget install Kubernetes.kubectl · macOS: brew install kubectl. O usa: minikube kubectl -- get nodes"; fi

echo "4 · El clúster"
if command -v minikube >/dev/null 2>&1 && minikube status >/dev/null 2>&1; then bien "minikube está encendido"
else malo "minikube no está encendido" "Escribe: minikube start --driver=docker   (la primera vez tarda unos minutos)"; fi

if command -v kubectl >/dev/null 2>&1 && kubectl get nodes 2>/dev/null | grep -q " Ready"; then
  bien "El nodo responde: $(kubectl get nodes --no-headers 2>/dev/null | awk '{print $1, $2, $5}')"
elif command -v kubectl >/dev/null 2>&1 && kubectl get nodes 2>/dev/null | grep -q "NotReady"; then
  malo "El nodo todavía está arrancando (NotReady)" "Espera un minuto y vuelve a correr este script"
else malo "kubectl no ve un nodo Ready" "Revisa el paso 4. Si minikube está encendido: kubectl config use-context minikube"; fi

echo "5 · Las imágenes de Villa Nube dentro de minikube (se crean con scripts/construir-imagenes.sh)"
if command -v minikube >/dev/null 2>&1 && minikube status >/dev/null 2>&1; then
  imgs=$(minikube image ls 2>/dev/null | grep -c "villa-nube:")
  if [ "$imgs" -ge 3 ]; then bien "Hay $imgs versiones de villa-nube en minikube"
  else echo "  · Aún no hay imágenes (normal antes de la clase). Puedes adelantarlo: bash scripts/construir-imagenes.sh"; fi
fi

echo
echo "Resultado: $ok bien, $mal por resolver"
if [ "$mal" -eq 0 ]; then echo "Todo listo para la Clase 6."; else echo "Copia este resultado en el chat del curso si necesitas ayuda."; fi
[ "$mal" -eq 0 ]
