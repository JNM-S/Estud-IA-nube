// Pruebas de las reglas de validación. Se corren con:  npm test
// No necesitan base de datos ni internet: por eso GitHub Actions las corre en segundos.

const { test } = require("node:test");
const assert = require("node:assert");
const { validar } = require("../src/validar");
const { variantes } = require("../src/variantes");

// Arma un registro válido para cualquier variante, según el tipo de cada campo
function registroValido(variante) {
  const datos = {};
  for (const c of variante.campos) {
    if (c.tipo === "opcion") datos[c.nombre] = c.opciones[0];
    else if (c.tipo === "numero") datos[c.nombre] = c.minimo ?? 1;
    else if (c.tipo === "fecha") datos[c.nombre] = "2026-12-24";
    else datos[c.nombre] = "Texto de prueba";
  }
  return datos;
}

for (const variante of Object.values(variantes)) {
  test(`${variante.nombre}: acepta un registro completo`, () => {
    assert.deepStrictEqual(validar(variante, registroValido(variante)), []);
  });

  test(`${variante.nombre}: rechaza un registro vacío`, () => {
    const errores = validar(variante, {});
    const obligatorios = variante.campos.filter((c) => c.requerido).length;
    assert.strictEqual(errores.length, obligatorios, "cada campo obligatorio vacío debe dar un error");
  });

  test(`${variante.nombre}: rechaza una opción que no existe`, () => {
    const campo = variante.campos.find((c) => c.tipo === "opcion");
    const datos = { ...registroValido(variante), [campo.nombre]: "Algo inventado" };
    assert.strictEqual(validar(variante, datos).length, 1);
  });
}

test("Antojo: no acepta 0 ni 21 unidades", () => {
  const base = registroValido(variantes.antojo);
  assert.strictEqual(validar(variantes.antojo, { ...base, cantidad: 0 }).length, 1);
  assert.strictEqual(validar(variantes.antojo, { ...base, cantidad: 21 }).length, 1);
});

test("AgendaYa: la fecha debe venir como AAAA-MM-DD", () => {
  const base = registroValido(variantes.agendaya);
  assert.strictEqual(validar(variantes.agendaya, { ...base, fecha: "24/12/2026" }).length, 1);
});

test("toda variante tiene nombre, tabla y al menos un campo obligatorio", () => {
  for (const v of Object.values(variantes)) {
    assert.ok(v.nombre && v.tabla, `${v.id} necesita nombre y tabla`);
    assert.ok(v.campos.some((c) => c.requerido), `${v.id} necesita un campo obligatorio`);
  }
});
