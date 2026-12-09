// API del taller "Startup en 3 horas" · Estud-IA Nube Intermedio
//
// Rutas:
//   GET  /salud           ¿la API está viva? ¿llega a la base de datos?  (Render la usa como health check)
//   GET  /api/meta        nombre, colores y campos de la idea de negocio  (el frontend arma el formulario con esto)
//   GET  /api/registros   los últimos 50 registros guardados
//   POST /api/registros   guarda un registro nuevo (después de validarlo)
//
// Variables de entorno (se configuran en Render, nunca en el código):
//   VARIANTE       agendaya | antojo | parcero | huellitas
//   DATABASE_URL   cadena de conexión de Supabase (Session pooler)
//   CORS_ORIGIN    dirección de tu frontend en Vercel (si no la pones, cualquier sitio puede llamar la API)
//   PORT           la pone Render automáticamente

const express = require("express");
const cors = require("cors");
const { validar, limpiar } = require("./validar");

function crearApp({ variante, db, origenesPermitidos = [], version = "local" }) {
  const app = express();
  app.use(express.json());

  // CORS: qué sitios web pueden llamar esta API desde el navegador
  app.use(cors({ origin: origenesPermitidos.length ? origenesPermitidos : "*" }));

  app.get("/", (req, res) => {
    res.json({ mensaje: `API de ${variante.nombre}. Prueba /salud o /api/registros` });
  });

  app.get("/salud", async (req, res) => {
    let baseDeDatos = "sin configurar (falta DATABASE_URL)";
    if (db) {
      try {
        await db.consultar("select 1");
        baseDeDatos = "conectada";
      } catch (err) {
        baseDeDatos = `sin conexión: ${err.message}`;
      }
    }
    // Siempre 200: la API está viva aunque la base de datos falle (así Render no la reinicia en bucle)
    res.json({
      estado: "ok",
      variante: variante.id,
      version,
      baseDeDatos,
      cors: origenesPermitidos.length ? origenesPermitidos : "abierto a cualquier origen",
    });
  });

  app.get("/api/meta", (req, res) => {
    const { tabla, ...publico } = variante; // el nombre de la tabla no se publica
    res.json(publico);
  });

  app.get("/api/registros", async (req, res) => {
    if (!db) return res.status(503).json({ error: "La API no tiene base de datos: falta DATABASE_URL en Render" });
    try {
      const { rows } = await db.consultar(`select * from ${variante.tabla} order by creado_en desc limit 50`);
      res.json({ registros: rows });
    } catch (err) {
      res.status(500).json({ error: explicarError(err, variante) });
    }
  });

  app.post("/api/registros", async (req, res) => {
    const errores = validar(variante, req.body);
    if (errores.length) return res.status(400).json({ error: errores.join(". "), errores });
    if (!db) return res.status(503).json({ error: "La API no tiene base de datos: falta DATABASE_URL en Render" });

    const datos = limpiar(variante, req.body);
    const columnas = Object.keys(datos);
    const marcadores = columnas.map((_, i) => `$${i + 1}`); // $1, $2... evitan la inyección SQL
    try {
      const { rows } = await db.consultar(
        `insert into ${variante.tabla} (${columnas.join(", ")}) values (${marcadores.join(", ")}) returning *`,
        columnas.map((c) => datos[c])
      );
      res.status(201).json({ registro: rows[0] });
    } catch (err) {
      const estado = err.code === "23505" ? 409 : 500;
      res.status(estado).json({ error: explicarError(err, variante) });
    }
  });

  return app;
}

// Traduce los errores de PostgreSQL a mensajes que un principiante entienda
function explicarError(err, variante) {
  console.error("[base de datos]", err.code || "", err.message);
  if (err.code === "42P01") {
    return `La tabla "${variante.tabla}" no existe. ¿Ejecutaste db/${variante.id}.sql en Supabase? ¿VARIANTE en Render coincide con tu idea?`;
  }
  if (err.code === "23505") return variante.mensajeDuplicado || "Ese registro ya existe";
  if (err.code === "28P01") return "Supabase rechazó la contraseña. Revisa DATABASE_URL en Render.";
  return `Error de la base de datos: ${err.message}`;
}

module.exports = { crearApp, explicarError };
