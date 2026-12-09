"""Una alerta hecha con los registros JSON: lee líneas por la entrada estándar y revisa el último rato.

Argumentos (todos opcionales):
  --minutos N        cuánto mirar hacia atrás (por defecto 1)
  --ruta TEXTO       solo las peticiones cuya ruta empieza así (por defecto, todas)
  --max-errores N    % de respuestas 5xx que hace sonar la alerta (por defecto 5)
  --max-p95-ms N     percentil 95 en milisegundos que hace sonar la alerta (por defecto 1000)
  --min-peticiones N con menos peticiones que esto no se decide nada (por defecto 5)
"""
import json
import math
import sys
from datetime import datetime, timedelta, timezone

arg = {"--minutos": 1.0, "--ruta": "", "--max-errores": 5.0, "--max-p95-ms": 1000.0, "--min-peticiones": 5}
it = iter(sys.argv[1:])
for clave in it:
    if clave in arg:
        valor = next(it, "")
        arg[clave] = valor if clave == "--ruta" else float(valor)
desde = datetime.now(timezone.utc) - timedelta(minutes=arg["--minutos"])

peticiones = []
for cruda in sys.stdin:
    inicio = cruda.find("{")
    if inicio < 0:
        continue
    try:
        r = json.loads(cruda[inicio:])
        hora = datetime.fromisoformat(str(r["hora"]).replace("Z", "+00:00"))
        estado = int(r["estado"])
    except (ValueError, KeyError, TypeError):
        continue
    if hora < desde or not str(r.get("ruta", "")).startswith(arg["--ruta"]):
        continue
    if "duracion_ms" in r:
        ms = float(r["duracion_ms"])
    else:
        ms = float(r.get("duracion_s", 0)) * 1000
    peticiones.append((estado, ms))

total = len(peticiones)
errores = sum(1 for e, _ in peticiones if e >= 500)
ruta = arg["--ruta"] or "todas las rutas"
print(f'  Último {arg["--minutos"]:g} min · {ruta} · peticiones: {total}')
if total < arg["--min-peticiones"]:
    print(f'  … Muy pocas peticiones para decidir (menos de {arg["--min-peticiones"]:g}). Sin datos no hay salud demostrada.')
    sys.exit(0)
tiempos = sorted(ms for _, ms in peticiones)
p95 = tiempos[max(0, math.ceil(0.95 * total) - 1)]
pct = 100 * errores / total
print(f'  errores 5xx: {errores} ({pct:.0f} %, límite {arg["--max-errores"]:g} %) · p95: {p95:.0f} ms (límite {arg["--max-p95-ms"]:g} ms)')
codigos = {}
for e, _ in peticiones:
    codigos[e] = codigos.get(e, 0) + 1
print("  códigos: " + "  ".join(f"{c}×{n}" for c, n in sorted(codigos.items())))
motivos = []
if pct > arg["--max-errores"]:
    motivos.append(f"{pct:.0f} % de errores 5xx")
if p95 > arg["--max-p95-ms"]:
    motivos.append(f"p95 de {p95:.0f} ms")
if motivos:
    print("  ALERTA · " + " y ".join(motivos) + ". Sigue tu runbook.")
else:
    print("  En calma.")
