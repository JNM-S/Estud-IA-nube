"""Le pregunta a Prometheus las cuatro cifras de Villa Nube, en total y por copia."""
import json
import os
import urllib.parse
import urllib.request

PROM = os.getenv("PROMETHEUS", "http://prometheus:9090")
RADICAR = 'metodo="POST", ruta="/solicitudes"'
SOLICITUDES = 'ruta=~"/solicitudes.*"'

def consulta(expr):
    url = f"{PROM}/api/v1/query?" + urllib.parse.urlencode({"query": expr})
    with urllib.request.urlopen(url, timeout=10) as r:
        datos = json.load(r)["data"]["result"]
    return {m["metric"].get("copia", "TOTAL"): float(m["value"][1]) for m in datos}

consultas = {
    "arriba": 'up{job="api"}',
    "pet_s": f"sum by (copia) (rate(villa_peticiones_total{{{SOLICITUDES}}}[1m]))",
    # «or … * 0»: si no hubo ningún 5xx, cuenta 0 errores (sin eso, Prometheus no devuelve nada)
    "err": f'(sum by (copia) (rate(villa_peticiones_total{{{SOLICITUDES}, estado=~"5.."}}[1m])) or sum by (copia) (rate(villa_peticiones_total{{{SOLICITUDES}}}[1m])) * 0) / sum by (copia) (rate(villa_peticiones_total{{{SOLICITUDES}}}[1m]))',
    "p95": f"histogram_quantile(0.95, sum by (le, copia) (rate(villa_duracion_segundos_bucket{{{RADICAR}}}[1m])))",
}
totales = {
    "pet_s": f"sum(rate(villa_peticiones_total{{{SOLICITUDES}}}[1m]))",
    "err": f'(sum(rate(villa_peticiones_total{{{SOLICITUDES}, estado=~"5.."}}[1m])) or vector(0)) / sum(rate(villa_peticiones_total{{{SOLICITUDES}}}[1m]))',
    "p95": f"histogram_quantile(0.95, sum by (le) (rate(villa_duracion_segundos_bucket{{{RADICAR}}}[1m])))",
}
filas = {}
for nombre, expr in consultas.items():
    for copia, valor in consulta(expr).items():
        filas.setdefault(copia, {})[nombre] = valor
for nombre, expr in totales.items():
    for _, valor in consulta(expr).items():
        filas.setdefault("TOTAL", {})[nombre] = valor

def f(valor, tipo):
    if valor is None or valor != valor:  # NaN: no hubo peticiones para dividir
        return "sin datos"
    if tipo == "arriba":
        return "sí" if valor == 1 else "NO"
    if tipo == "pet_s":
        return f"{valor:.2f}"
    if tipo == "err":
        return f"{valor * 100:.0f} %"
    return f"{valor * 1000:.0f} ms"

print("  Último minuto, solo rutas de solicitudes (las sondas de salud no cuentan)")
print(f'  {"copia":<8} {"¿arriba?":<9} {"peticiones/s":<13} {"% errores 5xx":<14} {"p95 radicar":<12}')
for copia in sorted(k for k in filas if k != "TOTAL") + ["TOTAL"]:
    v = filas.get(copia, {})
    arriba = f(v.get("arriba"), "arriba") if copia != "TOTAL" else ""
    print(f'  {copia:<8} {arriba:<9} {f(v.get("pet_s"), "pet_s"):<13} {f(v.get("err"), "err"):<14} {f(v.get("p95"), "p95"):<12}')
