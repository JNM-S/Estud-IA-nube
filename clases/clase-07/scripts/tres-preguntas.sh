#!/usr/bin/env bash
# Clase 7 · Las tres preguntas para diagnosticar una conexión que falla.
# Se hacen DESDE la api-1 HACIA su base de datos, con la misma configuración que usa la API.
#   1. ¿Resuelve el nombre?   (DNS)
#   2. ¿Conecta a la puerta?  (red, puerto, cortafuegos)
#   3. ¿Me acepta?            (usuario, clave, permisos)
# Uso (con el laboratorio encendido): bash scripts/tres-preguntas.sh
source "$(dirname "$0")/comun.sh"
cd "$LAB"

docker compose exec -T api-1 python -c '
import os, socket
h = os.environ.get("DB_HOST", ""); p = int(os.environ.get("DB_PORT", "5432")); u = os.environ.get("DB_USER")
print(f"La api-1 intenta llegar a  {h}:{p}  como usuario {u}\n")

print("1. ¿Resuelve el nombre?  (DNS)")
try:
    ip = socket.getaddrinfo(h, p)[0][4][0]
    print(f"   ✔ sí: {h} → {ip}")
except socket.gaierror as e:
    print(f"   ✘ no: {e}")
    print("\nDiagnóstico: falla de NOMBRE (DNS). Revisa cómo se escribe el nombre y si ambos están en la misma red.")
    raise SystemExit

print("2. ¿Conecta a la puerta?  (red y puerto)")
try:
    socket.create_connection((h, p), 3).close()
    print(f"   ✔ sí: alguien atiende en {ip}:{p}")
except ConnectionRefusedError:
    print(f"   ✘ no: conexión rechazada. Llegué a {ip}, pero nadie escucha en el puerto {p}")
    print("\nDiagnóstico: falla de PUERTA. El nombre está bien; revisa el puerto.")
    raise SystemExit
except OSError as e:
    print(f"   ✘ no: {e} (nadie contestó a tiempo: algo en el camino descarta los paquetes)")
    print("\nDiagnóstico: falla de RED o CORTAFUEGOS. Revisa reglas y rutas.")
    raise SystemExit

print("3. ¿Me acepta?  (usuario y clave)")
try:
    import psycopg
    psycopg.connect(host=h, port=p, dbname=os.environ.get("DB_NAME"), user=os.environ.get("DB_USER"),
                    password=os.environ.get("DB_PASSWORD", ""), connect_timeout=3).close()
    print("   ✔ sí: la base de datos aceptó la conexión")
    print("\nDiagnóstico: la conexión está bien. Si algo falla, el problema está en otra parte (la aplicación, los datos).")
except Exception as e:
    msg = str(e).strip().splitlines()[-1]
    print(f"   ✘ no: {msg}")
    print("\nDiagnóstico: falla de PERMISO. Nombre y puerta bien; revisa usuario, clave o permisos.")
'
