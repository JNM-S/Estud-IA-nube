// Punto de entrada: lee la configuración del entorno y enciende la API del tablero.
const { crearApp } = require("./app");
const { crearBaseDeDatos } = require("./db");

const db = crearBaseDeDatos(process.env.DATABASE_URL);
const adminPin = (process.env.ADMIN_PIN || "").trim();
const origenesPermitidos = (process.env.CORS_ORIGIN || "")
  .split(",")
  .map((o) => o.trim().replace(/\/+$/, ""))
  .filter(Boolean);
const version = (process.env.RENDER_GIT_COMMIT || "local").slice(0, 7);
const PORT = Number(process.env.PORT || 3000);

if (!adminPin) console.warn("[aviso] Falta ADMIN_PIN: el panel del facilitador no funcionará");

crearApp({ db, adminPin, origenesPermitidos, version }).listen(PORT, "0.0.0.0", () => {
  console.log(`Tablero escuchando en el puerto ${PORT} (versión ${version})`);
});
