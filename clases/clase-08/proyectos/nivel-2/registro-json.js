// Clase 8 · Nivel 2 · Registros JSON con request_id para una aplicación Express (BiciBarrio o la tuya).
//
// Cómo usarlo (en src/app.js, justo después de crear la app):
//   const { registros, registrar } = require("./registro-json");
//   app.use(registros("bici-barrio"));
//
// Y donde pase algo importante del negocio:
//   registrar(req, "prestamo_creado", { estacion: id });   // nunca nombres ni documentos
const crypto = require("crypto");

let servicio = "app";

function registrar(req, evento, campos = {}, nivel = "INFO") {
  const linea = { hora: new Date().toISOString(), nivel, servicio, evento };
  if (req && req.requestId) linea.request_id = req.requestId;
  console.log(JSON.stringify({ ...linea, ...campos }));
}

function registros(nombre) {
  servicio = nombre;
  return (req, res, next) => {
    const inicio = process.hrtime.bigint();
    req.requestId = req.get("X-Request-ID") || crypto.randomUUID();
    res.set("X-Request-ID", req.requestId);
    res.on("finish", () => {
      const ms = Number(process.hrtime.bigint() - inicio) / 1e6;
      registrar(req, "peticion", { metodo: req.method, ruta: req.path, estado: res.statusCode, duracion_ms: Math.round(ms * 10) / 10 },
        res.statusCode >= 500 ? "WARNING" : "INFO");
    });
    next();
  };
}

module.exports = { registros, registrar };
