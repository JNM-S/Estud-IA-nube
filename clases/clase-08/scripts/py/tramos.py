"""Lee una traza de Tempo (JSON) por la entrada estándar y dibuja sus tramos como una línea de tiempo."""
import json
import sys

datos = json.load(sys.stdin)
datos = datos.get("trace", datos)
lotes = datos.get("batches") or datos.get("resourceSpans") or []
tramos = []
raiz = False
for lote in lotes:
    servicio = next((a["value"].get("stringValue") for a in lote.get("resource", {}).get("attributes", [])
                     if a["key"] == "service.instance.id"), "?")
    for scope in lote.get("scopeSpans") or lote.get("instrumentationLibrarySpans") or []:
        for t in scope.get("spans", []):
            tramos.append((int(t["startTimeUnixNano"]), int(t["endTimeUnixNano"]), t["name"], servicio))
            raiz = raiz or not t.get("parentSpanId")
if not raiz:
    # Los tramos llegan por lotes: hasta que no llega el tramo principal, la traza está incompleta
    print("  La traza todavía está incompleta en Tempo (espera unos segundos y repite)")
    sys.exit(1)
tramos.sort()
cero, fin = tramos[0][0], max(t[1] for t in tramos)
total = max(fin - cero, 1)
print(f'  {"tramo":<34} {"copia":<7} {"empieza":>9} {"dura":>9}  0 ─────────────── {total / 1e6:.0f} ms')
for ini, f, nombre, copia in tramos:
    a = int((ini - cero) / total * 30)
    b = max(1, int((f - ini) / total * 30))
    print(f'  {nombre[:34]:<34} {copia:<7} {(ini - cero) / 1e6:>7.1f}ms {(f - ini) / 1e6:>7.1f}ms  {" " * a}{"█" * b}')
