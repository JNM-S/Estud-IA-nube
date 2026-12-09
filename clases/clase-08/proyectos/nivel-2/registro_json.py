"""Clase 8 · Nivel 2 · Registros JSON con request_id para una aplicación Flask (Mercado Raíces o la tuya).

Cómo usarlo (3 líneas en tu app.py):
    from registro_json import activar_registros
    app = Flask(__name__)
    activar_registros(app, servicio="mercado-raices")

Y donde pase algo importante del negocio:
    from registro_json import registrar
    registrar("pedido_creado", id_pedido=pid, items=len(items))   # nunca nombres ni documentos

Resultado: una línea JSON por petición y por evento, con el mismo request_id que puso el borde.
"""
import json
import logging
import sys
import time
import uuid
from datetime import datetime, timezone

from flask import g, has_request_context, request

_log = logging.getLogger("app")
_log.handlers = [logging.StreamHandler(sys.stdout)]
_log.setLevel(logging.INFO)
_log.propagate = False
_SERVICIO = "app"


def registrar(evento, nivel="INFO", **campos):
    linea = {"hora": datetime.now(timezone.utc).isoformat(timespec="milliseconds"), "nivel": nivel,
             "servicio": _SERVICIO, "evento": evento}
    if has_request_context():
        linea["request_id"] = g.get("request_id")
    linea.update(campos)
    _log.info(json.dumps(linea, ensure_ascii=False))


def activar_registros(app, servicio):
    global _SERVICIO
    _SERVICIO = servicio

    @app.before_request
    def _inicio():
        g.inicio = time.perf_counter()
        g.request_id = request.headers.get("X-Request-ID") or uuid.uuid4().hex

    @app.after_request
    def _fin(respuesta):
        ms = round((time.perf_counter() - g.inicio) * 1000, 1)
        registrar("peticion", "WARNING" if respuesta.status_code >= 500 else "INFO",
                  metodo=request.method, ruta=request.path, estado=respuesta.status_code, duracion_ms=ms)
        respuesta.headers["X-Request-ID"] = g.request_id
        return respuesta
