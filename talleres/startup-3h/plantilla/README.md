# Startup en 3 horas · Plantilla

Plantilla del taller **«Cero servidores, cero excusas»** del curso Estud-IA · Arquitectura en la nube, nivel intermedio.

Una app completa en tres plataformas administradas: la página en **Vercel**, la API en **Render** y la base de datos en **Supabase**, con pruebas y despliegue automático en **GitHub Actions**.

```
Navegador ──HTTPS──▶ Vercel (web/) ──JSON──▶ Render (api/) ──SQL──▶ Supabase (db/)
                         ▲                        ▲
                     cada push          solo si pasan las pruebas
                         └──────── GitHub ────────┘
```

## Cuatro ideas en una sola plantilla

La variable de entorno `VARIANTE` (en Render) decide qué app eres:

| `VARIANTE` | App | Tabla | Archivo SQL |
|---|---|---|---|
| `agendaya` | Reservas para un negocio local | `reservas` | `db/agendaya.sql` |
| `antojo` | Pedidos de un emprendimiento de comida | `pedidos` | `db/antojo.sql` |
| `parcero` | Tutorías entre estudiantes | `tutorias` | `db/parcero.sql` |
| `huellitas` | Mascotas en adopción | `mascotas` | `db/huellitas.sql` |

El frontend no sabe cuál eres: le pregunta a la API en `/api/meta` y arma el formulario con esa respuesta.

## Carpetas

| Carpeta | Qué es | Dónde se despliega | Configuración |
|---|---|---|---|
| `db/` | Un SQL por variante: tabla, regla del negocio, RLS y datos de ejemplo | Supabase → SQL Editor | — |
| `api/` | Node.js + Express. Rutas `/salud`, `/api/meta`, `/api/registros` | Render · Root Directory `api` | `VARIANTE`, `DATABASE_URL`, `CORS_ORIGIN` |
| `web/` | HTML, CSS y JavaScript sin frameworks | Vercel · Root Directory `web` | `API_URL` |
| `mision-4/` | Workflow de GitHub Actions con 5 espacios por completar | `.github/workflows/ci.yml` | Secreto `RENDER_DEPLOY_HOOK` |

## Probar en tu computador (opcional)

En el taller no hace falta: todo se hace desde el navegador.

```bash
cd api
npm ci
npm test                                   # 20 pruebas, sin base de datos
VARIANTE=antojo DATABASE_URL="postgresql://…" npm start
```

```bash
cd web
API_URL=http://localhost:3000 npm run build   # genera dist/
npx serve dist
```

La guía paso a paso del taller la entrega el profesor.
