# Clase 8 · Guía del estudiante y ejercicios

Telemetría, alertas y respuesta a incidentes · Nube Intermedio · Semana 4. No necesitas experiencia previa con monitoreo: vamos paso a paso, todo corre en tu computador con **Docker Compose** y no necesitas cuenta de nube.

## Antes de empezar

### El problema de hoy

En la Clase 7 diagnosticaste una falla con `tres-preguntas.sh`: entraste a la red, probaste el nombre, la puerta y el permiso. Funcionó porque **sabías** que algo fallaba y **podías** entrar. En la vida real casi nunca es así:

- Son las 3 a. m. y nadie está mirando. ¿Quién se entera de que radicar está fallando? Hoy: **la ciudadana que llama al día siguiente**.
- Hay dos copias de la API, diez, cien. ¿A cuál entras?
- La falla duró 10 minutos y ya pasó. ¿Qué quedó para investigar?

Hoy respondemos tres preguntas:

1. **¿Qué pasó con esta petición?** Seguirla por todas las piezas con su identificador, sin entrar a ningún contenedor.
2. **¿Cómo me entero sin estar mirando?** Con una alerta que hable de lo que siente el ciudadano y que diga qué hacer.
3. **Cuando suena, ¿qué hago?** Seguir un runbook, separar lo que veo de lo que supongo y no confundir «pasó al mismo tiempo» con «lo causó».

### La idea central: tres señales

Un sistema observable deja tres tipos de rastro. Cada uno responde una pregunta distinta:

![Las tres señales de Villa Nube](img/tres-senales.png)

- **Registros (logs):** una línea por cada cosa que pasó. Responden *«¿qué le pasó a esta petición?»*. Hoy son líneas JSON con un `request_id`.
- **Métricas:** números que se cuentan todo el tiempo. Responden *«¿cuántas fallan y cuánto tardan, en general?»*. Hoy las recoge **Prometheus**.
- **Trazas:** el recorrido de una petición por dentro, paso a paso, con su tiempo. Responden *«¿en qué paso se fue el tiempo?»*. Hoy son **opcionales**, con OpenTelemetry y Grafana.

En AWS los registros y las métricas viven en **CloudWatch** y las trazas en **X-Ray**; en Google Cloud, en **Cloud Logging**, **Cloud Monitoring** y **Cloud Trace**. Hoy usamos herramientas de código abierto porque la idea es la misma y no cuesta nada.

### Te llevas

- Villa Nube con registros JSON, métricas en Prometheus y **tres alertas** que hablan del ciudadano.
- Un **incidente controlado** resuelto con un runbook, y la diferencia entre «lenta», «caída» y «una copia menos».
- El **incidente del martes** reconstruido con evidencia: síntoma, evidencia, hipótesis y decisión.
- En tu proyecto: una **señal** ligada a tu criterio de aceptación, una alerta (aplicada o diseñada), un **runbook** que otra persona siguió y tu cuarta decisión escrita (`ADR-004`).

**Cómo vamos a trabajar.** Primero lo hace el profesor, luego lo haces con él y después en tu proyecto. Al final, la **Mesa del arquitecto**: ¿cuánto observar? ¿qué no debe quedar en un registro? ¿qué hago si una IA me dice «sube el umbral»? Si algo falla, copia en el chat el comando que escribiste y la primera línea que dice `Error`.

### Alistamiento (antes de la clase)

- [ ] Tienes la carpeta del curso actualizada: en `estudia-nube`, `git pull`. Debe aparecer `clases/clase-08`.
- [ ] Docker Desktop está abierto y `bash scripts/verificar-instalacion.sh` (desde `clases/clase-08`) termina con `Todo listo para la Clase 8.`
- [ ] Descargaste las imágenes (tarda unos minutos la primera vez; mejor en casa que en clase):

```bash
cd estudia-nube/clases/clase-08/laboratorio
docker compose pull balanceador base-datos prometheus
docker compose build
```

- [ ] Apagaste los laboratorios de clases anteriores: `docker ps` no debe mostrar nada usando los puertos 8080 ni 9090. Si sale algo de la Clase 7: `cd ../../clase-07/laboratorio && docker compose down`.
- [ ] Leíste **«Observabilidad en 10 minutos»** (justo abajo) y respondiste sus cuatro preguntas.
- [ ] Opcional: Platzi M6 · Observabilidad avanzada y alertas.
- [ ] Opcional, solo si quieres ver trazas y tu equipo tiene buena memoria (8 GB o más): `docker pull grafana/otel-lgtm:0.11.10` (cerca de 1 GB).

**No puedo usar Docker.** Usa **Codespaces** (la guía está en `docs/guia-codespaces.md`). Si tampoco funciona, haz la clase con las **salidas guardadas** en `ejercicios/salidas/`: son lo que mostró la terminal en un ensayo real de toda la clase, incidentes incluidos. Cada ejercicio te dice cuál leer. Escribe en tu evidencia «analizado con salidas guardadas»: es válido. Los ejercicios 5 y 6 no necesitan Docker.

### Observabilidad en 10 minutos (léelo antes de la clase)

Si nunca has monitoreado un sistema, esta sección es para ti. Son seis ideas. Al final hay cuatro preguntas. Si quieres más ejemplos y el equivalente en AWS, Azure y Google Cloud, lee la guía temática `docs/guia-observabilidad.md`.

**1 · Monitorear no es lo mismo que observar**

**Monitorear** es vigilar lo que ya sabes que puede fallar: «¿la página responde?». **Observar** es poder responder preguntas que no anticipaste: «¿por qué solo algunas radicaciones tardan 3 segundos?». Para lo primero basta una prueba. Para lo segundo necesitas que el sistema **deje rastro** con suficiente detalle.

**2 · Un registro que sirve es un registro que se puede filtrar**

Compara dos líneas que dicen lo mismo:

```text
2026-12-01 22:46:12 ERROR no se pudo guardar la solicitud de Ana María Pérez
{"hora":"2026-12-01T22:46:12.773Z","nivel":"ERROR","instancia":"api-2","evento":"error_inesperado","request_id":"7f3a9c2e41d0","detalle":"cannot execute INSERT in a read-only transaction"}
```

La primera la lee una persona, de una en una, y trae el nombre de una ciudadana (un dato personal que no debería estar ahí). La segunda se puede **filtrar**: «muéstrame todo lo de `api-2` con `nivel` ERROR» o «todo lo del `request_id` 7f3a9c2e41d0». A eso se le llama **registro estructurado**.

**3 · El identificador de la petición une las piezas**

El balanceador le pone a cada petición un identificador (`X-Request-ID`) y se lo pasa a la API. Las dos escriben ese identificador en sus registros. Si una ciudadana te dice «me salió el código 7f3a9c2e41d0», buscas ese texto y ves **todo** lo que le pasó, en todas las piezas. Sin el identificador, tendrías que adivinar por la hora.

**4 · Una métrica es un número que se cuenta siempre**

La API lleva la cuenta de cuántas peticiones atendió, con qué código y cuánto tardó cada una. **Prometheus** le pregunta cada 5 segundos («¿cuánto llevas?») y guarda la respuesta. Con eso calcula:

- **Peticiones por segundo:** cuánto trabajo hay.
- **% de errores:** de cada 100 peticiones, cuántas fallaron por culpa del sistema (código 5xx). Un **400** no cuenta: es el ciudadano que escribió mal un dato.
- **Percentil 95 (p95):** el 95 % de las peticiones tardó menos que este número. Es mejor que el **promedio**: si 9 de cada 10 ciudadanos esperan 0,1 s y 1 de cada 10 espera 5 s, el promedio dice 0,6 s (todo bien) y el p95 dice 5 s (alguien está sufriendo).

Una métrica es barata (es un número) pero **agregada**: te dice *cuánto*, no *a quién*. Por eso se combina con los registros.

**5 · Una alerta es una pregunta que se hace sola, cada pocos segundos**

«¿Más del 5 % de las radicaciones del último minuto fallaron?». Si la respuesta es sí durante 30 segundos seguidos, la alerta **suena**. Tiene tres estados: `inactive` (todo bien), `pending` (se cumple, pero esperando los 30 s) y `firing` (suena). Esperar evita que un pico de un segundo despierte a alguien.

Una alerta buena habla de lo que **siente el usuario** («radicar falla»), no de una causa posible («la CPU subió»), y dice **qué hacer**: el **runbook**, un procedimiento escrito que cualquiera del equipo puede seguir.

**6 · Que pasen al mismo tiempo no quiere decir que una cause la otra**

A las 5:45 p. m. arrancó el respaldo de la base de datos y a las 5:46 sonó la alerta. ¿El respaldo causó los errores? Quizás. O quizás los errores ya venían desde las 5:40 y nadie lo vio. Antes de concluir, se busca **evidencia que podría contradecir** la sospecha: si el respaldo fuera la causa, ¿fallarían las dos copias o solo una?

**Comprueba que entendiste** (las respuestas están al final de la guía)

1. Una ciudadana reporta «me salió error». ¿Qué dato te ahorra más tiempo si te lo da: la hora aproximada o el código que apareció en pantalla? ¿Por qué?
2. En un minuto hubo 200 radicaciones: 190 con código 201, 6 con código 400 y 4 con código 503. ¿Cuál es el % de errores del sistema?
3. La alerta «la CPU pasa del 80 %» sonó a las 3 a. m. y los ciudadanos no notaron nada. ¿Qué le falta a esa alerta?
4. Prometheus no tiene datos de radicaciones del último minuto. ¿Eso quiere decir que radicar está funcionando bien?

### Las 9 palabras de hoy

| Palabra | Qué significa | En Villa Nube |
| --- | --- | --- |
| Telemetría | Los datos que un sistema emite sobre sí mismo para que lo observen desde afuera | Registros, métricas y (opcional) trazas |
| Registro estructurado | Una línea por evento, en un formato que se puede filtrar (JSON) | `{"evento":"peticion","estado":500,...}` |
| `request_id` | Identificador único de una petición, que viaja por todas las piezas | `X-Request-ID: 7f3a9c2e41d0` |
| Métrica | Un número que se cuenta todo el tiempo | `villa_peticiones_total`, `villa_duracion_segundos` |
| Percentil 95 (p95) | El 95 % de las peticiones tardó menos que este valor | «p95 radicar = 1 680 ms» |
| Traza y tramo | El recorrido de una petición por dentro; cada paso es un tramo con su tiempo | `POST /solicitudes` → `validar_solicitud` → `guardar_solicitud` |
| Alerta | Una condición que se revisa sola y avisa cuando se cumple un tiempo | `RadicarConErrores`, `RadicarLenta`, `CopiaDeApiCaida` |
| Runbook | El procedimiento escrito para responder a una alerta | `runbooks/RB-01-radicar-falla-o-lenta.md` |
| Incidente | Una interrupción o degradación del servicio que hay que atender | «Radicar falla en api-2 desde las 22:40» |

### Los comandos de hoy

Todos se escriben desde `clases/clase-08` (los de `docker compose`, desde `clases/clase-08/laboratorio`).

| Comando | Qué hace | ¿Cambia algo? |
| --- | --- | --- |
| `docker compose up -d --build` | Enciende el laboratorio | **Sí** |
| `docker compose ps` | Lista los contenedores, su estado y sus puertos | No |
| `bash scripts/seguir-peticion.sh` | Radica una solicitud y muestra todo lo que se escribió sobre ella | Radica una de prueba |
| `bash scripts/registros.sh FILTRO` | Busca en los registros: `"estado>=500"`, `instancia=api-2`, `nivel=ERROR` | No |
| `bash scripts/trafico.sh 60` | Simula ciudadanos usando Villa Nube durante 60 segundos | Radica solicitudes de prueba |
| `bash scripts/metricas.sh` | Las cuatro cifras de Prometheus, en total y por copia | No |
| `bash scripts/alertas.sh` | Qué alertas están sonando | No |
| `bash scripts/provocar-incidente.sh lenta` | Provoca un incidente controlado (`lenta`, `copia`, `base-datos`, `ninguno`) | **Sí** |
| `docker compose down` | Apaga el laboratorio (`-v` borra también los datos) | **Sí** |

En el navegador: **Prometheus** en `http://localhost:9090` (pestañas *Query* y *Alerts*).

### El laboratorio

Está en `clases/clase-08` del repositorio del curso, github.com/dlemusg/Estud-IA-Nube-Int. Es un caso inventado: no uses datos personales reales.

| Carpeta | Qué tiene |
| --- | --- |
| `villa-nube/` | La API de Trámites 1.0.0, ahora con registros JSON, `/metrics` y trazas opcionales. La regla de negocio no cambia |
| `laboratorio/` | `compose.yaml`, el `balanceador/` que pone el `request_id`, `prometheus/` con sus **alertas**, `trazas.yaml` (opcional) y los `incidentes/` |
| `scripts/` | Seguir una petición, registros, tráfico, métricas, alertas, incidentes, trazas y el ensayo completo |
| `runbooks/` | Los dos runbooks de Villa Nube |
| `ejercicios/` | El incidente del martes, las alertas ruidosas, la propuesta de la IA y las **salidas guardadas** |
| `proyectos/` | Los proyectos de práctica detrás de un borde que escribe registros JSON, y código para que tu aplicación también los escriba |
| `plantillas/` | Tu evidencia del día, la plantilla de runbook y el registro de incidente |
| `adr/` | El ejemplo `ADR-004` de Villa Nube |
| `aws-opcional/` | Lo mismo en AWS con Terraform: CloudWatch Logs, filtros de métrica, alarmas y SNS |

## Ejercicio 1 · ¿Cómo te enteras?

*En parejas · apertura · 5 minutos.*

**Qué vas a aprender:** que un sistema que funciona no es lo mismo que un sistema del que te puedes enterar cuando deja de funcionar.

Es martes, 5:49 p. m. Llega este ticket a la mesa de ayuda de Villa Nube: *«Intenté radicar tres veces y las tres me salió "Error interno". En la pantalla aparecía un código: 7f3a9c2e41d0. Mi vecina sí pudo radicar»*.

**Paso 1.** ¿Cuándo empezó el problema? ¿Cómo lo sabrías con lo que tenías en la Clase 7? ______________________

**Paso 2.** «Mi vecina sí pudo». ¿Qué te dice eso sobre dónde está la falla? ______________________

**Paso 3.** Escribe tres cosas que te gustaría **poder ver** en este momento, sin entrar a ningún contenedor. ______________________

**Para entender.** Fíjate en lo que escribiste en el paso 3. Probablemente es una mezcla de «qué le pasó a **esta** petición» (registros), «¿le pasa a mucha gente?» (métricas) y «¿desde cuándo?» (las dos). Al final de la clase vas a resolver este mismo ticket con evidencia, en el ejercicio 5.

## Ejercicio 2 · Sigue conmigo: Villa Nube deja rastro

*Individual, al mismo tiempo que el profesor · 25 minutos.* Marca la casilla cuando veas el resultado.

**Qué vas a aprender:** a seguir una petición por su identificador, a leer las cuatro cifras de un servicio y a ver las alertas en calma.

**Paso 1 · Enciende el laboratorio**

```bash
cd estudia-nube/clases/clase-08/laboratorio
docker compose up -d --build
docker compose ps
```

- [ ] Ves cinco servicios: `balanceador`, `api-1`, `api-2`, `base-datos` y `prometheus`, todos `Up`.
- [ ] En `PORTS`, el balanceador dice `0.0.0.0:8080->8080/tcp` y Prometheus dice `127.0.0.1:9090->9090/tcp`.

```text
SERVICE       STATUS                    PORTS
api-1         Up 6 seconds (healthy)    8080/tcp
api-2         Up 6 seconds (healthy)    8080/tcp
balanceador   Up Less than a second     80/tcp, 0.0.0.0:8080->8080/tcp, [::]:8080->8080/tcp
base-datos    Up 10 seconds (healthy)   5432/tcp
prometheus    Up 10 seconds (healthy)   127.0.0.1:9090->9090/tcp
```

**Para entender · el `127.0.0.1` de Prometheus.** Es la lección de la Clase 7: Prometheus ve todo el sistema, así que solo **tu computador** puede entrar a él. Los usuarios entran por el balanceador (`0.0.0.0`). Fíjate también que el balanceador responde `404` si alguien pide `/metrics` desde afuera: las métricas son para Prometheus, que entra por la red interna.

**Paso 2 · Las pruebas de siempre**

```bash
cd ..
URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh
```

- [ ] P1 a P4 pasan (`✔`). Hoy la aplicación no cambia: cambia lo que **deja ver**.

**Paso 3 · Sigue una petición**

```bash
bash scripts/seguir-peticion.sh
```

```text
== 1 · Radico una solicitud y le pongo nombre a la petición: prueba-164342-20670 ==
  Respuesta: HTTP/1.1 201 CREATED
  X-Version: 1.0.0
  X-Request-ID: prueba-164342-20670
  X-Atendido-Por: 172.20.0.3:8080
== 2 · Todo lo que se escribió sobre la petición prueba-164342-20670 ==
  hora (UTC)   quién        evento                 estado  tiempo     detalle
  16:43:42.186 api-2        solicitud_radicada                        id_solicitud=53288495-527a-4221-a0f1-fe399e28587d guardar_ms=19.1
  16:43:42.187 api-2        peticion               201     19.8 ms    ruta=/solicitudes
  16:43:42     balanceador  peticion POST          201     21 ms      copia=172.20.0.3:8080 ruta=/solicitudes
```

- [ ] Ves **tres líneas** con el mismo `request_id`: dos de la API (`solicitud_radicada` y `peticion`) y una del `balanceador`.
- [ ] La respuesta trajo la cabecera `X-Request-ID` con el mismo valor: eso es lo que la ciudadana vería como «código».

**Para entender · cómo leer las líneas.** Se leen de arriba abajo. La API **guardó** la solicitud (`guardar_ms`: lo que tardó en escribir en la base de datos), luego **respondió** (`peticion`, con su código y su tiempo total) y al final el balanceador anotó **qué copia** atendió (por su dirección IP) y cuánto tardó de punta a punta. La diferencia entre el tiempo del balanceador y el de la API es el camino entre ellos. Y fíjate en lo que **no** aparece: el nombre de la ciudadana. El identificador de la solicitud basta para investigar.

**Predice antes de ver.** Si radicas otra vez, ¿la atenderá la misma copia? ______________________

**Paso 4 · Un día normal, en números**

```bash
bash scripts/trafico.sh 45
bash scripts/metricas.sh
```

```text
  Último minuto, solo rutas de solicitudes (las sondas de salud no cuentan)
  copia    ¿arriba?  peticiones/s  % errores 5xx  p95 radicar 
  api-1    sí        2.30          0 %            24 ms       
  api-2    sí        2.30          0 %            24 ms       
  TOTAL              4.60          0 %            24 ms       
```

- [ ] Las dos copias dicen `¿arriba? sí`, con `% errores 5xx` en 0 y un `p95 radicar` de pocos milisegundos.
- [ ] El tráfico recibió algunos `400`. ¿Por qué no aparecen como errores en las métricas? ______________________

**Para entender · de dónde salen los números.** Abre `http://localhost:9090/targets`: Prometheus muestra las dos copias de la API y cuándo les preguntó por última vez. Lo que lee es **texto plano**, así:

```text
# HELP villa_peticiones_total Peticiones atendidas por la API
# TYPE villa_peticiones_total counter
villa_peticiones_total{estado="200",metodo="GET",ruta="/salud"} 7.0
villa_peticiones_total{estado="200",metodo="GET",ruta="/listo"} 1.0
villa_peticiones_total{estado="201",metodo="POST",ruta="/solicitudes"} 64.0
villa_peticiones_total{estado="422",metodo="POST",ruta="/solicitudes"} 1.0
villa_peticiones_total{estado="400",metodo="POST",ruta="/solicitudes"} 12.0
villa_peticiones_total{estado="200",metodo="GET",ruta="/solicitudes"} 60.0
villa_duracion_segundos_bucket{le="0.025",metodo="POST",ruta="/solicitudes"} 76.0
villa_duracion_segundos_bucket{le="0.05",metodo="POST",ruta="/solicitudes"} 77.0
villa_duracion_segundos_bucket{le="0.1",metodo="POST",ruta="/solicitudes"} 77.0
villa_duracion_segundos_bucket{le="0.25",metodo="POST",ruta="/solicitudes"} 77.0
villa_duracion_segundos_bucket{le="0.5",metodo="POST",ruta="/solicitudes"} 77.0
villa_duracion_segundos_bucket{le="1.0",metodo="POST",ruta="/solicitudes"} 77.0
villa_duracion_segundos_bucket{le="2.0",metodo="POST",ruta="/solicitudes"} 77.0
villa_duracion_segundos_bucket{le="5.0",metodo="POST",ruta="/solicitudes"} 77.0
```

Cada línea es un contador: «llevo 87 POST a `/solicitudes` con código 201». Los `bucket` cuentan cuántas peticiones tardaron **menos de** cierto tiempo (`le` = *less or equal*). Con eso Prometheus calcula el p95 sin guardar cada petición.

**Paso 5 · Las alertas en calma**

```bash
bash scripts/alertas.sh
```

```text
  alerta             estado    severidad  desde (UTC)  resumen
  RadicarConErrores  inactive  pagina                  Más del 5 % de las radicaciones fallan con error del servidor
  RadicarLenta       inactive  pagina                  Radicar tarda más de 1 segundo (percentil 95)
  CopiaDeApiCaida    inactive  ticket                  La copia … no responde
```

- [ ] Las tres alertas están en `inactive`. Ábrelas también en `http://localhost:9090/alerts`.
- [ ] Abre `laboratorio/prometheus/alertas.yml` y encuentra, en cada alerta, las **cuatro preguntas**: qué siente el usuario, cuánto y por cuánto tiempo, qué tan urgente, qué hacer.

**Piensa como arquitecto.** `CopiaDeApiCaida` tiene severidad `ticket` y las otras dos `pagina`. ¿Por qué una copia caída no despierta a nadie a las 3 a. m.? ¿En qué caso debería? ______________________

> **Sin Docker:** `ejercicios/salidas/01-arranque.txt` a `08-registros-normal.txt`.

## Ejercicio 3 · Tres señales, tres preguntas

*En parejas · 10 minutos.*

**Qué vas a aprender:** a elegir la señal según la pregunta, y a reconocer lo que cada una **no** te dice.

Para cada pregunta, marca la señal que la responde mejor y escribe el comando o la pantalla que usarías.

| # | Pregunta | Registros | Métricas | Trazas | Comando o pantalla |
| --- | --- | --- | --- | --- | --- |
| 1 | ¿Qué le pasó a la petición 7f3a9c2e41d0? | | | | |
| 2 | ¿Cuántas radicaciones fallaron en la última hora? | | | | |
| 3 | ¿Las fallas son de una copia o de las dos? | | | | |
| 4 | Radicar tarda 3 s: ¿se va el tiempo validando o guardando? | | | | |
| 5 | ¿Desde qué hora empezaron los errores? | | | | |
| 6 | ¿Qué decía exactamente el error de la base de datos? | | | | |
| 7 | ¿Cuántos ciudadanos radican a las 10 a. m. de un lunes normal? | | | | |

**Para entender.** Las métricas son baratas y responden «cuánto» en segundos, pero no guardan el detalle. Los registros guardan el detalle, pero cuestan más (cada línea se guarda y se paga) y hay que saber qué buscar. Las trazas muestran el recorrido interno, pero **solo de lo que está instrumentado**: si una pieza no envía trazas, ese tramo no existe en la pantalla, aunque haya pasado. En la práctica se usan juntas: la **métrica** te avisa, el desglose **por copia** te dice dónde, el **registro** te dice qué.

**Una trampa.** Durante 10 minutos Prometheus no tiene datos de radicaciones. ¿Qué tres explicaciones distintas puede tener eso? ¿Alguna es buena noticia? ______________________

## Ejercicio 4 · Incidente controlado con runbook

*En parejas · 30 minutos.* Una persona **opera** (escribe los comandos) y la otra **registra** (anota hora, señal y decisión en `plantillas/registro-de-incidente.md`). En el incidente 2 cambian de rol.

**Qué vas a aprender:** a responder una alerta siguiendo un runbook, a ir del número agregado al detalle y a arreglar **volviendo al archivo**, no a mano.

**Incidente 1 · «lenta» (15 minutos)**

**Paso 1.** Provoca el incidente y genera tráfico en segundo plano. **No mires** qué hace el script: en la vida real nadie te avisa.

```bash
bash scripts/provocar-incidente.sh lenta
bash scripts/trafico.sh 180 &
```

**Paso 2.** Espera la alerta. Cada 20 segundos:

```bash
bash scripts/alertas.sh
```

- [ ] `RadicarLenta` pasa de `inactive` a `pending` y luego a `firing`. Anota la hora de cada cambio.

```text
  alerta             estado    severidad  desde (UTC)  resumen
  RadicarConErrores  inactive  pagina                  Más del 5 % de las radicaciones fallan con error del servidor
🔔RadicarLenta       firing    pagina     16:45:05     Radicar tarda más de 1 segundo (percentil 95)
                     → runbook: runbooks/RB-01-radicar-falla-o-lenta.md
  CopiaDeApiCaida    inactive  ticket                  La copia … no responde
```

**Paso 3.** Abre `runbooks/RB-01-radicar-falla-o-lenta.md` y **síguelo**, paso a paso, sin saltarte ninguno. El paso 2 te pide:

```bash
bash scripts/metricas.sh
```

```text
  Último minuto, solo rutas de solicitudes (las sondas de salud no cuentan)
  copia    ¿arriba?  peticiones/s  % errores 5xx  p95 radicar 
  api-1    sí        1.49          0 %            24 ms       
  api-2    sí        0.83          0 %            1940 ms     
  TOTAL              2.32          0 %            1821 ms     
```

**Predice antes de ver.** El `TOTAL` dice que radicar está lenta. ¿Qué esperas ver por copia? ______________________

- [ ] Por copia, una tiene el p95 alto y la otra no. ¿Cuál? ______

**Para entender · un p95 estimado.** Prometheus no guarda cada petición: cuenta cuántas cayeron en cada rango del histograma (hasta 1 s, hasta 2 s…) y estima el percentil dentro del rango. Por eso dice 1 940 ms aunque cada radicación lenta tardó unos 1 520 ms: sabe que está entre 1 y 2 segundos. Para una alerta basta; para medir con precisión, mira los registros.
- [ ] `RadicarConErrores` **no** suena. Lento no es lo mismo que caído: todas las radicaciones terminan bien, solo que tarde.

**Paso 4.** El runbook te manda a los registros de esa copia:

```bash
bash scripts/registros.sh evento=solicitud_radicada
```

```text
  16:45:32.912 api-1        solicitud_radicada                        id_solicitud=… guardar_ms=15.9
  16:45:33.272 api-1        solicitud_radicada                        id_solicitud=… guardar_ms=14.6
  16:45:33.647 api-1        solicitud_radicada                        id_solicitud=… guardar_ms=22.5
  16:45:34.021 api-1        solicitud_radicada                        id_solicitud=… guardar_ms=16.5
  16:45:34.382 api-1        solicitud_radicada                        id_solicitud=… guardar_ms=15.3
  16:45:36.250 api-2        solicitud_radicada                        id_solicitud=… guardar_ms=1517.1
  16:45:38.121 api-2        solicitud_radicada                        id_solicitud=… guardar_ms=1517.2
  … 101 líneas más antiguas no se muestran
```

- [ ] `guardar_ms` es alto solo en una copia: el tiempo se va **guardando**, no validando.
- [ ] Siguiendo el runbook, descubriste **qué cambió** en esa copia (paso 3 del runbook): ______________________

**Paso 5.** Arregla como dice el runbook: volviendo a lo que dice el archivo.

```bash
bash scripts/provocar-incidente.sh ninguno
```

Espera uno o dos minutos con el tráfico corriendo y verifica (paso 5 del runbook): `metricas.sh` y `alertas.sh`.

**Para entender · por qué no se arregla a mano.** La copia lenta tenía una configuración que **no estaba** en `compose.yaml`. Si la hubieras arreglado entrando al contenedor, el archivo seguiría diciendo una cosa y la realidad otra. Eso es la **deriva** (*drift*) que viste en Terraform en la Clase 5: el próximo `docker compose up` o `terraform apply` puede deshacer tu arreglo, o el problema puede volver sin que nadie sepa por qué. El arreglo que vale es el que queda **en el archivo y en Git**.

**Incidente 2 · «copia» (10 minutos).** Cambien de rol.

```bash
bash scripts/provocar-incidente.sh copia
bash scripts/trafico.sh 90
```

- [ ] `CopiaDeApiCaida` suena, con severidad `ticket`.
- [ ] El tráfico terminó **sin ningún 5xx**: los ciudadanos no lo notaron.

```text
Enviando peticiones a http://localhost:8080 durante 70 s (radicar, consultar y algunas con datos malos)…
Tráfico terminado. Códigos recibidos: 200×153 201×153 400×30
(200/201 = bien · 400 = el ciudadano se equivocó · 5xx = falló el sistema · 000 = no hubo respuesta)
```

Sigan `runbooks/RB-02-copia-caida.md` y recuperen: `bash scripts/provocar-incidente.sh ninguno`.

**Piensa como arquitecto.** Ningún ciudadano notó la copia caída. ¿Para qué sirve entonces esta alerta? Si la quitaras, ¿qué pasaría el día que la segunda copia también cayera? ______________________

**Incidente 3 · «base-datos» (para casa).** `bash scripts/provocar-incidente.sh base-datos`, tráfico y `RB-01`. ¿Qué alerta suena ahora? ¿Qué dice el `detalle` del registro de error? ¿Qué paso del runbook te manda a la Clase 7?

> **Sin Docker:** `ejercicios/salidas/09` a `11` (lenta), `12` a `14` (copia) y `15` a `18` (base de datos y recuperación).

## Ejercicio 5 · El incidente del martes

*En grupos de 3 · 20 minutos.* No necesitas Docker.

**Qué vas a aprender:** a reconstruir lo que pasó con evidencia, a desconfiar de las coincidencias y a reconocer lo que **no** puedes ver.

Abre `ejercicios/incidente-del-martes/`. Están los registros del balanceador, de `api-1`, de `api-2` y de la base de datos principal, el ticket del ejercicio 1, el chat del equipo, el registro de cambios y el inventario. En el chat, Ana dice: *«¡Es el respaldo!»*. Luis propone cancelar el respaldo y subir el umbral de la alerta a 50 %.

**Paso 1 · El ticket (5 minutos).** Sigue el código de la ciudadana:

```bash
grep 7f3a9c2e41d0 ejercicios/incidente-del-martes/*.log
```

¿Qué copia la atendió? ¿Qué dice el error? (Pista: el inventario te dice qué copia es `10.0.1.12`.) ______________________

**Paso 2 · ¿Desde cuándo y dónde? (5 minutos).**

```bash
bash scripts/registros.sh --martes "estado>=500"
bash scripts/registros.sh --martes instancia=api-1 "estado>=500"
```

¿A qué hora (UTC) fue el **primer** error? ¿Hay errores en `api-1`? ______________________

**Paso 3 · ¿Es el respaldo? (5 minutos).** Busca en `base-datos-principal.log` cuándo empezó el respaldo (`pg_dump`). **Cuidado con la hora:** el inventario dice en qué zona horaria escribe cada pieza. Pásala a UTC. ______________________

Ahora responde con evidencia:

- ¿El primer error fue antes o después del respaldo? ______
- Si el respaldo fuera la causa, ¿fallarían las dos copias o solo una? ¿Qué muestran los registros? ______
- ¿Siguieron los errores cuando terminó el respaldo? ______

**Paso 4 · La línea de tiempo (5 minutos).** Completa en grupo:

| Hora (UTC) | Qué pasó | Dónde lo viste |
| --- | --- | --- |
| | Primer error en radicar | |
| | Empieza el respaldo | |
| | Suena la alerta | |
| | api-1 se reinicia | |
| | Termina el respaldo | |
| | Juan devuelve api-2 a la base principal | |
| | Último error | |

Y el resumen: **síntoma** → **evidencia** → **hipótesis** (y la descartada) → **decisión**.

**Para entender · tres trampas del martes.**

1. **La coincidencia.** El respaldo y la alerta casi coinciden, pero los errores empezaron **antes**, solo en una copia, y siguieron **después**. Una causa compartida (la base de datos) afectaría a las dos copias.
2. **El reloj.** La base de datos escribe en hora de Colombia y las demás piezas en UTC. Si no conviertes, las horas parecen decir otra cosa. Cuando los relojes o los identificadores no permiten correlacionar, **se anota esa limitación** antes de contar una historia.
3. **Lo que no se ve.** La réplica no envía registros y el reinicio de `api-1` no dejó ninguna línea que diga por qué. No hay evidencia de que tenga que ver… ni de que no. Eso también va en el informe: *«lo que no pudimos ver»*.

**Piensa como arquitecto.** El cambio de Juan no estaba en el registro de cambios ni en ningún archivo. ¿Qué de lo que viste en las Clases 4 y 5 (pipeline, infraestructura como código) habría hecho visible ese cambio? ¿Qué le responderías a Luis sobre subir el umbral a 50 %? ______________________

## Ejercicio 6 · Una alerta que sirva

*En parejas · 15 minutos.* No necesitas Docker.

**Qué vas a aprender:** a reconocer una alerta que hace ruido, una que llega tarde y una que nunca va a sonar.

Abre `ejercicios/alertas/alertas-ruidosas.yml`. Son cuatro alertas escritas con buena intención. Para cada una:

| Alerta | ¿Habla del usuario o de una causa? | ¿Cuándo suena sin razón? | ¿Cuándo calla cuando debería sonar? | Tu versión (en palabras) |
| --- | --- | --- | --- | --- |
| `CualquierError500` | | | | |
| `CpuAlta` | | | | |
| `RadicarLentaPromedio` | | | | |
| `RadicarConErrores` (50 %) | | | | |

**La lista de la alerta que sirve:**

- [ ] Habla de lo que **siente el usuario**, no de una causa posible.
- [ ] Usa un **porcentaje o un percentil**, no un conteo suelto ni un promedio.
- [ ] Tiene un **tiempo de espera** (`for`) que evita los picos, pero no tan largo que los usuarios esperen media hora.
- [ ] Dice qué tan **urgente** es: página (ahora) o ticket (en horario laboral).
- [ ] Trae su **runbook**. Si nadie sabe qué hacer cuando suena, no es una alerta: es un susto.

Cuando terminen, comparen con `ejercicios/alertas/alertas-mejoradas.yml`: es **una** respuesta posible, no la única.

**Para entender · el ruido cuesta.** Un equipo que recibe 30 alertas al día deja de leerlas: es la **fatiga de alertas**. Cuando llega la importante, se pierde entre las demás. Por eso, si una alerta suena demasiado, la pregunta no es «¿cómo la callo?» sino «¿por qué falla tanto?» o «¿de verdad hay que despertar a alguien por esto?».

## Ejercicio 7 · Tu proyecto: una señal, una alerta, un runbook

*Individual o en equipo · 30 minutos.*

**Qué vas a aprender:** a hacer observable tu proyecto con lo mínimo que sirve, y a comprobar que otra persona puede responder a una falla con tu runbook.

Copia `plantillas/observacion.md` como `docs/observacion-clase-08.md` en tu proyecto. Sigue estos pasos:

**Paso 1 · La señal de tu criterio de aceptación (parte 1).** Vuelve a tu criterio de la Clase 2 (por ejemplo, «un pedido se registra en menos de 2 segundos»). ¿Qué señal te dice si se cumple? Puede ser el código y el tiempo de una ruta, o un evento de negocio (`pedido_creado`).

**Paso 2 · Que tu proyecto deje rastro (parte 2).** Hay dos niveles; con el primero basta.

- **Nivel 1, sin tocar tu código.** Pon tu proyecto detrás de un borde que escribe una línea JSON por petición, con su `request_id`:

  ```bash
  cd clases/clase-08/proyectos
  cp mi-proyecto.plantilla.yaml mi-proyecto.yaml    # cambia las dos líneas marcadas con ←
  docker compose -f mi-proyecto.yaml up -d --build
  curl -i -H "X-Request-ID: mi-prueba-1" http://localhost:8080/
  docker compose -f mi-proyecto.yaml logs borde | grep mi-prueba-1
  ```

  Los tres proyectos de práctica ya tienen el suyo: `mercado-raices.yaml`, `bici-barrio.yaml` y `biblioteca-barrio.yaml`.

- **Nivel 2, tu aplicación también escribe.** En `proyectos/nivel-2/` hay código para Flask (`registro_json.py`) y para Express (`registro-json.js`). Son tres líneas en tu aplicación; las instrucciones están al inicio de cada archivo. Agrega un evento de negocio (sin datos personales).

**Paso 3 · Tu alerta (parte 3).** Escríbela respondiendo las cuatro preguntas. Puede quedar como **diseño** (en palabras, o con la misma forma de `alertas.yml`): eso es válido si lo declaras. Si la configuras y la ves sonar, márcala como **aplicada**.

**Paso 4 · La falla controlada y el runbook (parte 4).** Escribe un runbook corto con `plantillas/plantilla-runbook.md`. Provoca una falla acotada en tu proyecto (por ejemplo, `docker compose -f mi-proyecto.yaml stop app` o una variable de entorno mal escrita). **Otra persona** sigue tu runbook sin tu ayuda. Anota en qué paso se trabó y corrígelo.

**Paso 5 · Los límites (parte 5).** ¿Qué parte de tu proyecto **no** observas hoy? Escríbelo: una dependencia sin registros, una base de datos de la que no sabes nada. Que algo no haya avisado no quiere decir que esté bien.

**Paso 6 · Sube a GitHub** tu `docs/observacion-clase-08.md`, tu runbook y tu archivo de Compose.

> **Sin Docker:** `ejercicios/salidas/19-proyectos.txt` muestra los tres proyectos de práctica detrás del borde. Tu señal, tu alerta y tu runbook se hacen igual; la falla controlada, márcala como «diseño».

## Ejercicio 8 · Mesa del arquitecto

*En grupos · 20 minutos.* Platzi te enseña **cómo** se configura OpenTelemetry, CloudWatch o Loki. Esta mesa es para discutir **cuánto observar, qué guardar, quién responde y cuánto cuesta**. No hay una respuesta única: gana el mejor argumento.

**Parte A · ¿Cuánto observar? (8 minutos)**

1. **Antes de hablar**, vota en el chat para cada caso: **1** (registros del balanceador y una prueba de salud cada minuto), **2** (registros JSON + métricas + alertas con runbook, como hoy), **3** (todo lo de 2 + trazas distribuidas y una plataforma de observabilidad).
2. En tu grupo, defiendan su elección con al menos **tres criterios** de las tarjetas.
3. Una persona hace de **gerente** («¿cuánto cuesta al mes y quién lo mira?») y otra de **la persona de turno** («¿me van a despertar por esto?»).

| Caso | Mi voto | El voto del grupo y su mejor argumento |
| --- | --- | --- |
| **1.** Villa Nube: dos copias de la API y una base de datos; alcaldía pequeña; nadie de turno en la noche | | |
| **2.** Una billetera digital: 40 microservicios, millones de transacciones al día, equipo de guardia 24/7 | | |
| **3.** Biblioteca La Esquina: un catálogo estático | | |

**Tarjetas de criterios:** quién responde y a qué hora · cuántas piezas tiene el sistema · costo por GB de registros · cuánto tiempo hay que guardarlos · qué datos personales pasan por ahí · qué pasa si nadie se entera.

**Para la discusión.** En la nube los registros se cobran **por GB que entra** y **por GB guardado**, y las alarmas por mes. Un sistema que escribe el cuerpo de cada petición en DEBUG puede costar más en registros que en servidores. Y lo que se guarda también se puede filtrar: un registro con nombres y documentos es una base de datos personal sin protección.

**Parte B · Lo que no debe quedar en un registro (4 minutos)**

Revisa los registros de hoy (`bash scripts/registros.sh`). ¿Encuentras algún dato personal? Ahora piensa en tu proyecto: ¿qué campos **nunca** deberían quedar en un registro? En Colombia, la **Ley 1581 de 2012** protege los datos personales: guardar un dato implica responder por él. ______________________

**Parte C · La propuesta de la IA (5 minutos)**

Abran `ejercicios/ia/propuesta-de-la-ia.md`. Un asistente de IA propone siete cambios «rápidos» para un equipo con alertas ruidosas y registros inútiles. Para cada uno decidan **aceptar**, **ajustar** o **rechazar**. Completen la frase: *«Antes de aceptar un cambio de observabilidad que sugiere una IA, yo compruebo ______ y nunca acepto ______»*.

Y una pregunta más: CloudWatch y otras plataformas ofrecen **detección de anomalías**, una IA que aprende el patrón normal y avisa cuando algo se sale. ¿La pondrías en lugar de las alertas de hoy, o además? ¿Qué le falta a una alerta que dice «algo raro pasa» sin decir qué siente el usuario?

**Parte D · Tu cuarta decisión escrita (3 minutos)**

Copia la plantilla de la Clase 5 (`clases/clase-05/adr/plantilla-adr.md`) como `docs/adr/ADR-004.md` en tu proyecto y escribe: **¿cómo se observa tu proyecto y por qué así?** Mira el ejemplo `adr/ADR-004-ejemplo-villa-nube.md`. Basta con tres opciones, una decisión y dos consecuencias.

## Ejercicio 9 · Exit ticket y preparación para la Clase 9

*Individual · 5 minutos.* Responde en el formulario o por chat privado al profesor.

1. En una frase: ¿qué te dice una métrica que no te dice un registro, y al revés?
2. ¿Por qué el percentil 95 es mejor que el promedio para una alerta de lentitud?
3. El respaldo y la alerta del martes coincidieron. ¿Qué evidencia descartó al respaldo?
4. ¿Qué fue lo más difícil hoy?

**Antes de la Clase 9**

- [ ] Hiciste el **incidente 3** («base-datos») con el runbook y lo anotaste en tu registro de incidente.
- [ ] Tu `docs/observacion-clase-08.md`, tu runbook y tu `ADR-004` están en GitHub.
- [ ] En la parte 6 de tu evidencia escribiste **qué evidencia** deberá poder seguir otra persona en la auditoría.
- [ ] Apaga el laboratorio cuando no lo uses: `cd laboratorio && docker compose down`.
- [ ] Platzi: termina M6 · Observabilidad avanzada.

En la Clase 9 hacemos **auditoría y portafolio**: otra persona intenta arrancar tu proyecto desde cero, siguiendo solo tu README, y revisa una afirmación de confiabilidad hasta su prueba. No agregues más paneles ni más herramientas: asegúrate de que lo que ya tienes se puede **reproducir y explicar**.

## Comandos, problemas frecuentes y retos

**Los comandos de Villa Nube, de corrido**

```bash
cd clases/clase-08
bash scripts/verificar-instalacion.sh
cd laboratorio && docker compose up -d --build && cd ..
URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh
bash scripts/seguir-peticion.sh
bash scripts/trafico.sh 45
bash scripts/metricas.sh
bash scripts/alertas.sh
bash scripts/provocar-incidente.sh lenta        # luego copia, base-datos y ninguno
bash scripts/registros.sh "estado>=500"
bash scripts/registros.sh --martes "estado>=500"
cd laboratorio && docker compose down   # -v borra también los datos
```

**Consultas para pegar en Prometheus** (`http://localhost:9090` → *Query* → pestaña *Graph*)

```text
sum by (copia) (rate(villa_peticiones_total{ruta=~"/solicitudes.*"}[1m]))
histogram_quantile(0.95, sum by (le, copia) (rate(villa_duracion_segundos_bucket{metodo="POST", ruta="/solicitudes"}[1m])))
sum by (estado) (rate(villa_peticiones_total[1m]))
up{job="api"}
```

**Si algo falla**

| Lo que pasa | Qué revisar |
| --- | --- |
| `Bind for 0.0.0.0:8080 failed: port is already allocated` | Otro laboratorio está encendido (seguramente el de la Clase 7). `docker ps` y apágalo con `docker compose down` en su carpeta |
| `Bind for 127.0.0.1:9090 failed` | Algo usa el puerto 9090. `docker ps`; si es otro Prometheus, apágalo |
| `metricas.sh` o `alertas.sh` dicen `No pude hablar con Prometheus` | `docker compose ps prometheus`. Si no está `healthy`, `docker compose logs prometheus` |
| `metricas.sh` dice `sin datos` en todo | No ha habido tráfico en el último minuto. Corre `bash scripts/trafico.sh 45` y repite |
| `Unable to find image 'villa-nube:clase-08'` | Los scripts usan la imagen de la API para leer los datos. Enciende el laboratorio con `--build` una vez |
| La alerta no pasa de `pending` | Le falta tráfico o tiempo: necesita 30 s seguidos cumpliendo la condición. Deja `trafico.sh` corriendo |
| La alerta no se apaga después de arreglar | Mira el **último minuto**: necesita un minuto de tráfico sano. Corre `trafico.sh 60` |
| `seguir-peticion.sh` no muestra la línea del balanceador | Espera un segundo y vuelve a correrla con el identificador: `bash scripts/seguir-peticion.sh prueba-…` |
| `trafico.sh &` sigue escribiendo en la terminal | Es normal: termina solo. Para detenerlo antes: `kill %1` |
| En Git Bash: `the input device is not a TTY` | Agrega `-T` después de `exec`, o usa `winpty docker compose exec …` |
| Todo va muy lento | Cierra minikube y los otros laboratorios. Con trazas, el laboratorio necesita cerca de 2 GB más de memoria |

**Retos opcionales, si terminas antes**

- **Trazas con OpenTelemetry.** Enciende el laboratorio con trazas:

  ```bash
  cd laboratorio
  docker compose -f compose.yaml -f trazas.yaml up -d --build
  cd ..
  bash scripts/ver-traza.sh
  ```

  ```text
  Radico una solicitud (request_id traza-164420-18713)…
trace_id: 4e13cb8c3f6bcb2f5857e2d2bf45f4a4
  tramo                              copia     empieza      dura  0 ─────────────── 18 ms
  POST /solicitudes                  api-2       0.0ms    17.9ms  ██████████████████████████████
  validar_solicitud                  api-2       0.6ms     0.0ms   █
  guardar_solicitud                  api-2       0.7ms    16.6ms   ███████████████████████████
  CREATE                             api-2       9.8ms     0.6ms                  █
  INSERT                             api-2      16.1ms     1.0ms                             █
  ```

  Abre `http://localhost:3000` → *Explore* → *Tempo* → *Search*, y busca `service.name = api-tramites`. Ahora provoca el incidente lento con trazas encendidas (`docker compose -f compose.yaml -f trazas.yaml -f incidentes/lenta.yaml up -d api-2`) y repite `ver-traza.sh` hasta que atienda `api-2`:

  ```text
  Radico una solicitud (request_id traza-164437-3945)…
trace_id: fe7fab71008d8bd65a5e66218c61053b
  tramo                              copia     empieza      dura  0 ─────────────── 1518 ms
  POST /solicitudes                  api-2       0.0ms  1517.7ms  ██████████████████████████████
  validar_solicitud                  api-2       0.6ms     0.0ms  █
  guardar_solicitud                  api-2       0.7ms  1516.3ms  █████████████████████████████
  CREATE                             api-2       8.5ms     0.5ms  █
  INSERT                             api-2    1515.6ms     1.0ms                               █
  ```

  ¿En qué tramo se fue el tiempo? Mira bien: `guardar_solicitud` dura 1,5 s, pero entre `CREATE` e `INSERT` hay un hueco que **ningún tramo** mide (es el retraso artificial del laboratorio). Una traza solo muestra lo instrumentado: un hueco así puede ser una espera, una llamada sin instrumentar o un servicio que no envía trazas. ¿Qué otros tramos **no** aparecen (el balanceador, por ejemplo) y por qué? Esa es la frontera de lo instrumentado.
- **Escribe una alerta nueva.** Agrega a `laboratorio/prometheus/alertas.yml` una alerta para «consultar una solicitud tarda más de 500 ms (p95)». Recarga Prometheus sin reiniciarlo: `curl -X POST http://localhost:9090/-/reload`. ¿Aparece en `/alerts`?
- **Lo mismo en AWS.** `aws-opcional/` tiene el grupo de registros, los filtros de métrica, las tres alarmas (una con detección de anomalías) y el tema de SNS en Terraform. Sin cuenta: `bash sin-cuenta/plan-sin-cuenta.sh tu-usuario`. ¿Por qué la alarma de anomalías usa `treat_missing_data = "breaching"` y las otras no?
- **Más a fondo.** `docs/guia-observabilidad.md`: los tres pilares, los cuatro números dorados, SLI y SLO, OpenTelemetry por dentro, costos y retención, y su equivalente en AWS, Azure y Google Cloud.
- Ayuda a otra persona de tu sala: explicar es la mejor forma de aprender.

**Respuestas de «Observabilidad en 10 minutos»**

1. El código: es el `request_id`. Con él encuentras exactamente sus líneas en todas las piezas. Con la hora aproximada tendrías que revisar todas las peticiones de ese rato y adivinar cuál era la suya.
2. 2 %: 4 de 200. Los 400 son errores del ciudadano (datos mal escritos), no del sistema.
3. Le falta hablar del usuario: la CPU alta es una causa posible, no un síntoma. Si los ciudadanos no notan nada, no hay que despertar a nadie. Y le falta el runbook: ¿qué haría quien la recibe?
4. No. Puede ser que nadie esté radicando (de noche), que nada llegue a la API (el balanceador o el DNS fallan antes) o que Prometheus no esté pudiendo leer las métricas. La ausencia de una señal no demuestra que todo esté bien.

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
