"""
Villa Nube · API de Trámites (contexto Radicación)
Caso de práctica ficticio del curso EstudIA · Nube Intermedio.

CLASE 8 · La misma API estable (1.0.0), ahora OBSERVABLE. Deja tres señales:

  1. REGISTROS (logs) estructurados: una línea JSON por evento, con el
     identificador de la petición (request_id) que le pone el balanceador.
     Con ese identificador se sigue UNA petición por todas las piezas.
  2. MÉTRICAS en /metrics (formato Prometheus): cuántas peticiones, con qué
     código y cuánto tardaron, por ruta. Prometheus las recoge cada 5 s.
  3. TRAZAS (opcional): si existe OTEL_EXPORTER_OTLP_ENDPOINT, envía cada
     petición como una traza de OpenTelemetry (con un tramo por consulta a la
     base de datos). Si no existe, no hace nada: la API funciona igual.

Configuración (siempre por variables de entorno):

  APP_VERSION                versión que se informa en /salud (la fija la imagen)
  PORT                       puerto de gunicorn (por defecto 8080)
  DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD   PostgreSQL (si no hay DB_HOST: SQLite)
  DATA_DIR                   carpeta del archivo SQLite (por defecto /data)
  DIAS_VIGENCIA_DOCUMENTO    regla de negocio: antigüedad máxima del documento (90)
  OTEL_EXPORTER_OTLP_ENDPOINT  (opcional) a dónde enviar trazas, p. ej. http://lgtm:4318
  RETRASO_GUARDAR_MS         SOLO LABORATORIO: retraso artificial al guardar una solicitud.
                             Simula un disco o una red lenta en UNA copia (el incidente de hoy).

Regla de oro de los registros: nunca escribas datos personales (nombres,
documentos) ni claves. El identificador de la solicitud basta para investigar.
"""
import json
import logging
import os
import sqlite3
import sys
import time
import uuid
from datetime import date, datetime, timezone

from flask import Flask, g, jsonify, request
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Gauge, Histogram, generate_latest

app = Flask(__name__)

VERSION = os.getenv("APP_VERSION", "sin-version")
INSTANCIA = os.getenv("HOSTNAME", "local")
DIAS_VIGENCIA = int(os.getenv("DIAS_VIGENCIA_DOCUMENTO", "90"))
USA_POSTGRES = bool(os.getenv("DB_HOST"))
TIPOS_VALIDOS = {"certificado_residencia"}
RETRASO_GUARDAR = int(os.getenv("RETRASO_GUARDAR_MS", "0")) / 1000


# ---------------------------------------------------------------- 1 · registros
class FormatoJSON(logging.Formatter):
    """Una línea JSON por evento: fácil de leer para una persona y de filtrar para una máquina."""

    def format(self, registro):
        linea = {
            "hora": datetime.fromtimestamp(registro.created, timezone.utc).isoformat(timespec="milliseconds"),
            "nivel": registro.levelname,
            "servicio": "api-tramites",
            "instancia": INSTANCIA,
            "version": VERSION,
            "evento": registro.getMessage(),
        }
        linea.update({k: v for k, v in getattr(registro, "campos", {}).items() if v is not None})
        if registro.exc_info:
            linea["error"] = self.formatException(registro.exc_info).splitlines()[-1]
        return json.dumps(linea, ensure_ascii=False)


manejador = logging.StreamHandler(sys.stdout)
manejador.setFormatter(FormatoJSON())
log = logging.getLogger("tramites")
log.handlers = [manejador]
log.setLevel(os.getenv("LOG_LEVEL", "INFO"))
log.propagate = False


def registrar(nivel, evento, **campos):
    """registrar("info", "solicitud_radicada", id_solicitud=...) → una línea JSON con el request_id."""
    campos.setdefault("request_id", getattr(g, "request_id", None) if _en_peticion() else None)
    log.log(getattr(logging, nivel.upper()), evento, extra={"campos": campos})


def _en_peticion():
    from flask import has_request_context

    return has_request_context()


# ---------------------------------------------------------------- 2 · métricas
PETICIONES = Counter(
    "villa_peticiones_total", "Peticiones atendidas por la API", ["metodo", "ruta", "estado"]
)
DURACION = Histogram(
    "villa_duracion_segundos",
    "Cuánto tardó la API en responder",
    ["metodo", "ruta"],
    buckets=(0.025, 0.05, 0.1, 0.25, 0.5, 1, 2, 5),
)
ERRORES_BD = Counter("villa_errores_base_datos_total", "Veces que la API no pudo hablar con su base de datos")
INFO = Gauge("villa_info", "Versión e instancia de la API (siempre 1)", ["version", "instancia"])
INFO.labels(VERSION, INSTANCIA).set(1)
NO_MEDIR = {"/metrics"}


# ---------------------------------------------------------------- 3 · trazas (opcional)
TRAZAS = bool(os.getenv("OTEL_EXPORTER_OTLP_ENDPOINT"))
tracer = None
if TRAZAS:
    from opentelemetry import trace
    from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
    from opentelemetry.instrumentation.flask import FlaskInstrumentor
    from opentelemetry.sdk.resources import Resource
    from opentelemetry.sdk.trace import TracerProvider
    from opentelemetry.sdk.trace.export import BatchSpanProcessor

    proveedor = TracerProvider(
        resource=Resource.create(
            {"service.name": "api-tramites", "service.version": VERSION, "service.instance.id": INSTANCIA}
        )
    )
    proveedor.add_span_processor(BatchSpanProcessor(OTLPSpanExporter()))
    trace.set_tracer_provider(proveedor)
    FlaskInstrumentor().instrument_app(app, excluded_urls="salud,listo,metrics")
    if USA_POSTGRES:
        from opentelemetry.instrumentation.psycopg import PsycopgInstrumentor

        PsycopgInstrumentor().instrument()
    tracer = trace.get_tracer("villa-nube")


class _SinTramo:
    def __enter__(self):
        return self

    def __exit__(self, *_):
        return False


def tramo(nombre):
    """Un tramo con nombre dentro de la traza (o nada, si las trazas están apagadas)."""
    return tracer.start_as_current_span(nombre) if tracer else _SinTramo()


def trace_id_actual():
    if not tracer:
        return None
    contexto = trace.get_current_span().get_span_context()
    return format(contexto.trace_id, "032x") if contexto.is_valid else None


# ---------------------------------------------------------------- antes y después de cada petición
@app.before_request
def empezar():
    g.inicio = time.perf_counter()
    # El balanceador pone X-Request-ID. Si alguien llama directo a la API, inventamos uno.
    g.request_id = request.headers.get("X-Request-ID") or uuid.uuid4().hex


@app.after_request
def terminar(respuesta):
    ruta = request.url_rule.rule if request.url_rule else "sin_ruta"
    duracion = time.perf_counter() - g.inicio
    respuesta.headers["X-Version"] = VERSION
    respuesta.headers["X-Request-ID"] = g.request_id
    if ruta in NO_MEDIR:
        return respuesta
    PETICIONES.labels(request.method, ruta, str(respuesta.status_code)).inc()
    DURACION.labels(request.method, ruta).observe(duracion)
    if ruta not in ("/salud", "/listo") or respuesta.status_code >= 400:
        # Las sondas de salud llegan cada pocos segundos: solo se registran cuando fallan.
        registrar(
            "warning" if respuesta.status_code >= 500 else "info",
            "peticion",
            metodo=request.method,
            ruta=ruta,
            estado=respuesta.status_code,
            duracion_ms=round(duracion * 1000, 1),
            trace_id=trace_id_actual(),
        )
    return respuesta


@app.errorhandler(Exception)
def error_inesperado(error):
    """Cualquier error no previsto: se registra con su request_id y el usuario recibe 500 sin detalles."""
    from werkzeug.exceptions import HTTPException

    if isinstance(error, HTTPException):
        return error
    registrar("error", "error_inesperado", tipo=type(error).__name__, detalle=str(error)[:200])
    return jsonify(error="Error interno", request_id=g.get("request_id")), 500


# ---------------------------------------------------------------- persistencia
def conectar():
    if USA_POSTGRES:
        import psycopg

        return psycopg.connect(
            host=os.environ["DB_HOST"],
            port=int(os.getenv("DB_PORT", "5432")),
            dbname=os.getenv("DB_NAME", "tramites"),
            user=os.getenv("DB_USER", "tramites"),
            password=os.getenv("DB_PASSWORD", ""),
            connect_timeout=3,
        )
    carpeta = os.getenv("DATA_DIR", "/data")
    os.makedirs(carpeta, exist_ok=True)
    return sqlite3.connect(os.path.join(carpeta, "tramites.db"))


def sql(consulta):
    return consulta.replace("?", "%s") if USA_POSTGRES else consulta


def crear_tabla():
    try:
        with conectar() as con:
            con.execute(
                """
                CREATE TABLE IF NOT EXISTS solicitudes (
                    id TEXT PRIMARY KEY,
                    ciudadano TEXT NOT NULL,
                    tipo TEXT NOT NULL,
                    fecha_documento TEXT NOT NULL,
                    estado TEXT NOT NULL,
                    radicada_en TEXT NOT NULL
                )
                """
            )
    except Exception:
        ERRORES_BD.inc()
        raise


def motor():
    return "postgresql" if USA_POSTGRES else "sqlite"


# ---------------------------------------------------------------- endpoints
@app.get("/metrics")
def metricas():
    """Lo que lee Prometheus. Texto plano: ábrelo en el navegador y míralo."""
    return generate_latest(), 200, {"Content-Type": CONTENT_TYPE_LATEST}


@app.get("/salud")
def salud():
    """Liveness: el proceso está vivo. No consulta dependencias."""
    return jsonify(estado="ok", version=VERSION, pod=INSTANCIA)


@app.get("/listo")
def listo():
    """Readiness: puede atender porque su base de datos responde."""
    try:
        crear_tabla()
        with conectar() as con:
            con.execute("SELECT 1")
        return jsonify(estado="listo", version=VERSION, base_de_datos=motor())
    except Exception as error:  # noqa: BLE001
        registrar("warning", "base_de_datos_no_disponible", detalle=str(error).strip()[:200])
        return jsonify(estado="no_listo", motivo="base de datos no disponible"), 503


@app.post("/solicitudes")
def radicar():
    """Comando RadicarSolicitud → evento SolicitudRadicada."""
    datos = request.get_json(silent=True) or {}
    ciudadano = (datos.get("ciudadano") or "").strip()
    tipo = datos.get("tipo", "certificado_residencia")
    fecha_txt = datos.get("fecha_documento", "")

    with tramo("validar_solicitud"):
        if not ciudadano:
            return jsonify(error="El campo 'ciudadano' es obligatorio"), 400
        if tipo not in TIPOS_VALIDOS:
            return jsonify(error=f"Tipo de trámite no soportado: {tipo}"), 400
        try:
            fecha_doc = date.fromisoformat(fecha_txt)
        except ValueError:
            return jsonify(error="'fecha_documento' debe tener formato AAAA-MM-DD"), 400
        antiguedad = (date.today() - fecha_doc).days
        if antiguedad > DIAS_VIGENCIA:
            return (
                jsonify(
                    error="Documento vencido",
                    regla=f"El documento no puede tener más de {DIAS_VIGENCIA} días",
                    antiguedad_dias=antiguedad,
                ),
                422,
            )

    solicitud = {
        "id": str(uuid.uuid4()),
        "ciudadano": ciudadano,
        "tipo": tipo,
        "fecha_documento": fecha_doc.isoformat(),
        "estado": "RADICADA",
        "radicada_en": datetime.now(timezone.utc).isoformat(timespec="seconds"),
    }
    with tramo("guardar_solicitud"):
        inicio = time.perf_counter()
        crear_tabla()
        if RETRASO_GUARDAR:
            time.sleep(RETRASO_GUARDAR)  # SOLO LABORATORIO: el disco lento del incidente
        with conectar() as con:
            con.execute(
                sql(
                    "INSERT INTO solicitudes (id, ciudadano, tipo, fecha_documento, estado, radicada_en) "
                    "VALUES (?, ?, ?, ?, ?, ?)"
                ),
                tuple(solicitud.values()),
            )
        guardar_ms = round((time.perf_counter() - inicio) * 1000, 1)
    # Sin el nombre del ciudadano: el id basta para investigar.
    registrar("info", "solicitud_radicada", id_solicitud=solicitud["id"], guardar_ms=guardar_ms)
    return jsonify(solicitud), 201


@app.get("/solicitudes/<id_solicitud>")
def consultar(id_solicitud):
    crear_tabla()
    with conectar() as con:
        fila = con.execute(
            sql("SELECT id, ciudadano, tipo, fecha_documento, estado, radicada_en FROM solicitudes WHERE id = ?"),
            (id_solicitud,),
        ).fetchone()
    if not fila:
        return jsonify(error="Solicitud no encontrada"), 404
    campos = ["id", "ciudadano", "tipo", "fecha_documento", "estado", "radicada_en"]
    return jsonify(dict(zip(campos, fila)))


@app.get("/solicitudes")
def listar():
    crear_tabla()
    with conectar() as con:
        total = con.execute("SELECT COUNT(*) FROM solicitudes").fetchone()[0]
    return jsonify(total=total, version=VERSION, base_de_datos=motor())


registrar("info", "api_iniciada", trazas="encendidas" if TRAZAS else "apagadas", base_de_datos=motor())

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.getenv("PORT", "8080")))
