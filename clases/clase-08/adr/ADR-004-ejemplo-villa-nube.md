# ADR-004 · Cómo observamos Villa Nube

**Estado:** aceptada · **Fecha:** Clase 8 · **Decide:** equipo de Villa Nube

## Contexto

Villa Nube tiene dos copias de la API detrás de un balanceador y una base de datos. Cuando algo falla, hoy nos enteramos porque un ciudadano llama, y para investigar entramos a cada contenedor. La alcaldía es pequeña: no hay un equipo de operación de tiempo completo y el presupuesto es limitado. Los registros pueden contener datos personales si no tenemos cuidado.

## Opciones

1. **Solo registros de texto** (lo que ya teníamos). Gratis, pero no se pueden filtrar ni contar; no hay alertas.
2. **Registros JSON con identificador de petición + métricas en Prometheus + tres alertas sobre lo que siente el ciudadano.** Poco costo; se puede llevar a CloudWatch o a Grafana Cloud sin cambiar la API.
3. **Plataforma completa con trazas distribuidas** (OpenTelemetry, Tempo, Loki, Grafana). Mucho detalle, pero más piezas que operar y pagar, para un sistema de dos servicios.

## Decisión

Opción **2**. Las trazas quedan **preparadas pero apagadas** (la API las envía solo si existe `OTEL_EXPORTER_OTLP_ENDPOINT`): las encenderemos cuando Villa Nube tenga más de dos servicios o cuando una investigación lo pida.

## Consecuencias

- **Positivas:** cada petición se puede seguir con su identificador; las alertas hablan del ciudadano y no de la CPU; cada alerta tiene runbook.
- **Negativas:** sin trazas, no sabemos en qué paso interno se va el tiempo; lo inferimos de `guardar_ms`. La réplica de la base de datos no envía registros: es un punto ciego.
- **Reglas que adoptamos:** ningún dato personal en los registros; los registros se guardan 14 días; un arreglo que cambie configuración debe quedar en el archivo y en Git.
