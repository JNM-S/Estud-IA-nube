# Villa Nube · la API de la Clase 7

Es la versión estable (`1.0.0`) de la API de Trámites de la Clase 6, sin cambios. Hoy no cambiamos la aplicación: cambiamos **por dónde se llega a ella**.

Dos detalles que se usan en esta clase:

- `/salud` dice qué copia respondió (`"pod":"api-1"`), porque en `compose.yaml` cada copia tiene su `hostname`.
- `/listo` le pregunta a la base de datos si responde. Si la conexión falla (nombre, puerta o permiso), `/listo` responde `503`, aunque `/salud` siga en `200`.

Las pruebas de aceptación de la Clase 3 siguen en `scripts/verificar.sh`. Hoy se corren contra el borde:

```bash
URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh
```

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
