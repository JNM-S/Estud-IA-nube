// Base de datos PostgreSQL en memoria (PGlite) para pruebas y ensayos locales, sin Supabase.
// Ejecuta el mismo db/tablero.sql que corre en Supabase, así las pruebas usan el esquema real.
const fs = require("fs");
const path = require("path");

async function crearBaseEnMemoria() {
  const { PGlite } = await import("@electric-sql/pglite");
  const pg = new PGlite();
  await pg.exec(fs.readFileSync(path.join(__dirname, "../../db/tablero.sql"), "utf8"));
  // PGlite devuelve { rows } y pone el código de error en err.code, igual que la librería pg
  return { consultar: (sql, valores) => pg.query(sql, valores) };
}

module.exports = { crearBaseEnMemoria };
