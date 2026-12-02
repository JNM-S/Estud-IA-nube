# ADR-002 · Estrategia de despliegue y reversión de la API de Trámites

> Ejemplo del caso Villa Nube. Usa la plantilla de la Clase 5 (`../../clase-05/adr/plantilla-adr.md`) para escribir el tuyo.

**Fecha:** 2026-12-02 · **Estado:** aceptada

## Contexto
La API de Trámites recibe en promedio pocas solicitudes por minuto, pero en temporada de impuestos (marzo y abril) el tráfico se multiplica y una caída afecta a miles de personas. El equipo es de tres personas y ninguna está de turno de noche. En la Clase 6 comprobamos que una versión puede **arrancar y responder `/salud` pero fallar al radicar** (1.2.0), y que una versión que **cambia la base de datos** no se puede revertir solo con la imagen (2.0.0).

## Opciones que consideramos
| Opción | A favor | En contra |
|---|---|---|
| A · Recreate (apagar y encender) | La más simple; nunca hay dos versiones a la vez | Corte en cada despliegue; si la nueva falla, todos los usuarios lo ven |
| B · Rolling update con readiness y `maxUnavailable: 0` | Sin corte; se detiene sola si la versión nueva no queda lista; ya viene en Kubernetes | Durante unos segundos conviven dos versiones; no detecta errores que la sonda no mira (1.2.0) |
| C · Canary (1 de 4 pods) y luego rolling | Si la versión falla, solo la ve una parte de los usuarios | Un paso más en cada despliegue; hay que mirar los errores del canary antes de seguir |
| D · Blue-green | Reversión instantánea (cambiar el Service) | Doble de recursos encendidos; la base de datos sigue siendo una sola |

## Decisión
Elegimos **B · rolling update con readiness**, más una **prueba de humo** después de cada despliegue que radica y consulta una solicitud. Si la prueba falla, se ejecuta `rollout undo`. En temporada de impuestos usamos **C · canary** durante 15 minutos antes de completar la actualización.

Toda versión que cambie el esquema de la base de datos se despliega en dos pasos compatibles (primero agregar la columna nueva, después dejar de usar la vieja), nunca renombrando de una vez.

## Consecuencias
- Lo que ganamos: despliegues sin corte y una reversión de menos de un minuto para cambios de código.
- Lo que aceptamos perder o el riesgo que asumimos: por unos segundos conviven dos versiones; la reversión **no** devuelve cambios de datos.
- Qué tendría que pasar para revisar esta decisión: más de un incidente por trimestre que el canary no detecte, o un segundo equipo que despliegue con nosotros.
