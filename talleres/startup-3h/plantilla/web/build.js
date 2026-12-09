// "Construcción" del frontend. Vercel lo ejecuta en cada despliegue (npm run build).
//
// 1. Copia los archivos de sitio/ a dist/ (la carpeta que Vercel publica).
// 2. Escribe dist/config.js con la dirección de tu API, que lee de la variable
//    de entorno API_URL que configuras en Vercel (Misión 3).
//
// ¿Por qué no escribir la dirección de la API directo en app.js?
// Porque cambia según el entorno (tu portátil, pruebas, producción) y
// la configuración debe vivir fuera del código.

const fs = require("fs");
const path = require("path");

const origen = path.join(__dirname, "sitio");
const destino = path.join(__dirname, "dist");

fs.rmSync(destino, { recursive: true, force: true });
fs.cpSync(origen, destino, { recursive: true });

const apiUrl = (process.env.API_URL || "").trim().replace(/\/+$/, "");
const version = (process.env.VERCEL_GIT_COMMIT_SHA || "local").slice(0, 7);

fs.writeFileSync(
  path.join(destino, "config.js"),
  `window.CONFIG = ${JSON.stringify({ API_URL: apiUrl, VERSION: version }, null, 2)};\n`
);

if (!apiUrl) {
  console.warn("[aviso] Falta la variable API_URL: el sitio se publica, pero no sabrá dónde está tu API.");
} else {
  console.log(`Sitio listo en dist/ · API_URL = ${apiUrl} · versión ${version}`);
}
