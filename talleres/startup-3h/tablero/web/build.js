// Vercel ejecuta esto en cada despliegue (npm run build): copia sitio/ a dist/ y escribe dist/config.js
// con la dirección de la API, que se lee de la variable de entorno API_URL.
const fs = require("fs");
const path = require("path");

const origen = path.join(__dirname, "sitio");
const destino = path.join(__dirname, "dist");
fs.rmSync(destino, { recursive: true, force: true });
fs.cpSync(origen, destino, { recursive: true });

const apiUrl = (process.env.API_URL || "").trim().replace(/\/+$/, "");
const version = (process.env.VERCEL_GIT_COMMIT_SHA || "local").slice(0, 7);
fs.writeFileSync(path.join(destino, "config.js"), `window.CONFIG = ${JSON.stringify({ API_URL: apiUrl, VERSION: version })};\n`);
console.log(apiUrl ? `Tablero listo · API_URL = ${apiUrl}` : "[aviso] Falta API_URL: configúrala en Vercel");
