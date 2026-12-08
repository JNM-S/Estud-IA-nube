# Villa Nube · la API de la Clase 8

Es la versión estable (`1.0.0`) de la API de Trámites, la misma de las Clases 6 y 7. La regla de negocio no cambia. Lo que cambia es que ahora **deja rastro** de lo que hace:

| Señal | Dónde se ve | Qué responde |
| --- | --- | --- |
| **Registros** (logs) en JSON | `docker compose logs api-1` | ¿Qué le pasó a **esta** petición? Cada línea trae el `request_id` que puso el balanceador |
| **Métricas** | `http://localhost:9090` (Prometheus) o `/metrics` de la API | ¿Cuántas peticiones, cuántos errores, cuánto tardan? En total y por copia |
| **Trazas** (opcional) | Grafana en `http://localhost:3000`, con `trazas.yaml` | ¿En qué paso de la petición se fue el tiempo? |

Dos detalles importantes:

- La API **no escribe datos personales** en sus registros: escribe el identificador de la solicitud, no el nombre del ciudadano.
- `RETRASO_GUARDAR_MS` existe **solo para el laboratorio**: hace lenta una copia para practicar el incidente. En un proyecto real no existe; los discos lentos llegan solos.

Las pruebas de aceptación de la Clase 3 siguen en `scripts/verificar.sh`:

```bash
URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh
```

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
