# Observabilidad para la nube, sin miedo

Guía temática de apoyo a la Clase 8. Explica con más calma y más ejemplos lo que se usa en clase, y cómo se llama cada cosa en AWS, Azure y Google Cloud. No necesitas haberla leído para la clase; sirve para repasar, para profundizar y para los retos.

## 1 · ¿Para qué observar?

Un sistema en producción falla. No «si falla», sino **cuándo**. La pregunta de arquitectura no es cómo evitar todas las fallas, sino:

1. **¿Cuánto tardo en enterarme?** (detectar)
2. **¿Cuánto tardo en entender qué pasa?** (diagnosticar)
3. **¿Cuánto tardo en arreglarlo y confirmar que quedó bien?** (recuperar)

La observabilidad reduce los tres tiempos. En equipos de operación se habla de **MTTD** (*tiempo medio para detectar*) y **MTTR** (*tiempo medio para recuperar*). Un sistema sin observabilidad tiene un MTTD igual a «lo que tarde un usuario en quejarse».

**Monitorear y observar.** Monitorear es vigilar lo que ya sabes que puede fallar («¿responde la página?»). Observar es poder responder preguntas que no anticipaste («¿por qué solo las radicaciones de los martes a las 5 p. m. tardan 3 segundos?»). Lo primero se resuelve con pruebas; lo segundo, con datos suficientemente detallados.

## 2 · Las tres señales

| Señal | Qué es | Pregunta que responde | Costo | Ejemplo en Villa Nube |
| --- | --- | --- | --- | --- |
| **Registros** (logs) | Una línea por evento, con detalle | ¿Qué le pasó a **esta** petición? | Alto: cada línea se guarda y se paga | `{"evento":"error_inesperado","request_id":"7f3a…"}` |
| **Métricas** | Números que se cuentan siempre | ¿Cuántas, qué tan rápido, desde cuándo? | Bajo: son números agregados | `villa_peticiones_total{estado="500"} 12` |
| **Trazas** | El recorrido de una petición por dentro, paso a paso | ¿En qué paso se fue el tiempo? | Medio: suelen guardarse solo algunas (muestreo) | `POST /solicitudes` → `guardar_solicitud` 1 512 ms |

Las tres se complementan. El orden típico de una investigación es: la **métrica** te avisa que algo anda mal; el **desglose** de la métrica (por copia, por ruta) te dice dónde; el **registro** o la **traza** te dice qué.

### Registros estructurados

Un registro de texto libre se escribe para una persona. Un registro **estructurado** (normalmente JSON) se escribe para que una máquina lo pueda filtrar y contar:

```json
{"hora":"2026-12-01T22:46:12.773Z","nivel":"ERROR","servicio":"api-tramites","instancia":"api-2",
 "version":"1.0.0","evento":"error_inesperado","request_id":"7f3a9c2e41d0",
 "detalle":"cannot execute INSERT in a read-only transaction"}
```

Los campos que casi siempre conviene tener:

| Campo | Para qué |
| --- | --- |
| `hora` (en **UTC**, con milisegundos) | Ordenar y correlacionar. Si cada pieza usa su zona horaria, correlacionar es un dolor |
| `nivel` | Filtrar: `ERROR`, `WARNING`, `INFO`, `DEBUG` |
| `servicio`, `instancia`, `version` | Saber **quién** escribió. Sin `instancia`, no sabes si el error es de una copia o de todas |
| `evento` | Un nombre fijo, no una frase: `solicitud_radicada`, no «Se radicó la solicitud número…» |
| `request_id` | Unir las líneas de una misma petición en todas las piezas |

**Los niveles, sin exagerar.** `DEBUG` es para desarrollar: en producción genera volumen (y costo) enorme. `INFO` para los eventos normales importantes. `WARNING` para algo raro que el sistema manejó. `ERROR` para algo que falló y alguien debería revisar.

### El identificador de la petición

El primer componente que recibe la petición (el balanceador, el API Gateway) le asigna un identificador único y lo pasa a los demás en una cabecera. Cada pieza lo escribe en sus registros y lo devuelve en la respuesta. En la nube:

- **AWS:** el Application Load Balancer agrega `X-Amzn-Trace-Id`. API Gateway tiene su `requestId`.
- **Google Cloud:** el balanceador agrega `X-Cloud-Trace-Context`.
- **Estándar:** W3C Trace Context define la cabecera `traceparent`, que usan OpenTelemetry y la mayoría de herramientas modernas.

Mostrarle el identificador al usuario («si el problema sigue, comparte este código: 7f3a9c2e41d0») ahorra horas de búsqueda.

### Métricas

Hay tres tipos básicos:

| Tipo | Qué hace | Ejemplo |
| --- | --- | --- |
| **Contador** | Solo sube. Se usa para contar eventos | Peticiones atendidas, errores |
| **Medidor** (*gauge*) | Sube y baja. Un valor en este momento | Conexiones abiertas, memoria usada |
| **Histograma** | Cuenta cuántos valores cayeron en cada rango | Cuántas peticiones tardaron menos de 0,1 s, de 0,25 s, de 0,5 s… |

Con un contador se calcula una **tasa** (`rate`: cuántos por segundo en el último minuto). Con un histograma se calcula un **percentil**.

**Por qué percentiles y no promedios.** Si 90 peticiones tardan 0,1 s y 10 tardan 5 s, el promedio es 0,59 s: parece bien. El **p95** (el 95 % tardó menos que esto) es 5 s: el 10 % de los usuarios está sufriendo. Las alertas de lentitud se escriben con p95 o p99.

**Cuidado con las etiquetas.** En Prometheus cada combinación de etiquetas es una serie distinta. Si pones como etiqueta algo que tiene millones de valores (el id de la solicitud, el correo del usuario), el sistema de métricas se llena. Eso se llama **cardinalidad alta**. Por eso la API de Villa Nube usa la ruta **con plantilla** (`/solicitudes/<id_solicitud>`) y no la ruta real.

### Trazas

Una **traza** es el recorrido de una petición. Está formada por **tramos** (*spans*): cada tramo es un paso con nombre, inicio, duración y un padre. En Villa Nube:

```text
POST /solicitudes            ████████████████████████████  13 ms
  validar_solicitud          █                               0 ms
  guardar_solicitud           ███████████████████████████   12 ms
    CREATE (PostgreSQL)                   █                  0,4 ms
    INSERT (PostgreSQL)                              █       0,7 ms
```

Cuando una petición pasa por varios servicios, la traza los une gracias a la cabecera `traceparent`: eso es la **traza distribuida**. Dos advertencias:

- **Solo ves lo instrumentado.** Si el balanceador no envía tramos, no aparece. Una traza que «se corta» puede ser una falla… o una brecha de instrumentación.
- **Muestreo.** En sistemas grandes no se guardan todas las trazas (sería carísimo): se guarda, por ejemplo, el 1 %, más todas las que tuvieron error.

## 3 · OpenTelemetry

**OpenTelemetry** (OTel) es un estándar abierto para **producir** telemetría: bibliotecas para cada lenguaje, un formato común (OTLP) y un **colector** que recibe, procesa y reenvía. Su gran ventaja: instrumentas tu código **una vez** y envías los datos a donde quieras (Grafana, Datadog, AWS X-Ray, Google Cloud Trace…) cambiando configuración, no código.

En Villa Nube, la API usa OpenTelemetry así:

1. `FlaskInstrumentor` crea un tramo por cada petición HTTP, sin tocar las rutas.
2. `PsycopgInstrumentor` crea un tramo por cada consulta a PostgreSQL.
3. Dos tramos se escriben a mano (`validar_solicitud`, `guardar_solicitud`) para separar los pasos del negocio.
4. Si existe la variable `OTEL_EXPORTER_OTLP_ENDPOINT`, los envía por OTLP. Si no existe, no hace nada.

El contenedor `grafana/otel-lgtm` del laboratorio trae todo junto para practicar: un colector de OpenTelemetry, **Tempo** (trazas), **Loki** (registros), **Prometheus** (métricas) y **Grafana** (pantallas). En producción cada pieza se opera por separado o se usa un servicio administrado.

## 4 · Alertas que sirven

### Síntomas, no causas

Una alerta que despierta a alguien debe hablar de lo que **siente el usuario**: «radicar falla», «radicar está lenta». Las causas posibles (CPU alta, memoria, disco) son útiles en el tablero para investigar, pero como alertas de página generan ruido: a veces la CPU sube y nadie lo nota.

Google popularizó **cuatro números dorados** para un servicio:

| Número | Pregunta | En Villa Nube |
| --- | --- | --- |
| **Latencia** | ¿Cuánto tarda? (separando las exitosas de las fallidas) | p95 de radicar |
| **Tráfico** | ¿Cuánto trabajo hay? | Peticiones por segundo |
| **Errores** | ¿Cuántas fallan? | % de 5xx |
| **Saturación** | ¿Qué tan lleno está? | (no lo medimos hoy: conexiones a la base de datos, por ejemplo) |

Hay dos variantes populares de la misma idea: **RED** (*Rate, Errors, Duration*) para servicios y **USE** (*Utilization, Saturation, Errors*) para recursos como discos o servidores.

### Anatomía de una alerta

```yaml
- alert: RadicarConErrores
  expr: (errores 5xx de radicar en el último minuto) / (todas las radicaciones) > 0.05
  for: 30s                          # debe cumplirse 30 s seguidos (en producción: 2 a 10 min)
  labels:
    severidad: pagina               # pagina = ahora · ticket = en horario laboral
  annotations:
    resumen: "Más del 5 % de las radicaciones fallan"
    runbook: "runbooks/RB-01-radicar-falla-o-lenta.md"
```

- **Umbral:** porcentaje o percentil, no un conteo suelto. «Hubo un 500» no dice nada si hubo un millón de peticiones.
- **Duración (`for`):** evita que un pico de dos segundos despierte a alguien. Muy larga, y los usuarios esperan media hora antes de que alguien se entere.
- **Severidad:** decide si interrumpe a una persona ahora o se atiende mañana.
- **Runbook:** si nadie sabe qué hacer cuando suena, la alerta no ayuda.

**La ausencia de datos.** ¿Qué pasa si no llega ninguna petición? `errores / total` es «0 dividido 0», que no es un número, y la alerta no suena. Puede ser de noche (bien) o puede ser que nada llegue a la API (muy mal). Por eso existen alertas específicas para «nadie está usando el servicio en horario de oficina». En CloudWatch se decide con `treat_missing_data`: tratar la falta de datos como bueno, como malo o como «no sé».

**Fatiga de alertas.** Un equipo que recibe decenas de alertas al día deja de leerlas. Si una alerta suena mucho, hay tres caminos honestos: arreglar lo que falla, cambiarla a ticket o borrarla porque no le importa al usuario. Subir el umbral para que «no moleste» no es uno de ellos.

### SLI y SLO (un adelanto del nivel avanzado)

- **SLI** (*indicador de nivel de servicio*): un número que mide lo que siente el usuario. «Porcentaje de radicaciones exitosas en menos de 1 s».
- **SLO** (*objetivo de nivel de servicio*): la meta para ese número. «El 99 % de las radicaciones del mes, exitosas en menos de 1 s».
- **Presupuesto de error:** lo que queda entre el 100 % y el SLO (el 1 %). Mientras haya presupuesto, se puede desplegar con tranquilidad; si se agota, se prioriza la estabilidad.

## 5 · Responder a un incidente

### El runbook

Un **runbook** es el procedimiento escrito para responder a una alerta. Bueno es el que puede seguir alguien que **no** escribió el código, a las 3 a. m., con sueño. Tiene: cómo confirmar el síntoma, cómo ubicar el problema (con una tabla «si ves esto, ve aquí»), una acción **segura** de recuperación, cómo verificar que se arregló y cuándo escalar. Se prueba como cualquier otra cosa: provocando la falla y pidiéndole a otra persona que lo siga.

### Síntoma, evidencia, hipótesis, decisión

Durante un incidente es fácil saltar a conclusiones. Una disciplina sencilla:

1. **Síntoma:** lo que siente el usuario, sin interpretar. «El 50 % de las radicaciones devuelve 500».
2. **Evidencia:** qué señal lo muestra, de qué fuente y a qué hora.
3. **Hipótesis:** qué crees que lo causa **y qué evidencia la contradiría**. Busca esa evidencia.
4. **Decisión:** qué haces, por qué y cómo vas a saber si funcionó.

### Correlación no es causalidad

Dos señales que cambian al mismo tiempo pueden tener una causa común, o ser casualidad. Preguntas que ayudan:

- ¿Qué pasó **primero**? (Y ¿los relojes de las dos fuentes están en la misma zona horaria?)
- Si A causara B, ¿qué **más** debería verse? (Si el respaldo causara errores, fallarían todas las copias que usan esa base de datos.)
- ¿B sigue cuando A termina?

### Revisión sin culpables

Después del incidente se escribe un **registro** (o *postmortem*): línea de tiempo, causa, lo que no se pudo ver y qué se cambia. Se escribe **sin culpables**: el objetivo es entender qué permitió que pasara (un cambio manual sin registro, una alerta que no existía), no a quién señalar. Si el informe busca culpables, la próxima vez nadie contará lo que hizo.

### Arreglar en el archivo, no a mano

Si el arreglo cambia una configuración, debe quedar en el archivo (Compose, Terraform, el manifiesto de Kubernetes) y en Git. Un arreglo hecho entrando al servidor crea **deriva** (*drift*): el archivo dice una cosa y la realidad otra, y el próximo despliegue puede deshacer el arreglo sin que nadie lo note.

## 6 · Cuánto cuesta y qué se guarda

**Costo.** Los servicios administrados cobran por volumen. En CloudWatch Logs, por ejemplo, se paga por GB que entra y por GB guardado al mes; las métricas personalizadas y las alarmas cobran por mes. Un servicio que escribe en `DEBUG` el cuerpo completo de cada petición puede costar más en registros que en servidores. Decisiones que bajan el costo: niveles de registro sensatos, **retención** limitada (14 o 30 días para registros operativos), muestreo de trazas y convertir los registros frecuentes en métricas.

**Datos personales.** Un registro es un lugar más donde se guardan datos. En Colombia, la Ley 1581 de 2012 regula el tratamiento de datos personales: guardarlos implica responder por ellos. Reglas prácticas:

- No escribas nombres, documentos, correos, teléfonos, claves ni tokens. Escribe identificadores internos.
- No registres el cuerpo completo de las peticiones.
- Define cuánto tiempo se guardan los registros y quién puede leerlos.

## 7 · Lo mismo en cada nube

| Concepto | Laboratorio | AWS | Azure | Google Cloud |
| --- | --- | --- | --- | --- |
| Registros centralizados | `docker compose logs` | CloudWatch Logs | Azure Monitor Logs (Log Analytics) | Cloud Logging |
| Buscar en registros | `scripts/registros.sh` | CloudWatch Logs Insights | KQL en Log Analytics | Logs Explorer |
| Métricas | Prometheus | CloudWatch Metrics (o Amazon Managed Service for Prometheus) | Azure Monitor Metrics | Cloud Monitoring |
| Alertas | Reglas de Prometheus | Alarmas de CloudWatch | Alertas de Azure Monitor | Políticas de alertas |
| A quién avisar | (la terminal) | SNS | Grupos de acciones | Canales de notificación |
| Trazas | OpenTelemetry + Tempo | AWS X-Ray (acepta OpenTelemetry) | Application Insights | Cloud Trace |
| Pantallas | Grafana | CloudWatch Dashboards (o Amazon Managed Grafana) | Azure Workbooks / Grafana administrado | Cloud Monitoring dashboards |
| Detección de anomalías | (no) | Anomaly detection en alarmas | Alertas dinámicas | Alertas por pronóstico |

El reto opcional `clases/clase-08/aws-opcional` escribe en Terraform el grupo de registros, tres filtros de métrica, tres alarmas (una con detección de anomalías), un tema de SNS y dos consultas guardadas de Logs Insights.

## 8 · Preguntas para comprobar

1. Una alerta de lentitud usa el promedio de los últimos 15 minutos. Nombra dos problemas.
2. ¿Por qué no se debe usar el id de la solicitud como etiqueta de una métrica de Prometheus?
3. Una traza muestra `POST /solicitudes` de 3 s, pero sus tramos hijos suman 0,2 s. ¿Qué puede estar pasando?
4. ¿Qué diferencia hay entre una alerta de severidad «página» y una de severidad «ticket»? Da un ejemplo de cada una en tu proyecto.
5. La base de datos escribe en hora de Colombia y la API en UTC. Un error de la API a las 22:41 y un evento de la base de datos a las 17:45, ¿cuál fue primero?

**Respuestas.** (1) El promedio esconde a los usuarios lentos, y 15 minutos de espera son 15 minutos de usuarios sufriendo antes de que alguien se entere. (2) Porque cada valor distinto crea una serie nueva: con millones de solicitudes, millones de series, y Prometheus se queda sin memoria. Para eso están los registros. (3) Hay tiempo que ningún tramo mide: un paso sin instrumentar (por ejemplo, una espera o una llamada a un servicio que no envía trazas). Es una brecha de instrumentación, no necesariamente una falla. (4) Página interrumpe a alguien ahora mismo porque el usuario está afectado («radicar falla»); ticket se atiende en horario laboral porque todavía no afecta al usuario («una de las dos copias está caída»). (5) El error de la API: las 22:41 UTC son las 17:41 en Colombia, cuatro minutos antes de las 17:45.

## Para leer más (fuentes oficiales)

- OpenTelemetry · documentación y conceptos: https://opentelemetry.io/docs/concepts/
- Prometheus · reglas de alerta: https://prometheus.io/docs/prometheus/latest/configuration/alerting_rules/
- Prometheus · histogramas y percentiles: https://prometheus.io/docs/practices/histograms/
- Google SRE Book · *Monitoring Distributed Systems* (los cuatro números dorados): https://sre.google/sre-book/monitoring-distributed-systems/
- AWS · Alarmas de CloudWatch y detección de anomalías: https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Anomaly_Detection.html
- W3C Trace Context: https://www.w3.org/TR/trace-context/

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
