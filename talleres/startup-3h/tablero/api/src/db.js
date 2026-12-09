// Conexión a PostgreSQL de Supabase. La cadena llega por DATABASE_URL (variable de entorno en Render).
const { Pool } = require("pg");

function crearBaseDeDatos(urlConexion) {
  if (!urlConexion) throw new Error("Falta DATABASE_URL: configúrala en Render con la cadena del Session pooler de Supabase");
  const pool = new Pool({
    connectionString: urlConexion,
    ssl: { rejectUnauthorized: false }, // Supabase exige SSL
    max: 5,
  });
  pool.on("error", (err) => console.error("[base de datos]", err.message));
  return { consultar: (sql, valores) => pool.query(sql, valores) };
}

module.exports = { crearBaseDeDatos };
