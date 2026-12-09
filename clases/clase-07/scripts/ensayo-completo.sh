#!/usr/bin/env bash
# Clase 7 · Ensayo completo: corre todo el laboratorio de la clase de principio a fin
# y guarda lo que muestra la terminal en ejercicios/salidas/ (para quien no puede ejecutarlo).
# Lo corre el pipeline en cada cambio. Tarda unos minutos (descarga imágenes la primera vez).
# Uso: bash scripts/ensayo-completo.sh
set -uo pipefail
source "$(dirname "$0")/comun.sh"
SALIDAS="$CLASE/ejercicios/salidas"
mkdir -p "$SALIDAS"
errores=0

guardar() { # ARCHIVO TÍTULO  (lee la salida por la entrada estándar)
  { echo "# $2"; echo "# Ensayo real del laboratorio · $(date -u '+%Y-%m-%d %H:%M UTC')"; echo; cat; } > "$SALIDAS/$1"
  echo "  → $1"
}
revisar() { # DESCRIPCIÓN CONDICIÓN
  if eval "$2"; then ok "$1"; else mal "$1"; errores=$((errores+1)); fi
}

cd "$LAB"
docker compose down -v >/dev/null 2>&1
docker compose -f compose.inseguro.yaml down -v >/dev/null 2>&1

titulo "1 · Encender el laboratorio seguro"
{ docker compose up -d --build --wait --quiet-pull 2>&1 | grep -E 'Container|Network|Volume|Image' | grep -vE 'Waiting|Creating|Starting'  ; echo; docker compose ps --format 'table {{.Service}}\t{{.Status}}\t{{.Ports}}'; } | guardar 01-arranque.txt "docker compose up -d --build  y  docker compose ps"
revisar "la API responde /listo a través del borde" "esperar_listo"

titulo "2 · Pruebas de aceptación de la Clase 3, ahora pasando por el borde"
URL="$URL" bash "$CLASE/villa-nube/scripts/verificar.sh" 2>&1 | tee /tmp/c7_verificar | guardar 02-verificar.txt "URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh"
revisar "las pruebas P1 a P4 pasan" "! grep -q '✘' /tmp/c7_verificar"

titulo "3 · Recorrido de una petición"
bash "$CLASE/scripts/recorrido.sh" 2>&1 | tee /tmp/c7_recorrido | guardar 03-recorrido.txt "bash scripts/recorrido.sh"
revisar "responden las dos copias (api-1 y api-2)" "grep -q ' api-1 ' /tmp/c7_recorrido && grep -q ' api-2 ' /tmp/c7_recorrido"

titulo "4 · Fronteras del laboratorio seguro"
bash "$CLASE/scripts/probar-fronteras.sh" 2>&1 | tee /tmp/c7_fronteras | guardar 04-fronteras-seguro.txt "bash scripts/probar-fronteras.sh"
revisar "todas las fronteras se comportan como se espera" "! grep -q '✘' /tmp/c7_fronteras"
bash "$CLASE/scripts/que-esta-expuesto.sh" 2>&1 | guardar 05-expuesto-seguro.txt "bash scripts/que-esta-expuesto.sh  (laboratorio seguro)"

titulo "5 · Capa 7 y capa 4"
bash "$CLASE/scripts/capas.sh" 2>&1 | tee /tmp/c7_capas | guardar 06-capas.txt "bash scripts/capas.sh"
revisar "capa 7 niega /interno (403) y capa 4 no (404)" "grep -E '/interno/reportes +8080 +403' /tmp/c7_capas >/dev/null && grep -E '/interno/reportes +9000 +404' /tmp/c7_capas >/dev/null"

titulo "6 · Las tres fallas y las tres preguntas"
for letra in a b c; do
  case $letra in a) nombre=dns;; b) nombre=puerta;; c) nombre=permiso;; esac
  { bash "$CLASE/scripts/provocar-falla.sh" $letra; echo; echo "\$ bash scripts/tres-preguntas.sh"; bash "$CLASE/scripts/tres-preguntas.sh";
    echo; echo "\$ docker compose logs api-1 api-2 | grep \"no disponible\" | tail -1"; docker compose logs --no-log-prefix api-1 api-2 | grep "no disponible" | tail -1 | cut -c1-240; } 2>&1 \
    | tee /tmp/c7_falla_$letra | guardar "07-falla-$letra-$nombre.txt" "bash scripts/provocar-falla.sh $letra  →  bash scripts/tres-preguntas.sh"
done
revisar "falla a → diagnóstico de NOMBRE" "grep -q 'falla de NOMBRE' /tmp/c7_falla_a"
revisar "falla b → diagnóstico de PUERTA" "grep -q 'falla de PUERTA' /tmp/c7_falla_b"
revisar "falla c → diagnóstico de PERMISO" "grep -q 'falla de PERMISO' /tmp/c7_falla_c"
revisar "con las tres fallas /listo responde 503" "grep -q 'listo  → 503' /tmp/c7_falla_a && grep -q 'listo  → 503' /tmp/c7_falla_b && grep -q 'listo  → 503' /tmp/c7_falla_c"
bash "$CLASE/scripts/provocar-falla.sh" ninguna >/dev/null
revisar "sin fallas vuelve a estar lista" "esperar_listo"

titulo "7 · El WAF bloqueando"
bash "$CLASE/scripts/probar-waf.sh" 2>&1 | tee /tmp/c7_waf | guardar 08-waf-bloquea.txt "bash scripts/probar-waf.sh  (MODSEC_RULE_ENGINE=On)"
(cd "$LAB" && docker compose logs --no-log-prefix --since 3m borde | grep -F '"transaction"' | tail -2 | cut -c1-6000) > "$SALIDAS/zz-registro-waf-crudo.txt" 2>&1
revisar "el WAF deja pasar lo normal y bloquea los ataques" "grep -q ' 0 distintas' /tmp/c7_waf"

titulo "8 · El WAF que solo anota"
docker compose -f compose.yaml -f fallas/waf-solo-anota.yaml up -d borde >/dev/null 2>&1
sleep 8
bash "$CLASE/scripts/probar-waf.sh" 2>&1 | tee /tmp/c7_waf2 | guardar 09-waf-solo-anota.txt "docker compose -f compose.yaml -f fallas/waf-solo-anota.yaml up -d borde  →  bash scripts/probar-waf.sh"
revisar "en modo DetectionOnly los ataques pasan pero quedan anotados" "grep -q 'DetectionOnly' /tmp/c7_waf2 && grep -q 'regla ' /tmp/c7_waf2"
docker compose up -d borde >/dev/null 2>&1

titulo "9 · El laboratorio de afán"
docker compose down -v >/dev/null 2>&1
{ docker compose -f compose.inseguro.yaml up -d --build --wait --quiet-pull 2>&1 | grep -E 'Container' | grep -E 'Started|Healthy' | sort -u ; echo;
  echo "\$ docker compose -f compose.inseguro.yaml ps"; docker compose -f compose.inseguro.yaml ps --format 'table {{.Service}}\t{{.Status}}\t{{.Ports}}'; echo;
  echo "\$ bash scripts/que-esta-expuesto.sh"; bash "$CLASE/scripts/que-esta-expuesto.sh"; echo;
  echo "\$ bash scripts/probar-fronteras.sh inseguro"; bash "$CLASE/scripts/probar-fronteras.sh" inseguro;
  echo; echo "\$ URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh   # ¡también pasa!"; bash "$CLASE/villa-nube/scripts/verificar.sh"; } 2>&1 \
  | tee /tmp/c7_inseguro | guardar 10-laboratorio-de-afan.txt "El laboratorio de afán (compose.inseguro.yaml)"
revisar "en el de afán la base de datos se alcanza desde el computador" "grep -E 'localhost:5432.*obtenido: CONECTA' /tmp/c7_inseguro >/dev/null"
docker compose -f compose.inseguro.yaml down -v >/dev/null 2>&1

titulo "10 · Proyectos de práctica detrás del borde"
cd "$CLASE/proyectos"
: > /tmp/c7_proy
for p in mercado-raices bici-barrio biblioteca-barrio; do
  { echo "\$ docker compose -f $p.yaml up -d --build --wait"
    docker compose -f "$p.yaml" up -d --build --wait >/dev/null 2>&1 && echo "encendido"
    sleep 3
    case $p in mercado-raices) ruta=/productos;; bici-barrio) ruta=/estaciones;; biblioteca-barrio) ruta=/;; esac
    echo "GET $ruta (normal)            → $(codigo "$URL$ruta")"
    echo "GET $ruta?q=' OR '1'='1 (SQLi) → $(codigo -G "$URL$ruta" --data-urlencode "q=' OR '1'='1")"
    echo "¿Algún puerto además del 8080?  $(docker compose -f "$p.yaml" ps --format '{{.Ports}}' | tr ',' '\n' | grep -- '->' | grep -v ':8080->' | grep -v '^ *\[::\]' || echo no)"
    docker compose -f "$p.yaml" down -v >/dev/null 2>&1
    echo; } 2>&1 | tee -a /tmp/c7_proy
done
guardar 11-proyectos.txt "Los tres proyectos de práctica detrás del borde" < /tmp/c7_proy
revisar "los tres proyectos responden 200 y bloquean la inyección" "[ \$(grep -c '(normal) *→ 200' /tmp/c7_proy) -eq 3 ] && [ \$(grep -c '(SQLi) → 403' /tmp/c7_proy) -eq 3 ]"

echo
if [ "$errores" -eq 0 ]; then echo "ENSAYO COMPLETO: todo se comportó como dice la guía."; else echo "ENSAYO CON $errores DIFERENCIA(S). Revisa ejercicios/salidas/."; exit 1; fi
