// Utilidades que comparten todas las páginas del tablero.
const CONFIG = window.CONFIG || { API_URL: "", VERSION: "local" };
const CLAVE_CODIGO = "tablero-startup-codigo";

const $ = (id) => document.getElementById(id);

// Llama la API y devuelve el JSON; lanza un Error con el mensaje en español de la API
async function api(ruta, { metodo = "GET", cuerpo, codigo, pin } = {}) {
  if (!CONFIG.API_URL) throw new Error("Falta API_URL en Vercel: configúrala y vuelve a desplegar");
  const encabezados = { "Content-Type": "application/json" };
  if (codigo) encabezados["X-Codigo-Equipo"] = codigo;
  if (pin) encabezados["X-Pin"] = pin;
  let respuesta;
  try {
    respuesta = await fetch(CONFIG.API_URL + ruta, {
      method: metodo,
      headers: encabezados,
      body: cuerpo ? JSON.stringify(cuerpo) : undefined,
    });
  } catch {
    throw new Error("No hay conexión con la API. Si es la primera visita, espera: Render puede estar despertando.");
  }
  const datos = await respuesta.json().catch(() => ({}));
  if (!respuesta.ok) throw Object.assign(new Error(datos.error || `Error ${respuesta.status}`), { estado: respuesta.status });
  return datos;
}

const codigoGuardado = {
  leer: () => { try { return localStorage.getItem(CLAVE_CODIGO); } catch { return null; } },
  guardar: (c) => { try { localStorage.setItem(CLAVE_CODIGO, c); } catch {} },
  borrar: () => { try { localStorage.removeItem(CLAVE_CODIGO); } catch {} },
};

function formatearTiempo(segundos) {
  const signo = segundos < 0 ? "+" : "";
  const s = Math.abs(Math.round(segundos));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const ss = String(s % 60).padStart(2, "0");
  return h > 0 ? `${signo}${h}:${String(m).padStart(2, "0")}:${ss}` : `${signo}${m}:${ss}`;
}

// Reloj local que avanza entre consultas a la API, para que los segundos corran suaves
function crearReloj() {
  let base = null;
  return {
    actualizar(evento) { base = { ...evento, recibido: performance.now() }; },
    restante() {
      if (!base) return null;
      if (base.estado !== "corriendo") return base.restante_s;
      return base.restante_s - (performance.now() - base.recibido) / 1000;
    },
    estado() { return base ? base.estado : null; },
    duracion() { return base ? base.duracion_s : null; },
  };
}

// Dibuja un cielo de estrellas dentro de un contenedor
function pintarCielo(contenedor, cantidad = 90) {
  const cielo = document.createElement("div");
  cielo.className = "cielo";
  cielo.setAttribute("aria-hidden", "true");
  for (let i = 0; i < cantidad; i++) {
    const e = document.createElement("span");
    e.className = "estrella";
    const t = Math.random() < 0.85 ? 2 : 3;
    Object.assign(e.style, {
      left: `${Math.random() * 100}%`,
      top: `${Math.random() * 100}%`,
      width: `${t}px`,
      height: `${t}px`,
      animationDelay: `${(Math.random() * 3).toFixed(2)}s`,
      animationDuration: `${(2 + Math.random() * 3).toFixed(2)}s`,
    });
    cielo.append(e);
  }
  for (let i = 0; i < 2; i++) {
    const f = document.createElement("span");
    f.className = "fugaz";
    Object.assign(f.style, { left: `${70 + Math.random() * 30}%`, top: `${Math.random() * 30}%`, animationDelay: `${i * 4.5 + Math.random() * 2}s` });
    cielo.append(f);
  }
  contenedor.prepend(cielo);
}

// Un cohete en SVG pintado con el color del equipo (apunta a la derecha)
function svgCohete(color, { llama = true } = {}) {
  return `<svg class="cohete-svg" viewBox="0 0 120 60" aria-hidden="true">
    ${llama ? `<g class="llama"><path d="M24 22 L2 30 L24 38 Z" fill="#ff7a12"/><path d="M24 25 L10 30 L24 35 Z" fill="#ffd166"/></g>` : ""}
    <path d="M30 18 L22 8 L40 18 Z" fill="${color}"/>
    <path d="M30 42 L22 52 L40 42 Z" fill="${color}"/>
    <path d="M24 18 H82 C98 18 112 24 118 30 C112 36 98 42 82 42 H24 Z" fill="#f8fafc"/>
    <path d="M82 18 C98 18 112 24 118 30 C112 36 98 42 82 42 Z" fill="${color}"/>
    <rect x="24" y="18" width="10" height="24" fill="${color}"/>
    <circle cx="62" cy="30" r="8" fill="#050a12" stroke="${color}" stroke-width="3"/>
    <circle cx="59.5" cy="27.5" r="2.5" fill="#cbe9ff"/>
  </svg>`;
}

// Confeti en un canvas a pantalla completa. origen en px (opcional)
const confeti = (() => {
  let lienzo, ctx, piezas = [], animando = false;
  const colores = ["#ff7a12", "#d112a6", "#99d80e", "#11c4df", "#f8fafc", "#f5c400"];
  function preparar() {
    if (lienzo) return;
    lienzo = document.createElement("canvas");
    lienzo.setAttribute("aria-hidden", "true");
    Object.assign(lienzo.style, { position: "fixed", inset: "0", pointerEvents: "none", zIndex: "50" });
    document.body.append(lienzo);
    ctx = lienzo.getContext("2d");
  }
  function cuadro() {
    lienzo.width = innerWidth; lienzo.height = innerHeight;
    piezas = piezas.filter((p) => p.vida > 0 && p.y < innerHeight + 40);
    for (const p of piezas) {
      p.vy += 0.25; p.vx *= 0.99; p.x += p.vx; p.y += p.vy; p.giro += p.vg; p.vida--;
      ctx.save(); ctx.translate(p.x, p.y); ctx.rotate(p.giro);
      ctx.fillStyle = p.color; ctx.globalAlpha = Math.min(1, p.vida / 40);
      ctx.fillRect(-p.t / 2, -p.t / 4, p.t, p.t / 2); ctx.restore();
    }
    if (piezas.length) requestAnimationFrame(cuadro); else animando = false;
  }
  return function lanzar({ x = innerWidth / 2, y = innerHeight / 3, cantidad = 120, fuerza = 12, lluvia = false, color } = {}) {
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    preparar();
    for (let i = 0; i < cantidad; i++) {
      const a = Math.random() * Math.PI * 2;
      const v = Math.random() * fuerza;
      piezas.push({
        x: lluvia ? Math.random() * innerWidth : x,
        y: lluvia ? -20 - Math.random() * 300 : y,
        vx: lluvia ? (Math.random() - 0.5) * 2 : Math.cos(a) * v,
        vy: lluvia ? Math.random() * 3 : Math.sin(a) * v - 6,
        t: 8 + Math.random() * 8,
        giro: Math.random() * 6, vg: (Math.random() - 0.5) * 0.3,
        vida: 160 + Math.random() * 80,
        color: color && Math.random() < 0.45 ? color : colores[Math.floor(Math.random() * colores.length)],
      });
    }
    if (!animando) { animando = true; requestAnimationFrame(cuadro); }
  };
})();
