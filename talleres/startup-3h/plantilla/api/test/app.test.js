// Pruebas de las rutas de la API, con una base de datos FALSA en memoria.
// Así se prueba la API sin depender de Supabase.

const { test, before, after } = require("node:test");
const assert = require("node:assert");
const { crearApp } = require("../src/app");
const { variantes } = require("../src/variantes");

// Base de datos de mentiras: guarda lo que le insertan y responde a "select 1"
function baseFalsa() {
  const filas = [];
  return {
    filas,
    consultar: async (sql, valores) => {
      if (sql === "select 1") return { rows: [{ "?column?": 1 }] };
      if (sql.startsWith("insert")) {
        const fila = { id: filas.length + 1, valores };
        filas.push(fila);
        return { rows: [fila] };
      }
      return { rows: filas };
    },
  };
}

let servidor;
let url;
const db = baseFalsa();

before(async () => {
  servidor = crearApp({ variante: variantes.huellitas, db }).listen(0);
  await new Promise((r) => servidor.once("listening", r));
  url = `http://127.0.0.1:${servidor.address().port}`;
});
after(() => servidor.close());

const pedir = (ruta, cuerpo) =>
  fetch(url + ruta, cuerpo ? { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(cuerpo) } : {});

test("/salud responde ok y ve la base de datos", async () => {
  const r = await pedir("/salud");
  assert.strictEqual(r.status, 200);
  const cuerpo = await r.json();
  assert.strictEqual(cuerpo.estado, "ok");
  assert.strictEqual(cuerpo.baseDeDatos, "conectada");
});

test("/api/meta entrega los campos pero no el nombre de la tabla", async () => {
  const meta = await (await pedir("/api/meta")).json();
  assert.strictEqual(meta.nombre, "Huellitas");
  assert.ok(meta.campos.length > 0);
  assert.strictEqual(meta.tabla, undefined);
});

test("guardar un registro inválido responde 400 y no toca la base de datos", async () => {
  const r = await pedir("/api/registros", { nombre: "Lulú" });
  assert.strictEqual(r.status, 400);
  assert.strictEqual(db.filas.length, 0);
});

test("guardar un registro válido responde 201", async () => {
  const r = await pedir("/api/registros", { nombre: "Lulú", especie: "Gato", edad: 2, contacto: "300 000 0000" });
  assert.strictEqual(r.status, 201);
  assert.strictEqual(db.filas.length, 1);
});

test("sin DATABASE_URL la API sigue viva y lo dice en /salud", async () => {
  const sinBase = crearApp({ variante: variantes.antojo, db: null }).listen(0);
  await new Promise((r) => sinBase.once("listening", r));
  const r = await fetch(`http://127.0.0.1:${sinBase.address().port}/salud`);
  const cuerpo = await r.json();
  sinBase.close();
  assert.strictEqual(r.status, 200);
  assert.match(cuerpo.baseDeDatos, /falta DATABASE_URL/);
});
