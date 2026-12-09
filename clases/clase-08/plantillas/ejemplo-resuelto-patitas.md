# Ejemplo resuelto · Cómo se observa Patitas

> Así se ve una evidencia de la Clase 8 bien hecha. **Patitas** es el mismo caso inventado de la Clase 7: una clínica veterinaria de barrio con una API para agendar citas (`api-citas`), un panel para los veterinarios y una base de datos. No es un proyecto de práctica del curso, para que no lo copies: úsalo para comparar el nivel de detalle.

**Proyecto:** Patitas · **Autor:** caso de ejemplo · **Fecha y versión probada:** 2026-12-09, `api-citas` 1.2.0, en mi computador con Docker Compose

## 1 · Mi criterio de aceptación y la señal que lo vigila

| Criterio de aceptación (Clase 2) | Señal que me dice si se cumple | Dónde se ve |
| --- | --- | --- |
| Un dueño agenda una cita en menos de 2 segundos | Las líneas JSON del borde para `POST /citas`: su `estado` y su `duracion_s` | `bash scripts/vigia.sh ../patitas/compose.observacion.yaml --ruta /citas --max-p95-ms 2000` |
| Una cita agendada no se pierde | El evento `cita_agendada` que escribe la API (nivel 2), con el id de la cita | `docker compose -f compose.observacion.yaml logs app \| grep cita_agendada` |

## 2 · Una petición seguida por su identificador

Comando: `curl -i -X POST -H "X-Request-ID: patitas-prueba-7" -H "Content-Type: application/json" -d '{"mascota":"m-102","dia":"2026-12-10"}' http://localhost:8080/citas`, y luego `docker compose -f compose.observacion.yaml logs | grep patitas-prueba-7`

```text
{"hora":"2026-12-09T15:02:11.204Z","nivel":"INFO","servicio":"patitas","evento":"cita_agendada","request_id":"patitas-prueba-7","id_cita":"c-5521"}
{"hora":"2026-12-09T15:02:11.209Z","nivel":"INFO","servicio":"patitas","evento":"peticion","request_id":"patitas-prueba-7","metodo":"POST","ruta":"/citas","estado":201,"duracion_ms":38.4}
{"hora":"2026-12-09T15:02:11+00:00","servicio":"borde","request_id":"patitas-prueba-7","metodo":"POST","ruta":"/citas","estado":201,"duracion_s":0.041,"app_s":"0.040"}
```

Ninguna línea trae el nombre del dueño ni su teléfono: solo el id de la mascota y el de la cita.

## 3 · Mi alerta (las cuatro preguntas)

| Pregunta | Respuesta |
| --- | --- |
| ¿Qué siente el usuario? | El dueño no puede agendar, o agendar tarda tanto que abandona |
| ¿Cuánto y por cuánto tiempo? | Más del 5 % de `POST /citas` con 5xx, o p95 de más de 2 s, en los últimos 5 minutos y con al menos 5 citas intentadas |
| ¿Página o ticket? | **Ticket en horario de la clínica** (7 a. m. a 7 p. m.). De noche casi nadie agenda y no hay quién atienda: se revisa a primera hora |
| ¿Qué hace quien la recibe? | Sigue `docs/runbook-agendar-falla.md` |

**Aplicada:** con el vigía, `bash scripts/vigia.sh ../patitas/compose.observacion.yaml --ruta /citas --minutos 5 --max-p95-ms 2000`. La vi pasar de «En calma» a «ALERTA» en la falla controlada (parte 4). **Lo que no tiene:** nadie la corre sola a las 3 a. m.; hoy es una revisión que hago yo. En la nube sería una alarma de CloudWatch con el mismo umbral (diseño).

## 4 · La falla controlada y el runbook seguido por otra persona

| | |
| --- | --- |
| Falla que provoqué y cómo | Apagué la API: `docker compose -f compose.observacion.yaml stop app`, con visitas corriendo. El borde respondió `504` (esperó 3 s y la API no contestó) |
| Lo que dijo el vigía | `errores 5xx: 18 (60 %, límite 5 %)` → `ALERTA · 60 % de errores 5xx. Sigue tu runbook.` |
| Quién siguió el runbook | Camila, de mi equipo, sin mi ayuda |
| En qué paso necesitó ayuda | En el paso 2: el runbook decía «mira los registros de la API» pero no el comando. Tardó 4 minutos en encontrarlo |
| Qué cambié en el runbook después | Agregué el comando exacto: `docker compose -f compose.observacion.yaml ps -a app` y `logs --tail 20 app`, y una tabla «si dice Exited… / si dice Restarting…» |

## 5 · Límites de lo que observo

- El **panel** de los veterinarios no escribe registros. Si falla, me entero cuando un veterinario llame.
- La **base de datos** no tiene ninguna señal propia: la veo solo a través de los errores de la API.
- El vigía **solo ve lo que pasa por el borde**. Si el borde se cae, el vigía dice «Muy pocas peticiones para decidir»: no dice «ALERTA». Para eso me faltaría una prueba desde afuera (Clase 9).
- La ausencia de una señal no demuestra que todo esté bien: un domingo sin citas se ve igual que un borde caído.

## 6 · La evidencia que otra persona deberá poder seguir en la Clase 9

La afirmación «si agendar falla, me entero en menos de 5 minutos y sé qué hacer». La prueba: la parte 4 de este documento, el runbook en `docs/runbook-agendar-falla.md` y los comandos de la parte 3, que cualquiera puede repetir.

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
