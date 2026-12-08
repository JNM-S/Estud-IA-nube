"""Muestra el estado de las alertas de Prometheus. Con --esperar NOMBRE ESTADO SEGUNDOS, espera ese estado."""
import json
import re
import os
import sys
import time
import urllib.request

PROM = os.getenv("PROMETHEUS", "http://prometheus:9090")

def reglas():
    with urllib.request.urlopen(f"{PROM}/api/v1/rules?type=alert", timeout=10) as r:
        grupos = json.load(r)["data"]["groups"]
    return [regla for g in grupos for regla in g["rules"]]

def mostrar():
    print(f'  {"alerta":<18} {"estado":<9} {"severidad":<10} {"desde (UTC)":<12} resumen')
    for r in reglas():
        estado = r["state"]
        marca = {"inactive": "  ", "pending": "… ", "firing": "🔔"}.get(estado, "  ")
        desde = ""
        # Sin alerta activa, las plantillas como {{ $labels.copia }} no tienen con qué llenarse
        resumen = re.sub(r"\{\{.*?\}\}", "…", r["annotations"].get("resumen", ""))
        if r.get("alerts"):
            a = r["alerts"][0]
            desde = a.get("activeAt", "")[11:19]
            resumen = a["annotations"].get("resumen", resumen)
        print(f'{marca}{r["name"]:<18} {estado:<9} {r["labels"].get("severidad", ""):<10} {desde:<12} {resumen}')
        if estado != "inactive":
            print(f'  {"":<18} → runbook: {r["annotations"].get("runbook", "(ninguno)")}')

if len(sys.argv) >= 5 and sys.argv[1] == "--esperar":
    nombre, deseado, limite = sys.argv[2], sys.argv[3], int(sys.argv[4])
    fin = time.time() + limite
    while time.time() < fin:
        if any(r["name"] == nombre and r["state"] == deseado for r in reglas()):
            print(f"  {nombre} llegó a «{deseado}» en {limite - int(fin - time.time())} s")
            sys.exit(0)
        time.sleep(3)
    print(f"  {nombre} NO llegó a «{deseado}» en {limite} s")
    sys.exit(1)
mostrar()
