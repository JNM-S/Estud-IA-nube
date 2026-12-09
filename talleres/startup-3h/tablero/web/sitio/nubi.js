// Nubi: una nubecita astronauta que aparece de vez en cuando en la proyección con mensajes de ánimo.
// Lee el estado que ya tiene proyectar.js (ultimoTablero, reloj, celebrando) y elige un mensaje
// que tenga que ver con lo que está pasando: quién va adelante, cuánto tiempo queda, un truco de la misión.
// Tecla N o el botón «☁️ Nubi» la apagan o la encienden; la elección se recuerda en este computador.

const NUBI = {
  CLAVE: "tablero-startup-nubi",
  // Cada cuánto sale (aleatorio entre estos dos valores). ?nubi=10 en la URL la acelera para probar.
  MIN_S: 70,
  MAX_S: 130,
  VISIBLE_MS: 9000,
};

let nubiActiva = (() => { try { return localStorage.getItem(NUBI.CLAVE) !== "apagada"; } catch { return true; } })();
let nubiTemporizador = null;
const nubiRecientes = []; // últimos mensajes, para no repetir

const azar = (lista) => lista[Math.floor(Math.random() * lista.length)];
const minutosDesde = (iso) => (iso ? (Date.now() - new Date(iso).getTime()) / 60000 : Infinity);
const nombreEq = (e) => `${e.icono} ${e.nombre}`;

// ---------- Mensajes ----------

const ANIMOS = [
  "¡Vamos, parceros! Cada clic los acerca a la órbita 🚀",
  "Equivocarse también es avanzar: así aprenden los que despliegan en serio.",
  "Piloto, copiloto, verificador: ¡el trabajo en equipo es el mejor pipeline!",
  "Respiren. Lean el paso completo. Luego hagan clic. 😌",
  "Hace 15 años esto tomaba semanas. Ustedes lo están haciendo en una tarde. 🤯",
  "No hay pregunta tonta: si llevan 5 minutos en el mismo paso, ¡levanten la mano! 🙋",
  "¿Ya celebraron la última misión? Un choque de manos también cuenta como prueba. ✋",
  "Mi abuela era un cúmulo y siempre decía: «sin variables de entorno no hay paraíso». ☁️",
  "Soy una nube y aun así me impresiona lo que están montando en la nube. 😎",
  "El verificador tiene superpoderes: si él no lo ve en verde, no está listo. ✅",
  "¡Ánimo! El código que hoy suben mañana lo abren desde el celular.",
  "Un deploy a la vez. Una misión a la vez. Un cohete a la vez. 🧘",
  "Dato de nube: en este salón hay más ingenio por metro cuadrado que en todo el datacenter. 💡",
  "Guarden su DATABASE_URL como un secreto de familia: nunca al chat, nunca a una foto. 🤫",
  "Si algo se pone rojo, no es el fin: es una pista. 🔎",
];

const TRUCOS = {
  M0: [
    "Truco M0: «Use this template» crea su repo en segundos. No hace falta clonar nada. 🧩",
    "Truco M0: anoten la variante y la URL del repo en la hoja de datos. Luego me lo agradecen. 📝",
  ],
  M1: [
    "Truco M1: en Supabase usen el Session pooler, nunca Direct connection. Render no llega allá. 🔌",
    "Truco M1: reemplacen [YOUR-PASSWORD] y borren los corchetes. ¡Es el error número uno! 🔑",
    "Truco M1: una contraseña de solo letras y números les ahorra dolores de cabeza. 😉",
  ],
  M2: [
    "Truco M2: el Root Directory en Render es api. Sin eso, Render no encuentra nada. 📁",
    "Truco M2: abran /salud. Si dice «conectada», su API ya habla con Supabase. 💚",
    "Truco M2: el plan gratis de Render se duerme. La primera visita tarda un poquito. 😴",
  ],
  M3: [
    "Truco M3: en Vercel el Root Directory es web y el Framework es Other. 🌐",
    "Truco M3: CORS_ORIGIN va sin barra al final. https://mi-app.vercel.app, no .app/ ✂️",
    "Truco M3: tres luces en verde = Frontend, API y base de datos hablando entre sí. 🚦",
  ],
  M4: [
    "Truco M4: apaguen Auto-Deploy en Render. Así solo despliega lo que pasa las pruebas. 🛡️",
    "Truco M4: rompan la app a propósito y miren cómo el pipeline la protege. Es lo más bacano del día. 😈",
    "Truco M4: el deploy hook es un secreto. Va en GitHub Secrets, no en el código. 🔐",
  ],
};

// Mensajes que dependen de lo que pasa ahora. Cada función devuelve un texto o null si no aplica.
const CONTEXTO = [
  (t) => {
    // Cartas de caos en juego: Nubi le habla a un equipo golpeado por un meteorito
    const golpeados = t.equipos.filter((e) => e.caos);
    if (!golpeados.length) return null;
    const e = azar(golpeados);
    return azar([
      `${nombreEq(e)}, les cayó «${e.caos.emoji} ${e.caos.titulo}». ¡Ustedes pueden con ese meteorito! ☄️`,
      `${golpeados.length === 1 ? "Un equipo esquiva" : `${golpeados.length} equipos esquivan`} meteoritos ahora mismo. El caos también se despliega. 😅`,
      `Consejo anti-meteoritos: lean la carta en voz alta y repartan el trabajo, como en las misiones. 🛡️`,
    ]);
  },
  (t) => {
    const lider = t.equipos.find((e) => e.lugar === 1);
    if (!lider || lider.enOrbita) return null;
    return azar([
      `${nombreEq(lider)} va adelante con ${Math.round(lider.progreso)}%. ¿Quién se le pega? 👀`,
      `¡Ojo! ${nombreEq(lider)} lidera la carrera. Pero esto no se acaba hasta la órbita. 🪐`,
    ]);
  },
  (t) => {
    const [a, b] = t.equipos.filter((e) => e.lugar).sort((x, y) => x.lugar - y.lugar);
    if (!a || !b || a.enOrbita || Math.abs(a.progreso - b.progreso) > 6) return null;
    return `¡Cabeza a cabeza! ${nombreEq(a)} y ${nombreEq(b)} van casi empatados. 🏁`;
  },
  (t) => {
    const orbita = t.equipos.filter((e) => e.enOrbita);
    if (!orbita.length) return null;
    const otros = t.equipos.length - orbita.length;
    if (!otros) return null;
    return orbita.length === 1
      ? `${nombreEq(orbita[0])} ya está en órbita y los espera allá arriba. ¡Faltan ${otros}! 🛰️`
      : `Ya hay ${orbita.length} equipos en órbita. ¡Arriba hay espacio para todos! 🌌`;
  },
  (t) => {
    // Un equipo sin avanzar hace un rato: ánimo, nunca regaño
    const quietos = t.equipos.filter((e) => !e.enOrbita && e.ultimoAvance && minutosDesde(e.ultimoAvance) > 12);
    if (!quietos.length) return null;
    const e = azar(quietos);
    return azar([
      `${nombreEq(e)}, ¡yo confío en ustedes! Revisen la tabla «Si algo falla» de la misión. 💪`,
      `${nombreEq(e)}: a veces el cohete calienta motores antes de salir. ¿Les echamos una mano? 🙋`,
    ]);
  },
  (t) => {
    const sinArrancar = t.equipos.filter((e) => !e.pasosHechos);
    if (!sinArrancar.length || reloj.estado() !== "corriendo") return null;
    const e = azar(sinArrancar);
    return `${nombreEq(e)}, ¡la plataforma de lanzamiento los espera! El primer check es el más emocionante. ✨`;
  },
  (t) => {
    // Truco de la misión en la que está la mayoría
    const cuenta = {};
    for (const e of t.equipos) if (e.misionActual) cuenta[e.misionActual] = (cuenta[e.misionActual] || 0) + 1;
    const [mision] = Object.entries(cuenta).sort((a, b) => b[1] - a[1])[0] || [];
    const m = config && config.misiones.find((x) => x.id === mision);
    const lista = m && TRUCOS[`M${m.numero}`];
    return lista ? azar(lista) : null;
  },
  (t) => {
    const p = Math.round(t.global.progreso);
    if (p < 10 || reloj.estado() !== "corriendo") return null;
    if (p >= 50 && p < 60) return `¡El salón ya pasó la mitad del camino! Vamos en ${p}% global. 🎉`;
    return `Avance global: ${p}%. Cada check de ustedes mueve esta barra. 📈`;
  },
  () => {
    if (reloj.estado() !== "corriendo") return null;
    const min = Math.floor(reloj.restante() / 60);
    if (min < 0) return "¡Tiempo extra! Último empujón, que la órbita está ahí no más. 🔥";
    if (min <= 5) return `¡Quedan ${min} minutos! Respiren, verifiquen y suban ese último cambio. ⏳`;
    if (min <= 15) return `Quedan ${min} minutos. Momento perfecto para dejar listo el enlace del demo day. 🎤`;
    if (min <= 40) return `Quedan ${min} minutos. ¿Ya guardaron el enlace de su app en el tablero? 🔗`;
    return null;
  },
];

function mensajeNubi() {
  const t = ultimoTablero;
  if (!t) return null;
  const estado = reloj.estado();
  if (estado === "terminado") return null;
  if (estado === "pausado") {
    return azar([
      "Pausa: estiren las piernas, tomen agua y vuelvan con todo. 💧",
      "En pausa. Aprovechen para contarle al equipo qué aprendieron en la última misión. 🗣️",
      "Hasta las nubes descansamos. ¡Ya volvemos! ☁️💤",
    ]);
  }
  if (estado === "espera") {
    if (!t.equipos.length) return "¡Hola! Soy Nubi ☁️ Escaneen el QR y registren su equipo para la carrera.";
    return azar([
      `Ya hay ${t.equipos.length} ${t.equipos.length === 1 ? "equipo" : "equipos"} en la plataforma. ¿Falta alguno? Escaneen el QR. 📲`,
      "¡Hola! Soy Nubi ☁️ Hoy los acompaño hasta la órbita.",
      "Mientras despegamos: elijan quién es piloto, copiloto y verificador. 👩‍🚀",
    ]);
  }

  // Corriendo: dos de cada tres veces, un mensaje del momento; si no aplica ninguno, un ánimo
  const candidatos = [];
  if (Math.random() < 0.67) {
    for (const f of CONTEXTO) {
      const m = f(t);
      if (m) candidatos.push(m);
    }
  }
  const frescos = candidatos.filter((m) => !nubiRecientes.includes(m));
  if (frescos.length) return azar(frescos);
  const animos = ANIMOS.filter((m) => !nubiRecientes.includes(m));
  return azar(animos.length ? animos : ANIMOS);
}

// ---------- Dibujo ----------

const SVG_NUBI = `
<svg viewBox="0 0 160 140" aria-hidden="true">
  <defs>
    <radialGradient id="nubi-casco" cx="40%" cy="30%" r="70%">
      <stop offset="0" stop-color="#ffffff" stop-opacity="0.55"/>
      <stop offset="1" stop-color="#11c4df" stop-opacity="0.12"/>
    </radialGradient>
  </defs>
  <g class="nubi-antena">
    <line x1="80" y1="22" x2="80" y2="6" stroke="#cbd5e1" stroke-width="3" stroke-linecap="round"/>
    <path d="M80 0 l3 5 6 1 -4.5 4 1 6 -5.5 -3 -5.5 3 1 -6 -4.5 -4 6 -1z" fill="#ff7a12"/>
  </g>
  <path d="M38 110 h86 a26 26 0 0 0 2 -52 a34 34 0 0 0 -64 -12 a24 24 0 0 0 -26 22 a21 21 0 0 0 2 42z"
        fill="#f8fafc" stroke="#cbd5e1" stroke-width="2"/>
  <circle cx="82" cy="74" r="42" fill="#e9fbfe"/>
  <circle cx="82" cy="74" r="42" fill="url(#nubi-casco)" stroke="#11c4df" stroke-width="3"/>
  <path d="M56 50 q10 -12 24 -12" stroke="#ffffff" stroke-width="4" stroke-linecap="round" fill="none" opacity="0.8"/>
  <g class="nubi-ojos">
    <ellipse cx="68" cy="76" rx="6" ry="8" fill="#050a12"/>
    <ellipse cx="96" cy="76" rx="6" ry="8" fill="#050a12"/>
    <circle cx="70" cy="73" r="2.2" fill="#fff"/>
    <circle cx="98" cy="73" r="2.2" fill="#fff"/>
  </g>
  <ellipse cx="58" cy="90" rx="7" ry="4" fill="#d112a6" opacity="0.35"/>
  <ellipse cx="106" cy="90" rx="7" ry="4" fill="#d112a6" opacity="0.35"/>
  <path d="M74 92 q8 8 16 0" stroke="#050a12" stroke-width="3" stroke-linecap="round" fill="none"/>
  <g class="nubi-brazo">
    <path d="M128 96 q16 -6 18 -24" stroke="#f8fafc" stroke-width="9" stroke-linecap="round" fill="none"/>
    <circle cx="146" cy="70" r="7" fill="#f8fafc" stroke="#cbd5e1" stroke-width="2"/>
  </g>
  <path d="M60 112 q-4 10 -14 14" stroke="#ff7a12" stroke-width="5" stroke-linecap="round" fill="none" opacity="0.9"/>
  <path d="M84 112 q0 10 -6 18" stroke="#ff7a12" stroke-width="5" stroke-linecap="round" fill="none" opacity="0.7"/>
  <path d="M106 112 q4 8 0 16" stroke="#ff7a12" stroke-width="5" stroke-linecap="round" fill="none" opacity="0.5"/>
</svg>`;

function crearNubi() {
  const caja = el("div", "nubi oculto");
  caja.id = "nubi";
  caja.setAttribute("role", "status");
  caja.setAttribute("aria-live", "polite");
  const personaje = el("div", "nubi-personaje");
  personaje.innerHTML = SVG_NUBI;
  const globo = el("div", "nubi-globo");
  const nombre = el("b", null, "Nubi");
  const texto = el("p");
  texto.id = "nubi-texto";
  globo.append(nombre, texto);
  caja.append(personaje, globo);
  caja.onclick = ocultarNubi;
  document.body.append(caja);
}

function mostrarNubi(texto) {
  const caja = $("nubi");
  $("nubi-texto").textContent = texto;
  caja.classList.remove("oculto", "saliendo");
  // Reinicia la animación de entrada
  void caja.offsetWidth;
  caja.classList.add("entrando");
  if (typeof sonar === "function") sonar("nubi");
  nubiRecientes.push(texto);
  if (nubiRecientes.length > 8) nubiRecientes.shift();
  clearTimeout(caja._salida);
  caja._salida = setTimeout(ocultarNubi, NUBI.VISIBLE_MS);
}

function ocultarNubi() {
  const caja = $("nubi");
  if (caja.classList.contains("oculto")) return;
  caja.classList.remove("entrando");
  caja.classList.add("saliendo");
  setTimeout(() => caja.classList.add("oculto"), 600);
}

// ---------- Ciclo ----------

function programarNubi(segundos) {
  clearTimeout(nubiTemporizador);
  if (!nubiActiva) return;
  const prueba = Number(new URLSearchParams(location.search).get("nubi"));
  const s = segundos ?? (prueba > 0 ? prueba : NUBI.MIN_S + Math.random() * (NUBI.MAX_S - NUBI.MIN_S));
  nubiTemporizador = setTimeout(turnoNubi, s * 1000);
}

function turnoNubi() {
  // No interrumpe celebraciones, pantallas completas ni el aviso de sonido
  const ocupado = celebrando || document.querySelector(".pantalla") || document.querySelector(".aviso-mision");
  if (ocupado) return programarNubi(8);
  const texto = mensajeNubi();
  if (texto) mostrarNubi(texto);
  programarNubi();
}

function pintarBotonNubi() {
  $("btn-nubi").textContent = nubiActiva ? "☁️ Nubi encendida" : "☁️ Nubi apagada";
}

function alternarNubi() {
  nubiActiva = !nubiActiva;
  try { localStorage.setItem(NUBI.CLAVE, nubiActiva ? "encendida" : "apagada"); } catch {}
  pintarBotonNubi();
  if (nubiActiva) {
    mostrarNubi(azar(["¡Volví! ☁️", "¡Aquí estoy de nuevo! ¿Me extrañaron? ☁️"]));
    programarNubi();
  } else {
    ocultarNubi();
    clearTimeout(nubiTemporizador);
  }
}

crearNubi();
$("btn-nubi").onclick = alternarNubi;
document.addEventListener("keydown", (e) => {
  if (e.key === "n" || e.key === "N") alternarNubi();
});
pintarBotonNubi();
// Primera aparición más pronto, para presentarse
programarNubi(new URLSearchParams(location.search).get("nubi") ? undefined : 25);
