# Villa Nube · laboratorio de la Clase 6 · Actualización, salud y reversión

La misma API de Trámites de las clases 3 y 4, con dos cambios pequeños para practicar en Kubernetes:

- **Cuatro versiones desde el mismo código.** Cada imagen se construye con un `ESCENARIO` fijo, igual que `APP_VERSION`. Así hay versiones que funcionan y versiones que fallan a propósito, sin que tengas que programar nada.
- **Cada respuesta dice qué versión la atendió** (cabecera `X-Version`), y `/salud` dice además qué **pod** respondió. Con eso, `scripts/observar.sh` muestra en vivo quién atiende durante una actualización.

| Versión | ESCENARIO | Qué pasa |
| --- | --- | --- |
| `1.0.0` | `estable` | Funciona |
| `1.1.0` | `falta-config` | Sin la variable `CANAL_ATENCION`, `/listo` responde 503: nunca queda lista |
| `1.2.0` | `error-oculto` | `/salud` y `/listo` responden 200, pero radicar responde 500 |
| `2.0.0` | `migracion` | Al arrancar renombra la columna `ciudadano` a `nombre_ciudadano`. Volver a 1.0.0 ya no basta |

Las imágenes se construyen **dentro de minikube**, desde `clases/clase-06`:

```bash
bash scripts/construir-imagenes.sh          # 1.0.0, 1.1.0 y 1.2.0
bash scripts/construir-imagenes.sh --todas  # además 2.0.0
```

Por cada versión, el script copia esta carpeta en `.imagenes/villa-nube-<versión>/`, escribe en el Dockerfile su `APP_VERSION` y su `ESCENARIO`, y la construye con `minikube image build -t villa-nube:<versión> <esa carpeta>`. Escribirlos en el Dockerfile, en vez de pasarlos como `--build-arg`, funciona con cualquier motor de contenedores que use minikube.

| Ruta | Para qué |
| --- | --- |
| `app/app.py` | La API. Busca `ESCENARIO` para ver cómo se fabrica cada falla |
| `Dockerfile` | Igual al de la Clase 3, con el `ARG ESCENARIO` al final para que las versiones compartan capas |
| `scripts/verificar.sh` | Las pruebas de aceptación de la Clase 3: hoy son la **prueba de humo** después de cada actualización |

> En un proyecto real no existe `ESCENARIO`: las fallas llegan solas. Por eso se prueba después de desplegar.

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
