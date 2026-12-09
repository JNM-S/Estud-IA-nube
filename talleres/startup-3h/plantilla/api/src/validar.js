// Reglas de validación: revisa un registro ANTES de guardarlo en la base de datos.
// Devuelve una lista de errores. Lista vacía = el registro está bien.
//
// Las pruebas de test/validar.test.js revisan estas reglas. En la Misión 4
// vas a romper este archivo a propósito para ver cómo GitHub Actions
// detiene el despliegue.

function validar(variante, datos) {
  const errores = [];
  const entrada = datos || {};

  for (const campo of variante.campos) {
    const valor = entrada[campo.nombre];
    const vacio = valor === undefined || valor === null || String(valor).trim() === "";

    if (vacio) {
      if (campo.requerido) errores.push(`"${campo.etiqueta}" es obligatorio`);
      continue;
    }

    if (campo.tipo === "texto" && String(valor).length > 120) {
      errores.push(`"${campo.etiqueta}" admite máximo 120 caracteres`);
    }
    if (campo.tipo === "parrafo" && String(valor).length > 1000) {
      errores.push(`"${campo.etiqueta}" admite máximo 1000 caracteres`);
    }
    if (campo.tipo === "opcion" && !campo.opciones.includes(valor)) {
      errores.push(`"${campo.etiqueta}" debe ser una de: ${campo.opciones.join(", ")}`);
    }
    if (campo.tipo === "fecha" && !/^\d{4}-\d{2}-\d{2}$/.test(String(valor))) {
      errores.push(`"${campo.etiqueta}" debe tener el formato AAAA-MM-DD`);
    }
    if (campo.tipo === "numero") {
      const n = Number(valor);
      if (!Number.isInteger(n)) errores.push(`"${campo.etiqueta}" debe ser un número entero`);
      else if (campo.minimo !== undefined && n < campo.minimo) errores.push(`"${campo.etiqueta}" debe ser mínimo ${campo.minimo}`);
      else if (campo.maximo !== undefined && n > campo.maximo) errores.push(`"${campo.etiqueta}" debe ser máximo ${campo.maximo}`);
    }
  }

  return errores;
}

// Deja solo los campos conocidos (lo demás que llegue se ignora)
function limpiar(variante, datos) {
  const limpio = {};
  for (const campo of variante.campos) {
    const valor = (datos || {})[campo.nombre];
    if (valor === undefined || valor === null || String(valor).trim() === "") continue;
    limpio[campo.nombre] = campo.tipo === "numero" ? Number(valor) : String(valor).trim();
  }
  return limpio;
}

module.exports = { validar, limpiar };
