const { test } = require("node:test");
const assert = require("node:assert");
const { calcularReloj, accionReloj, ajustarDuracion, formatear } = require("../src/reloj");

const T0 = new Date("2026-12-10T14:00:00Z");
const mas = (s) => new Date(T0.getTime() + s * 1000);
const base = { duracion_s: 3600, estado: "espera", inicio: null, pausado_en: null, pausa_acumulada_s: 0, terminado_en: null };

test("en espera no corre el tiempo", () => {
  assert.strictEqual(calcularReloj(base, mas(500)).restante_s, 3600);
});

test("iniciar y dejar correr 10 minutos", () => {
  const e = { ...base, ...accionReloj(base, "iniciar", T0) };
  assert.strictEqual(calcularReloj(e, mas(600)).restante_s, 3000);
});

test("la pausa congela el reloj y reanudar descuenta el tiempo pausado", () => {
  let e = { ...base, ...accionReloj(base, "iniciar", T0) };
  e = { ...e, ...accionReloj(e, "pausar", mas(600)) };
  assert.strictEqual(calcularReloj(e, mas(900)).transcurrido_s, 600);
  e = { ...e, ...accionReloj(e, "reanudar", mas(900)) };
  assert.strictEqual(e.pausa_acumulada_s, 300);
  assert.strictEqual(calcularReloj(e, mas(1000)).transcurrido_s, 700);
});

test("pasado el tiempo el restante es negativo (tiempo extra)", () => {
  const e = { ...base, ...accionReloj(base, "iniciar", T0) };
  assert.strictEqual(calcularReloj(e, mas(3700)).restante_s, -100);
  assert.strictEqual(formatear(-100), "+1:40");
});

test("terminar congela el tiempo", () => {
  let e = { ...base, ...accionReloj(base, "iniciar", T0) };
  e = { ...e, ...accionReloj(e, "terminar", mas(1200)) };
  assert.strictEqual(calcularReloj(e, mas(5000)).transcurrido_s, 1200);
});

test("no se puede pausar un reloj en espera", () => {
  assert.throws(() => accionReloj(base, "pausar", T0));
});

test("ajustar suma o resta minutos y respeta los límites", () => {
  assert.strictEqual(ajustarDuracion(base, { minutos: 5 }).duracion_s, 3900);
  assert.strictEqual(ajustarDuracion(base, { minutos: -5 }).duracion_s, 3300);
  assert.strictEqual(ajustarDuracion(base, { totalMinutos: 150 }).duracion_s, 9000);
  assert.strictEqual(ajustarDuracion(base, { totalMinutos: 0 }).duracion_s, 60);
});

test("formato del reloj", () => {
  assert.strictEqual(formatear(9000), "2:30:00");
  assert.strictEqual(formatear(65), "1:05");
});
