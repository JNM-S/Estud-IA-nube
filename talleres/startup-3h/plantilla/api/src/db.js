// Conexión a la base de datos PostgreSQL de Supabase.
// La API nunca guarda la contraseña en el código: la lee de DATABASE_URL,
// una variable de entorno que configuras en Render (Misión 2).

const { Pool, types } = require("pg");

// Las fechas (tipo DATE) llegan como texto "2026-12-24", sin horas ni zonas horarias
types.setTypeParser(1082, (valor) => valor);

function crearBaseDeDatos(urlConexion) {
  if (!urlConexion) return null; // la API arranca igual y avisa en /salud

  const pool = new Pool({
    connectionString: urlConexion,
    ssl: { rejectUnauthorized: false }, // Supabase exige conexión cifrada (SSL)
    max: 3, // pocas conexiones: el plan gratuito tiene un límite
  });

  // Sin esto, un corte de la base de datos tumba toda la API
  pool.on("error", (err) => console.error("[base de datos]", err.message));

  return {
    consultar: (sql, valores) => pool.query(sql, valores),
  };
}

module.exports = { crearBaseDeDatos };
