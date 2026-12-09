// Punto de entrada: lee la configuración del entorno y enciende la API.
const { crearApp } = require("./app");
const { crearBaseDeDatos } = require("./db");
const { elegirVariante } = require("./variantes");

const variante = elegirVariante(process.env.VARIANTE);
const db = crearBaseDeDatos(process.env.DATABASE_URL);

// "https://mi-app.vercel.app/" y "https://mi-app.vercel.app" son lo mismo: quitamos la barra final
const origenesPermitidos = (process.env.CORS_ORIGIN || "")
  .split(",")
  .map((o) => o.trim().replace(/\/+$/, ""))
  .filter(Boolean);

// Render pone el commit desplegado en RENDER_GIT_COMMIT: así sabes qué versión está en línea
const version = (process.env.RENDER_GIT_COMMIT || "local").slice(0, 7);

const PORT = Number(process.env.PORT || 3000);

crearApp({ variante, db, origenesPermitidos, version }).listen(PORT, "0.0.0.0", () => {
  console.log(`${variante.nombre} escuchando en el puerto ${PORT} (versión ${version})`);
  if (!db) console.warn("[aviso] Falta DATABASE_URL: la API responde pero no puede guardar datos");
});
