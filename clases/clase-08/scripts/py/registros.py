"""Lee registros (una línea JSON por evento) por la entrada estándar y muestra los que cumplen los filtros.

Filtros (todos deben cumplirse):
  campo=valor    igual            ej. instancia=api-2   request_id=abc123   evento=peticion
  campo>=numero  mayor o igual    ej. estado>=500       duracion_ms>=1000
  texto          aparece en la línea, en cualquier campo
Y para elegir cuáles mostrar (por defecto, las 40 más recientes):
  --primeras N   las N más antiguas (sirve para encontrar el PRIMER error)
  --ultimas N    las N más recientes
"""
import json
import re
import sys

filtros, cuantas, desde_inicio = [], 40, False
argumentos = iter(sys.argv[1:])
for a in argumentos:
    if a in ("--primeras", "--ultimas"):
        cuantas, desde_inicio = int(next(argumentos, "40")), a == "--primeras"
    else:
        filtros.append(a)
lineas = []
for cruda in sys.stdin:
    cruda = cruda.strip()
    inicio = cruda.find("{")
    if inicio < 0:
        continue
    try:
        r = json.loads(cruda[inicio:])
    except ValueError:
        continue
    if not isinstance(r, dict):
        continue
    cumple = True
    for f in filtros:
        m = re.match(r"^([\w.]+)(>=|=)(.*)$", f)
        if not m:
            cumple = f in cruda
        else:
            campo, op, valor = m.groups()
            actual = r.get(campo)
            if op == "=":
                cumple = str(actual) == valor
            else:
                try:
                    cumple = float(actual) >= float(valor)
                except (TypeError, ValueError):
                    cumple = False
        if not cumple:
            break
    if cumple:
        lineas.append(r)

def quien(r):
    return r.get("instancia") or r.get("servicio") or "?"

def tiempo(r):
    if "duracion_ms" in r:
        return f'{r["duracion_ms"]} ms'
    if "duracion_s" in r:
        return f'{float(r["duracion_s"]) * 1000:.0f} ms'
    return ""

def detalle(r):
    partes = []
    if r.get("servicio") == "balanceador":
        partes.append(f'copia={r.get("copia", "")}')
    for c in ("ruta", "id_solicitud", "guardar_ms", "tipo", "detalle", "trace_id"):
        if r.get(c) not in (None, ""):
            partes.append(f"{c}={r[c]}")
    return " ".join(partes)

# El balanceador escribe al TERMINAR la petición: va después de lo que escribió la API
def orden(r):
    hora = str(r.get("hora", ""))
    seg, frac = hora[:19], hora[19:23] if hora[19:20] == "." else ".999"   # sin milisegundos: al final de su segundo
    return (seg, frac, 1 if r.get("servicio") in ("balanceador", "borde") else 0)


lineas.sort(key=orden)
print(f'  {"hora (UTC)":<12} {"quién":<12} {"evento":<22} {"estado":<7} {"tiempo":<10} detalle')
mostrar = lineas[:cuantas] if desde_inicio else lineas[-cuantas:]
for r in mostrar:
    hora = str(r.get("hora", ""))[11:23].split("+")[0]
    if r.get("servicio") in ("balanceador", "borde"):
        evento = "peticion " + r.get("metodo", "")
    else:
        evento = r.get("evento", "")
    print(f'  {hora:<12} {quien(r):<12} {str(evento)[:22]:<22} {str(r.get("estado", "")):<7} {tiempo(r):<10} {detalle(r)[:110]}')
if not lineas:
    print("  (ninguna línea cumple los filtros: " + " ".join(filtros) + ")")
elif len(lineas) > cuantas:
    sobran = len(lineas) - cuantas
    print(f"  … {sobran} líneas más {'recientes' if desde_inicio else 'antiguas'} no se muestran"
          f" (total: {len(lineas)}; usa --primeras N o --ultimas N)")
