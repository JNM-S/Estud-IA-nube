// Ensayo local del tablero, sin Supabase ni Render: la base de datos vive en memoria.
//
//   npm run local                      API vacía en http://localhost:3000 (PIN 1234)
//   npm run local -- --demo            con 8 equipos de ejemplo y el reloj corriendo
//   npm run local -- --demo --simular  además, cada 3 s un equipo avanza un paso (para ver los cohetes)
//
// En otra terminal sirve el frontend:  cd ../web && API_URL=http://localhost:3000 npm run build && npx serve dist

const { crearApp } = require("../src/app");
const { crearBaseEnMemoria } = require("../src/memoria");
const M = require("../src/misiones");

const PORT = Number(process.env.PORT || 3000);
const PIN = process.env.ADMIN_PIN || "1234";
const demo = process.argv.includes("--demo");
const simular = process.argv.includes("--simular");

const equiposDemo = [
  ["Los Cohetes", "🚀", "#ff7c1a", "agendaya", ["Ana", "Luis", "Sofía"], 19],
  ["Nube Paisa", "☄️", "#11c9ee", "antojo", ["Camilo", "Valentina"], 15],
  ["Deploy o Muerte", "🔥", "#cb318e", "parcero", ["Mateo", "Juana", "Pedro", "Lina"], 12],
  ["Bits del Valle", "🦊", "#7fc200", "huellitas", ["Sara", "Tomás"], 10],
  ["Serverless Crew", "🛸", "#8b5cf6", "agendaya", ["Isabel", "David", "Manu"], 8],
  ["Las Arañas", "🐙", "#f5c400", "antojo", ["Daniela", "Esteban"], 5],
  ["Pipeline Rojo", "⚡", "#ef4444", "parcero", ["Andrés", "Mariana", "Julián"], 3],
  ["Tortuga Veloz", "🐢", "#14b8a6", "huellitas", ["Carolina", "Felipe"], 1],
];

(async () => {
  const db = await crearBaseEnMemoria();
  const app = crearApp({ db, adminPin: PIN, version: "ensayo" });
  const servidor = app.listen(PORT, () => {
    console.log(`Tablero local en http://localhost:${PORT} · PIN del facilitador: ${PIN}`);
  });

  if (!demo) return;
  const url = `http://localhost:${PORT}`;
  await new Promise((r) => servidor.once("listening", r));
  const pedir = (metodo, ruta, cuerpo, enc = {}) =>
    fetch(url + ruta, { method: metodo, headers: { "Content-Type": "application/json", ...enc }, body: JSON.stringify(cuerpo) }).then((r) => r.json());

  await pedir("POST", "/api/admin/duracion", { totalMinutos: 150 }, { "X-Pin": PIN });
  await pedir("POST", "/api/admin/reloj", { accion: "iniciar" }, { "X-Pin": PIN });
  const codigos = [];
  for (const [nombre, icono, color, variante, participantes, pasos] of equiposDemo) {
    const { codigo } = await pedir("POST", "/api/equipos", { nombre, icono, color, variante, participantes });
    codigos.push({ codigo, hechos: pasos });
    for (const p of M.pasos.slice(0, pasos)) await pedir("PUT", `/api/equipos/yo/pasos/${p.id}`, { hecho: true }, { "X-Codigo-Equipo": codigo });
  }
  console.log(`Demo lista: ${equiposDemo.length} equipos. Códigos: ${codigos.map((c) => c.codigo).join(", ")}`);

  if (!simular) return;
  setInterval(async () => {
    const pendientes = codigos.filter((c) => c.hechos < M.TOTAL_PASOS);
    if (!pendientes.length) return;
    const elegido = pendientes[Math.floor(Math.random() * pendientes.length)];
    const paso = M.pasos[elegido.hechos++];
    await pedir("PUT", `/api/equipos/yo/pasos/${paso.id}`, { hecho: true }, { "X-Codigo-Equipo": elegido.codigo });
  }, 3000);
})();
