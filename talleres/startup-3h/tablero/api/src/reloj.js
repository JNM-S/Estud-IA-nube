// Reloj del taller. La base de datos guarda solo marcas de tiempo; aquí se calcula todo.
// Así todos los dispositivos ven el mismo tiempo aunque recarguen la página.

function segundosEntre(a, b) {
  return Math.floor((new Date(b).getTime() - new Date(a).getTime()) / 1000);
}

// Devuelve el estado del reloj listo para mostrar
function calcularReloj(evento, ahora = new Date()) {
  const { duracion_s, estado, inicio, pausado_en, pausa_acumulada_s, terminado_en } = evento;
  let transcurrido = 0;
  if (inicio) {
    const corte = estado === "pausado" ? pausado_en : estado === "terminado" ? terminado_en : ahora;
    transcurrido = Math.max(0, segundosEntre(inicio, corte) - (pausa_acumulada_s || 0));
  }
  return {
    estado,
    duracion_s,
    transcurrido_s: transcurrido,
    restante_s: duracion_s - transcurrido, // negativo = tiempo extra
  };
}

// Aplica una acción del facilitador y devuelve los campos que cambian
function accionReloj(evento, accion, ahora = new Date()) {
  const ahoraIso = new Date(ahora).toISOString();
  switch (accion) {
    case "iniciar":
      if (evento.estado !== "espera") throw new Error("El reloj ya arrancó. Usa reiniciar para empezar de cero.");
      return { estado: "corriendo", inicio: ahoraIso, pausado_en: null, pausa_acumulada_s: 0, terminado_en: null };
    case "pausar":
      if (evento.estado !== "corriendo") throw new Error("Solo se puede pausar un reloj que está corriendo.");
      return { estado: "pausado", pausado_en: ahoraIso };
    case "reanudar":
      if (evento.estado !== "pausado") throw new Error("El reloj no está en pausa.");
      return {
        estado: "corriendo",
        pausado_en: null,
        pausa_acumulada_s: (evento.pausa_acumulada_s || 0) + Math.max(0, segundosEntre(evento.pausado_en, ahora)),
      };
    case "terminar":
      if (evento.estado === "espera" || evento.estado === "terminado") throw new Error("No hay un taller en curso.");
      return { estado: "terminado", terminado_en: evento.estado === "pausado" ? evento.pausado_en : ahoraIso };
    case "reiniciar":
      return { estado: "espera", inicio: null, pausado_en: null, pausa_acumulada_s: 0, terminado_en: null };
    default:
      throw new Error(`Acción desconocida: ${accion}`);
  }
}

// Cambia la duración total; minutos puede ser negativo (quitar tiempo)
function ajustarDuracion(evento, { minutos, totalMinutos }) {
  let nueva = evento.duracion_s;
  if (totalMinutos !== undefined) nueva = Math.round(Number(totalMinutos) * 60);
  if (minutos !== undefined) nueva = evento.duracion_s + Math.round(Number(minutos) * 60);
  if (!Number.isFinite(nueva)) throw new Error("Minutos inválidos");
  return { duracion_s: Math.min(21600, Math.max(60, nueva)) };
}

function formatear(segundos) {
  const signo = segundos < 0 ? "+" : "";
  const s = Math.abs(segundos);
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const ss = String(s % 60).padStart(2, "0");
  return h > 0 ? `${signo}${h}:${String(m).padStart(2, "0")}:${ss}` : `${signo}${m}:${ss}`;
}

module.exports = { calcularReloj, accionReloj, ajustarDuracion, formatear };
