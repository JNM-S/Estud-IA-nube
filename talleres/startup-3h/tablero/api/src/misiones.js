// Catálogo de misiones y pasos. Son los mismos «Cómo sabes que terminaste» de la guía del estudiante.
// Si cambias un paso, cambia también la guía. Los id no deben cambiar durante un taller en curso.

const misiones = [
  {
    id: "m0", numero: 0, titulo: "Tu idea y tu repositorio", plataforma: "GitHub",
    pasos: [
      { id: "m0-ideas", texto: "Respondimos las 3 preguntas y elegimos una idea" },
      { id: "m0-cartulina", texto: "Dibujamos la arquitectura en la cartulina" },
      { id: "m0-repo", texto: "Creamos nuestro repositorio con «Use this template»" },
    ],
  },
  {
    id: "m1", numero: 1, titulo: "Base de datos", plataforma: "Supabase",
    pasos: [
      { id: "m1-proyecto", texto: "Creamos el proyecto en Supabase" },
      { id: "m1-sql", texto: "Corrimos el SQL de nuestra variante" },
      { id: "m1-tabla", texto: "Vemos nuestra tabla con 3 filas en Table Editor" },
      { id: "m1-url", texto: "Tenemos la DATABASE_URL del Session pooler" },
    ],
  },
  {
    id: "m2", numero: 2, titulo: "API", plataforma: "Render",
    pasos: [
      { id: "m2-servicio", texto: "Creamos el Web Service con Root Directory api" },
      { id: "m2-variables", texto: "Configuramos VARIANTE y DATABASE_URL" },
      { id: "m2-salud", texto: "/salud dice «baseDeDatos»: «conectada»" },
      { id: "m2-registros", texto: "/api/registros muestra los 3 registros" },
    ],
  },
  {
    id: "m3", numero: 3, titulo: "Frontend", plataforma: "Vercel",
    pasos: [
      { id: "m3-deploy", texto: "Desplegamos web/ en Vercel con API_URL" },
      { id: "m3-luces", texto: "Las tres luces están en verde" },
      { id: "m3-registro", texto: "Guardamos un registro desde el celular" },
      { id: "m3-cors", texto: "Configuramos CORS_ORIGIN en Render" },
    ],
  },
  {
    id: "m4", numero: 4, titulo: "Pipeline", plataforma: "GitHub Actions",
    pasos: [
      { id: "m4-secreto", texto: "Guardamos el deploy hook como secreto" },
      { id: "m4-autodeploy", texto: "Apagamos Auto-Deploy en Render" },
      { id: "m4-verde", texto: "Nuestro pipeline quedó en verde y desplegó" },
      { id: "m4-rojo", texto: "Rompimos la app y el pipeline frenó el despliegue" },
      { id: "m4-arreglo", texto: "La arreglamos y volvió a verde" },
    ],
  },
];

const pasos = misiones.flatMap((m) => m.pasos.map((p) => ({ ...p, mision: m.id })));
const pasoPorId = new Map(pasos.map((p) => [p.id, p]));
const TOTAL_PASOS = pasos.length;

// Opciones de registro
const iconos = ["🚀", "🛸", "🛰️", "🌎", "🪐", "☄️", "🌟", "🔥", "⚡", "🐙", "🦊", "🐝", "🦄", "🐢", "🦖", "🤖"];
const colores = ["#ff7c1a", "#cb318e", "#7fc200", "#11c9ee", "#f5c400", "#8b5cf6", "#ef4444", "#14b8a6"];
const variantes = ["agendaya", "antojo", "parcero", "huellitas", "otra"];

// Qué misiones completó un equipo, dado el conjunto de pasos hechos
function resumen(hechos) {
  const set = new Set(hechos);
  const completas = misiones.filter((m) => m.pasos.every((p) => set.has(p.id))).map((m) => m.id);
  const actual = misiones.find((m) => !m.pasos.every((p) => set.has(p.id)));
  return {
    hechos: set.size,
    progreso: Math.round((set.size / TOTAL_PASOS) * 1000) / 10, // 0 a 100, un decimal
    misionesCompletas: completas,
    misionActual: actual ? actual.id : null, // null = en órbita
  };
}

module.exports = { misiones, pasos, pasoPorId, TOTAL_PASOS, iconos, colores, variantes, resumen };
