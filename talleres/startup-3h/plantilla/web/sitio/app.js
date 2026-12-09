// Frontend del taller. No usa frameworks: HTML, CSS y JavaScript puro.
// Todo lo que muestra (nombre, colores, campos del formulario) lo pide a la API en /api/meta,
// así una sola plantilla sirve para las cuatro ideas de negocio.

const CONFIG = window.CONFIG || { API_URL: "", VERSION: "local" };
const API = CONFIG.API_URL;
let meta = null;

const $ = (id) => document.getElementById(id);

function luz(pieza, estado) {
  $(`pieza-${pieza}`).querySelector(".luz").className = `luz ${estado}`;
}

function diagnosticar(texto) {
  $("diagnostico").hidden = !texto;
  $("diagnostico").textContent = texto || "";
}

// fetch con aviso: el plan gratuito de Render "duerme" la API y tarda en despertar
async function pedir(ruta, opciones) {
  const aviso = setTimeout(() => {
    diagnosticar("Despertando la API… En el plan gratuito de Render puede tardar hasta un minuto la primera vez.");
  }, 3000);
  try {
    const respuesta = await fetch(API + ruta, opciones);
    const cuerpo = await respuesta.json().catch(() => ({}));
    return { ok: respuesta.ok, estado: respuesta.status, cuerpo };
  } finally {
    clearTimeout(aviso);
  }
}

async function revisarSalud() {
  if (!API) {
    luz("api", "mal");
    diagnosticar("Falta API_URL. En Vercel: Settings → Environment Variables → API_URL = la dirección de tu API en Render. Luego vuelve a desplegar (Redeploy).");
    return false;
  }
  try {
    const { cuerpo } = await pedir("/salud");
    luz("api", "ok");
    $("versiones").textContent = `frontend ${CONFIG.VERSION} · API ${cuerpo.version}`;
    if (cuerpo.baseDeDatos === "conectada") {
      luz("db", "ok");
      diagnosticar("");
    } else {
      luz("db", "mal");
      diagnosticar(`La API responde, pero la base de datos no: ${cuerpo.baseDeDatos}. Revisa DATABASE_URL en Render.`);
    }
    return true;
  } catch (err) {
    luz("api", "mal");
    diagnosticar(`No se pudo llamar la API en ${API}. Causas comunes: la dirección en API_URL está mal escrita, la API no ha terminado de desplegar en Render, o CORS_ORIGIN en Render no coincide con la dirección de este sitio (${location.origin}).`);
    return false;
  }
}

async function cargarMeta() {
  const { ok, cuerpo } = await pedir("/api/meta");
  if (!ok) return;
  meta = cuerpo;
  document.title = meta.nombre;
  document.documentElement.style.setProperty("--color", meta.color);
  $("icono").textContent = meta.icono;
  $("nombre").textContent = meta.nombre;
  $("eslogan").textContent = meta.eslogan;
  $("titulo-form").textContent = meta.titulo;
  $("titulo-lista").textContent = meta.tituloLista;
  dibujarFormulario();
}

// Arma el formulario a partir de la lista de campos que define la variante en la API
function dibujarFormulario() {
  const form = $("formulario");
  form.innerHTML = "";
  for (const campo of meta.campos) {
    const etiqueta = document.createElement("label");
    etiqueta.textContent = campo.etiqueta + (campo.requerido ? " *" : "");

    let control;
    if (campo.tipo === "opcion") {
      control = document.createElement("select");
      control.append(new Option("Elige una opción", ""));
      campo.opciones.forEach((o) => control.append(new Option(o, o)));
    } else if (campo.tipo === "parrafo") {
      control = document.createElement("textarea");
      control.rows = 3;
    } else {
      control = document.createElement("input");
      control.type = { fecha: "date", numero: "number" }[campo.tipo] || "text";
      if (campo.minimo !== undefined) control.min = campo.minimo;
      if (campo.maximo !== undefined) control.max = campo.maximo;
    }
    control.name = campo.nombre;
    etiqueta.append(control);
    form.append(etiqueta);
  }
  const boton = document.createElement("button");
  boton.type = "submit";
  boton.textContent = meta.boton;
  form.append(boton);
}

async function cargarLista() {
  const { ok, cuerpo } = await pedir("/api/registros");
  const lista = $("lista");
  lista.innerHTML = "";
  if (!ok) {
    luz("db", "mal");
    diagnosticar(cuerpo.error || "No se pudieron leer los registros.");
    return;
  }
  if (!cuerpo.registros.length) {
    lista.innerHTML = "<li class='vacio'>Aún no hay registros. ¡Crea el primero!</li>";
    return;
  }
  for (const registro of cuerpo.registros) {
    const item = document.createElement("li");
    const [principal, ...resto] = meta.campos;
    const titulo = document.createElement("strong");
    titulo.textContent = registro[principal.nombre]; // textContent: nunca se interpreta como HTML
    const detalle = document.createElement("span");
    detalle.textContent = resto
      .filter((c) => registro[c.nombre] !== null && registro[c.nombre] !== undefined)
      .map((c) => `${c.etiqueta}: ${c.tipo === "fecha" ? String(registro[c.nombre]).slice(0, 10) : registro[c.nombre]}`)
      .join(" · ");
    item.append(titulo, detalle);
    lista.append(item);
  }
}

$("formulario").addEventListener("submit", async (evento) => {
  evento.preventDefault();
  const datos = Object.fromEntries(new FormData(evento.target));
  const mensaje = $("mensaje");
  mensaje.className = "mensaje";
  mensaje.textContent = "Guardando…";

  const { ok, cuerpo } = await pedir("/api/registros", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(datos),
  });

  if (ok) {
    mensaje.classList.add("exito");
    mensaje.textContent = "¡Listo! Quedó guardado en la base de datos.";
    evento.target.reset();
    cargarLista();
  } else {
    mensaje.classList.add("error");
    mensaje.textContent = cuerpo.error || "No se pudo guardar.";
  }
});

(async function iniciar() {
  $("versiones").textContent = `frontend ${CONFIG.VERSION} · API ?`;
  if (await revisarSalud()) {
    await cargarMeta();
    await cargarLista();
  }
})();
