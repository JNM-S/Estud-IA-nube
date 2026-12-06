#!/usr/bin/env bash
# Clase 7 · ¿Qué deja pasar el WAF y qué bloquea?
# Uso (con el laboratorio encendido): bash scripts/probar-waf.sh
source "$(dirname "$0")/comun.sh"
cd "$LAB"
hoy=$(date +%F)
pasan=0; fallan=0

prueba() { # DESCRIPCIÓN ESPERADO CÓDIGO
  local marca="✔"
  if [ "$2" = "$3" ]; then pasan=$((pasan+1)); else marca="✘"; fallan=$((fallan+1)); fi
  printf '  %s  %-52s esperado: %s  obtenido: %s\n' "$marca" "$1" "$2" "$3"
}

modo=$(docker compose exec -T borde printenv MODSEC_RULE_ENGINE 2>/dev/null | tr -d '\r')
titulo "El WAF está en modo: ${modo:-desconocido}"
if [ "$modo" = "DetectionOnly" ]; then B=200; B2=201; echo "  (solo anota: las peticiones peligrosas PASAN y quedan en el registro)"; else B=403; B2=403; fi

echo "  Peticiones normales (deben pasar):"
prueba "1. Listar solicitudes"                         200 "$(codigo "$URL/solicitudes")"
prueba "2. Radicar una solicitud"                      201 "$(codigo -X POST "$URL/solicitudes" -H 'Content-Type: application/json' -d "{\"ciudadano\":\"Ana María Restrepo\",\"tipo\":\"certificado_residencia\",\"fecha_documento\":\"$hoy\"}")"
prueba "3. Un apellido con apóstrofo: O'Connor"        201 "$(codigo -X POST "$URL/solicitudes" -H 'Content-Type: application/json' -d "{\"ciudadano\":\"Liam O'Connor\",\"tipo\":\"certificado_residencia\",\"fecha_documento\":\"$hoy\"}")"
echo
echo "  Peticiones de ataque (el WAF debe detenerlas):"
prueba "4. Inyección SQL en la URL:  ' OR '1'='1"     $B  "$(codigo -G "$URL/solicitudes" --data-urlencode "ciudadano=' OR '1'='1")"
prueba "5. Inyección SQL: UNION SELECT"               $B  "$(codigo -G "$URL/solicitudes" --data-urlencode "id=1 UNION SELECT usuario, clave FROM usuarios--")"
prueba "6. Script en el nombre (XSS)"                 $B2 "$(codigo -X POST "$URL/solicitudes" -H 'Content-Type: application/json' -d "{\"ciudadano\":\"<script>alert(1)</script>\",\"tipo\":\"certificado_residencia\",\"fecha_documento\":\"$hoy\"}")"
prueba "7. Leer archivos del servidor: ../../etc/passwd" $B "$(codigo -G "$URL/solicitudes" --data-urlencode "archivo=../../../../etc/passwd")"
prueba "8. Herramienta de ataque conocida (sqlmap)"   $B  "$(codigo -A 'sqlmap/1.8' "$URL/solicitudes")"

titulo "Lo que anotó el WAF (reglas que se activaron)"
docker compose logs --no-log-prefix --since 2m borde 2>/dev/null \
  | grep -oE '\[id "[0-9]+"\][^[]*\[msg "[^"]+"' \
  | sed -E 's/\[id "([0-9]+)"\][^[]*\[msg "([^"]+)"/  regla \1 · \2/' \
  | sort | uniq -c | sort -rn | head -12

echo
echo "  $pasan como se esperaba, $fallan distintas."
