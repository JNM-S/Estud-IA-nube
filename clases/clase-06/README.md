# Clase 6 · Guía del estudiante y ejercicios

Actualización, salud y reversión con Kubernetes · Nube Intermedio · Semana 3. No necesitas experiencia previa con Kubernetes: vamos paso a paso, todo corre en tu computador con **minikube** y no necesitas cuenta de nube. Para profundizar en cualquier tema de hoy, usa la **Guía de Kubernetes** del curso (`docs/guia-kubernetes.md`).

## Antes de empezar

### El problema de hoy

En la Clase 5 cambiaste la versión de Villa Nube en Terraform y el plan dijo `-/+` (reemplazar): el contenedor viejo se apagó **antes** de que el nuevo estuviera listo. Durante esos segundos nadie atendía. Y si la versión nueva hubiera venido con un error, todos los usuarios lo habrían visto al mismo tiempo, sin que nada lo detuviera.

En un proyecto real eso pasa todo el tiempo: el equipo publica versiones varias veces por semana y, tarde o temprano, una viene mal. La pregunta no es si va a fallar una versión, sino **qué pasa cuando falla**. Hoy respondemos dos preguntas que se hace cualquier equipo antes de publicar:

1. **¿Cómo actualizo sin apagar el servicio?**
2. **Si la versión nueva falla, ¿cómo me doy cuenta y cómo vuelvo a la anterior?**

### Por qué Kubernetes

Para responderlas usamos **Kubernetes**, la plataforma más usada en la industria para operar contenedores. Hace por ti tres cosas que hasta ahora hacías a mano:

- **Mantiene varias copias** de tu servicio. Si una se cae, crea otra sin que nadie lo pida.
- **Actualiza de a poco.** Enciende una copia de la versión nueva, espera a que esté lista y solo entonces apaga una vieja. Si la nueva nunca queda lista, se detiene.
- **Recuerda las versiones anteriores.** Volver atrás es un comando.

La idea central es la misma de Terraform: **declaras lo que quieres** («3 copias de `villa-nube:1.0.0`») y la plataforma trabaja para que sea verdad. La diferencia es que Terraform compara solo cuando corres `apply`, y Kubernetes compara **todo el tiempo**.

![Lo que escribes y lo que Kubernetes crea](img/objetos.png)

### Te llevas

- Villa Nube corriendo en Kubernetes con 3 réplicas y su base de datos.
- Una actualización que se detiene sola (1.1.0), otra que tienes que detener tú (1.2.0), y sus reversiones.
- Tu proyecto con una actualización y una reversión registradas: es tu evidencia del día.
- Tu segunda decisión de arquitectura escrita (`ADR-002`).

**Cómo vamos a trabajar.** Primero lo hace el profesor, luego lo haces con él y después en tu proyecto. Al final, la **Mesa del arquitecto**: ¿Kubernetes para todo? ¿Dejarías que una IA decida cuándo revertir? Si algo falla, copia en el chat el comando que escribiste y la primera línea que dice `Error`.

### Alistamiento (antes de la clase)

- [ ] Hiciste la guía de instalación de minikube (`docs/guia-minikube.md`) y `bash scripts/verificar-instalacion.sh` termina con `Todo listo para la Clase 6.`
- [ ] Construiste las imágenes: `bash scripts/construir-imagenes.sh` (desde `clases/clase-06`).
- [ ] Tienes la carpeta del curso actualizada: en `estudia-nube`, `git pull`. Debe aparecer `clases/clase-06`.
- [ ] Sabes cuál es la **versión estable** de tu proyecto (lo pedimos al cierre de la Clase 5).
- [ ] Opcional: Platzi M3 · Despliegue y la parte de Kubernetes de M2.

**No pude instalar minikube.** Usa **Codespaces** (crea uno nuevo: el de clases anteriores no trae minikube). Si tampoco funciona, haz la clase con las **salidas guardadas** en `ejercicios/salidas/`: son lo que mostró la terminal en un ensayo real de toda la clase. Cada ejercicio te dice cuál leer. Escribe en tu evidencia «analizado con salidas guardadas»: es válido.

### Las 8 palabras de hoy

| Palabra | Qué significa | En Villa Nube |
| --- | --- | --- |
| Clúster | Las máquinas donde Kubernetes pone a correr tus contenedores | minikube: un clúster de una sola máquina dentro de tu Docker |
| Pod | La unidad más pequeña: uno o más contenedores que viven y mueren juntos, con su propia dirección IP | `villa-nube-6cc8b64b4c-8qldx` con el contenedor `api` |
| Deployment | «Quiero N copias de esta imagen, y así se actualizan» | `villa-nube`: 3 réplicas de `villa-nube:1.0.0` |
| Réplica | Cada copia igual de un pod | 3 réplicas: si una muere, las otras siguen atendiendo |
| Service | Un nombre y una puerta fija que reparte las peticiones entre los pods **listos** | `villa-nube` (para los usuarios) y `villa-nube-db` (para la API) |
| Readiness | La pregunta «¿puedes recibir tráfico?» | `/listo`: ¿la base de datos responde? |
| Liveness | La pregunta «¿estás vivo?» | `/salud`: ¿el proceso responde? |
| Rollout | Una actualización del Deployment, con su historial | `kubectl rollout status`, `history`, `undo` |

### Cómo leer lo que muestra `kubectl get pods`

Vas a escribir este comando decenas de veces. Cada columna responde una pregunta:

```text
NAME                          READY   STATUS    RESTARTS   AGE
villa-nube-6cc8b64b4c-8qldx   1/1     Running   0          5s
```

| Columna | Qué te dice | Qué buscar |
| --- | --- | --- |
| `NAME` | Deployment + versión de la plantilla (`6cc8b64b4c`) + identificador del pod | Si cambia el bloque del medio, ese pod es de otra versión |
| `READY` | Contenedores listos / contenedores del pod | `1/1` recibe tráfico; `0/1` está vivo pero no recibe tráfico |
| `STATUS` | En qué etapa está | `Running` bien; `ErrImageNeverPull`, `CrashLoopBackOff` o `Pending` son problemas |
| `RESTARTS` | Cuántas veces Kubernetes reinició el contenedor | Si sube, algo lo está matando: revisa la liveness o los registros |
| `AGE` | Hace cuánto existe | Un pod con pocos segundos es nuevo: alguien (o Kubernetes) lo creó |

### Los comandos de hoy

| Comando | Qué hace | ¿Cambia algo? |
| --- | --- | --- |
| `kubectl apply -f archivo.yaml` | Crea o actualiza lo que dice el archivo | **Sí** |
| `kubectl get pods` | Lista los pods y si están listos | No |
| `kubectl describe pod NOMBRE` | El detalle y los **eventos** de un pod (por qué no está listo) | No |
| `kubectl logs NOMBRE` | Lo que el contenedor escribió | No |
| `kubectl set image deployment/villa-nube api=villa-nube:1.2.0` | Cambia la versión: empieza una actualización | **Sí** |
| `kubectl rollout status deployment/villa-nube` | Espera y dice si la actualización terminó bien | No |
| `kubectl rollout history deployment/villa-nube` | Las versiones por las que ha pasado | No |
| `kubectl rollout undo deployment/villa-nube` | Vuelve a la versión anterior | **Sí** |
| `minikube service villa-nube --url` | La dirección para entrar desde tu computador | No |

### El laboratorio

Está en `clases/clase-06` del repositorio del curso, github.com/dlemusg/Estud-IA-Nube-Int. Es un caso inventado: no uses datos personales reales.

| Carpeta | Qué tiene |
| --- | --- |
| `villa-nube/` | La API de Trámites (la misma de la Clase 4) con las cuatro versiones del laboratorio |
| `k8s/` | `01-base-de-datos.yaml` (ya hecho, no se modifica) y `02-villa-nube.yaml` (la API) |
| `scripts/` | Verificar la instalación, construir las imágenes, **observar** quién responde, un despliegue que se revierte solo y el ensayo completo |
| `ejercicios/` | El Deployment para completar, la sonda mal diseñada, el canary, el blue-green, el caso del agente de IA y las **salidas guardadas** |
| `proyectos/` | Los proyectos de práctica en Kubernetes y la plantilla para el tuyo |
| `plantillas/` | El registro de una actualización y su reversión (tu evidencia) |
| `adr/` | El ejemplo `ADR-002` de Villa Nube |

**Las versiones del laboratorio.** Son la misma API con cambios preparados para practicar. En un proyecto real nadie las marca: las fallas llegan solas.

| Versión | Qué trae | Qué pasa |
| --- | --- | --- |
| `1.0.0` | La versión estable | Funciona |
| `1.1.0` | Agrega el «canal de atención» y necesita la variable `CANAL_ATENCION` | Sin esa variable **no queda lista** |
| `1.2.0` | «Mejora» la validación de fechas | Arranca y responde `/salud` y `/listo`… pero **radicar falla** |
| `2.0.0` | Cambia el nombre de una columna en la base de datos | Funciona, pero **volver atrás ya no es tan fácil** (reto) |

## Ejercicio 1 · ¿Arrancó o funciona?

*En parejas · apertura · 5 minutos.*

**Qué vas a aprender:** que «está encendido» no es lo mismo que «funciona», y que antes de decidir hay que separar lo que sabes de lo que supones.

Una persona de la alcaldía escribe al soporte: *«Publicaron la versión nueva del portal. El contenedor está encendido y Docker dice `healthy`, pero no puedo radicar mi certificado»*.

**Paso 1.** ¿El servicio está caído o no? Escribe tu respuesta en una frase: ______________________

**Paso 2.** Completa la tabla con lo que **sí** sabemos y lo que **no**:

| Lo que sabemos | Lo que NO sabemos todavía |
| --- | --- |
| | |
| | |
| | |

**Paso 3.** ¿Qué comprobarías **antes** de decir «la versión nueva funciona»? ______________________

**Paso 4.** En tu proyecto: ¿cuál es tu **versión estable** y cómo la reconoces (etiqueta, `/salud`, otra)? ______________________

**Para entender.** `healthy` en Docker viene del `HEALTHCHECK` del Dockerfile de la Clase 3, que solo pregunta a `/salud`: «¿el proceso responde?». Esa pregunta no dice si la base de datos está disponible ni si radicar funciona. Hay tres preguntas de salud distintas y hoy las vamos a separar: **¿está vivo?**, **¿puede recibir tráfico?** y **¿hace lo que el usuario necesita?** Guarda tu lista de «lo que no sabemos»: en el ejercicio 4 vas a ver cuál de esas preguntas faltaba.

## Ejercicio 2 · Sigue conmigo: Villa Nube en Kubernetes

*Individual, al mismo tiempo que el profesor · 15 minutos.* Marca la casilla cuando veas el resultado. Trabajas en la carpeta `clases/clase-06`. Vas a necesitar **dos terminales**.

**Qué vas a aprender:** a desplegar un servicio en Kubernetes, a entrar a él desde tu computador y a ver con tus ojos el **estado deseado**.

**Paso 1 · ¿Está encendido el clúster?**

```bash
cd estudia-nube/clases/clase-06
minikube status
kubectl get nodes
```

- [ ] `kubectl get nodes` muestra `minikube   Ready`. Si dice `NotReady`, espera un minuto; si dice otra cosa, `minikube start`.

**Paso 2 · La base de datos.** Este archivo ya está hecho; léelo por encima para reconocer las piezas.

```bash
kubectl apply -f k8s/01-base-de-datos.yaml
kubectl rollout status deployment/villa-nube-db
```

- [ ] Dice `deployment "villa-nube-db" successfully rolled out`. La primera vez tarda porque descarga PostgreSQL.

El archivo crea cuatro objetos. Reconócelos:

| Objeto | Para qué | Equivale en la Clase 3 a… |
| --- | --- | --- |
| `Secret` | Usuario y clave de la base de datos, fuera de la imagen | El archivo `.env` |
| `PersistentVolumeClaim` | El disco donde viven los datos | El volumen `datos-tramites` de Compose |
| `Deployment` | Un pod con PostgreSQL | El servicio `db` de Compose |
| `Service` (`villa-nube-db`) | Un nombre fijo para que la API encuentre la base de datos | El nombre `db` en la red de Compose |

**Paso 3 · Lee el Deployment antes de aplicarlo.** Abre `k8s/02-villa-nube.yaml`. Los comentarios explican cada bloque. Encuentra:

| Busca | ¿Qué valor tiene? | ¿Qué significa? |
| --- | --- | --- |
| `replicas` | | |
| `image` | | |
| `maxUnavailable` | | |
| `readinessProbe` → `path` | | |
| `livenessProbe` → `path` | | |
| `imagePullPolicy` | | |

**Paso 4 · Aplícalo.**

```bash
kubectl apply -f k8s/02-villa-nube.yaml
kubectl get pods
```

- [ ] Después de unos segundos ves **3 pods** `villa-nube-…` con `READY 1/1` y `STATUS Running`. Si ves `0/1`, espera 15 segundos y repite `kubectl get pods`: la readiness está esperando a que la base de datos responda.

**Paso 5 · Entra al servicio.** En la **terminal 2**:

```bash
minikube service villa-nube --url
```

Copia la dirección que aparece (por ejemplo `http://127.0.0.1:54321`). En Windows y macOS esa terminal se queda «ocupada» porque es un túnel: **déjala abierta** toda la clase. Vuelve a la **terminal 1**:

```bash
export URL=http://127.0.0.1:54321          # pega TU dirección
curl $URL/salud
bash villa-nube/scripts/verificar.sh       # las pruebas de la Clase 3, ahora contra Kubernetes
```

- [ ] `/salud` muestra `"version":"1.0.0"` y un nombre de pod.
- [ ] `verificar.sh` termina con `Resultado: 5 pasaron, 0 fallaron`.

**Así se ve cuando sale bien** (ensayo real; en Linux la dirección empieza por `192.168.49.2`):

```text
P1 · El servicio está vivo e informa su versión
  ✔ /salud → 200 {"estado":"ok","pod":"villa-nube-6cc8b64b4c-vj99d","version":"1.0.0"}
P2 · El servicio está listo: su base de datos responde
  ✔ /listo → 200 {"base_de_datos":"postgresql","estado":"listo","version":"1.0.0"}
P3 · Un ciudadano radica una solicitud y puede consultarla
  ✔ POST /solicitudes → 201 (id fa89bde5-3b0f-4062-b9d0-db297ad6dbd1)
  ✔ GET /solicitudes/fa89bde5-… → 200
P4 · La regla del negocio se cumple: un documento vencido se rechaza
  ✔ documento vencido → 422

Resultado: 5 pasaron, 0 fallaron
```

**Paso 6 · ¿Quién te atiende?**

```bash
bash scripts/observar.sh $URL 12
```

- [ ] Ves 12 respuestas `200` de la versión `1.0.0`. Repite `curl $URL/salud` varias veces: el nombre del **pod** cambia. El Service reparte entre las 3 réplicas.

`observar.sh` hace una petición cada medio segundo y muestra el código HTTP y la **versión** que respondió (la lee de la cabecera `X-Version`). Con `--radicar` hace la operación del usuario en lugar de `/salud`. Lo vas a usar en todos los ejercicios.

**Paso 7 · Mata un pod.**

```bash
kubectl get pods
kubectl delete pod NOMBRE-DE-UNO-DE-LOS-PODS
kubectl get pods
```

- [ ] Aparece un pod **nuevo** con pocos segundos de edad (`AGE`). Nadie lo creó a mano.

```text
$ kubectl get pods -l app=villa-nube
NAME                          READY   STATUS    RESTARTS   AGE
villa-nube-6cc8b64b4c-8qldx   1/1     Running   0          5s     ← el reemplazo
villa-nube-6cc8b64b4c-ff5j4   1/1     Running   0          17s
villa-nube-6cc8b64b4c-hlhl4   1/1     Running   0          17s
```

Responde: ¿por qué Kubernetes creó otro? ______________________ (pista: ¿cuántas réplicas pediste?)

**Para entender.** No creaste pods: creaste un **Deployment** que dice «quiero 3». Kubernetes crea un **ReplicaSet** que se encarga de que existan exactamente 3 pods con esa plantilla, y el **Service** reparte las peticiones solo entre los que están listos. Cuando borraste uno, la realidad (2) dejó de coincidir con lo deseado (3) y Kubernetes la corrigió. Es el mismo principio de Terraform, pero en un bucle que nunca para. Por eso `observar.sh` no mostró errores: las otras dos réplicas siguieron atendiendo.

> **Para verlo con dibujos:** en otra terminal, `minikube dashboard`. Es opcional. **Sin minikube:** lee `ejercicios/salidas/01-despliegue-inicial.txt` y `02-autorreparacion.txt`.

## Ejercicio 3 · Predice antes de ver: la versión 1.1.0

*En equipos de 3 · práctica guiada · 15 minutos.* Una persona escribe los comandos y comparte pantalla; las otras dos predicen y anotan. Ten `observar.sh` corriendo en una terminal mientras actualizas.

**Qué vas a aprender:** cómo Kubernetes reemplaza las versiones de a poco, y cómo la **readiness** protege a los usuarios de una versión que no queda lista.

**Para entender antes de predecir.** Una actualización gradual (*rolling update*) cambia los pods de uno en uno. Dos números del Deployment deciden cómo:

- `maxSurge: 1`: durante la actualización puede existir **un pod de más** (4 en vez de 3).
- `maxUnavailable: 0`: **nunca** puede haber menos de 3 pods listos. No se apaga un pod viejo hasta que uno nuevo esté listo.

«Listo» lo decide la readiness: si `/listo` no responde 200, el pod nuevo existe, pero no cuenta y no recibe tráfico.

![Actualización gradual: de a un pod](img/rolling.png)

**Antes de actualizar, predigan:** la 1.1.0 necesita `CANAL_ATENCION` y nadie la configuró, así que su `/listo` responde 503.

| Pregunta | Nuestra predicción | Lo que pasó |
| --- | --- | --- |
| ¿Cuántos pods de 1.1.0 se van a crear? | | |
| ¿Se apagará algún pod de 1.0.0? | | |
| ¿Qué versión verán los usuarios? | | |
| ¿Qué dirá `kubectl rollout status`? | | |

**Ahora sí.** Terminal 1:

```bash
bash scripts/observar.sh $URL          # déjalo corriendo; Ctrl+C para terminar
```

Terminal 3 (o la 1 después de Ctrl+C):

```bash
kubectl set image deployment/villa-nube api=villa-nube:1.1.0
kubectl annotate deployment/villa-nube kubernetes.io/change-cause="1.1.0 · agrega canal de atención" --overwrite
kubectl rollout status deployment/villa-nube
```

El `annotate` escribe una frase que después aparece en el historial. Sin ella, el historial solo muestra números.

Espera. Después de unos 90 segundos, `rollout status` se rinde con `exceeded its progress deadline`. Esos 90 segundos vienen de `progressDeadlineSeconds: 90` en el Deployment.

**Investiguen por qué:**

```bash
kubectl get pods                            # ¿cuál está en 0/1?
kubectl describe pod NOMBRE-DEL-POD-NUEVO   # baja hasta Events
kubectl logs NOMBRE-DEL-POD-NUEVO           # ¿qué falta?
```

**Así se ve** (ensayo real):

```text
$ kubectl get pods -l app=villa-nube
villa-nube-6cc8b64b4c-l6pnk   1/1     Running   0     102s   ← 1.0.0
villa-nube-6cc8b64b4c-vj99d   1/1     Running   0     111s   ← 1.0.0
villa-nube-6cc8b64b4c-zcxsm   1/1     Running   0     111s   ← 1.0.0
villa-nube-9697d5664-rtzk5    0/1     Running   0     95s    ← 1.1.0, vivo pero no listo

$ kubectl describe pod villa-nube-9697d5664-rtzk5      (final de Events)
Warning  Unhealthy  Readiness probe failed: HTTP probe failed with statuscode: 503

$ kubectl logs villa-nube-9697d5664-rtzk5
ERROR Falta la variable CANAL_ATENCION: no puedo atender
"GET /listo HTTP/1.1" 503      "GET /salud HTTP/1.1" 200
```

Fíjate en la última línea: la liveness (`/salud`) responde 200 y la readiness (`/listo`) 503. Por eso el pod no se reinicia, pero tampoco recibe tráfico.

**Decidan y actúen.** Hay dos caminos: **revertir** (volver a 1.0.0) o **corregir hacia adelante** (darle la configuración que falta). Hoy revertimos:

```bash
kubectl rollout undo deployment/villa-nube
kubectl rollout status deployment/villa-nube
kubectl rollout history deployment/villa-nube
```

Si `undo` muestra un `Warning` sobre `last-applied-configuration`, es normal: avisa que el archivo y el clúster ya no dicen lo mismo (ver los retos).

- [ ] Durante todo el ejercicio, `observar.sh` mostró solo `200 · 1.0.0`.
- [ ] Después del `undo`, quedan 3 pods de 1.0.0 en `1/1`.

**Lo importante:** la **readiness** protegió a los usuarios. El pod nuevo nunca recibió tráfico y Kubernetes no apagó ningún pod viejo. Pero ojo: Kubernetes **no revirtió solo**. Se quedó detenido esperando a que alguien decidiera.

**Piensa como arquitecto.** ¿Cuándo conviene revertir y cuándo corregir hacia adelante? Revertir es más seguro cuando no entiendes la causa o cuando la corrección toma tiempo. Corregir hacia adelante tiene sentido cuando la causa es obvia y pequeña, como aquí. Escribe qué harías tú: ______________________

> **Sin minikube:** `ejercicios/salidas/03-rolling-1.1.0-se-detiene.txt` y `04-reversion-1.1.0.txt`.

## Ejercicio 4 · El error que las sondas no ven: la versión 1.2.0

*Mismos equipos, cambien quién escribe · 15 minutos.*

**Qué vas a aprender:** que una actualización puede terminar «con éxito» y aun así estar rota, y que la única forma de saberlo es probar lo que hace el usuario.

```bash
kubectl set image deployment/villa-nube api=villa-nube:1.2.0
kubectl annotate deployment/villa-nube kubernetes.io/change-cause="1.2.0 · nueva validación de fechas" --overwrite
kubectl rollout status deployment/villa-nube
```

- [ ] Esta vez dice `successfully rolled out`. Los 3 pods son de 1.2.0 y están `1/1`.

**¿Terminamos?** Comprueben las tres preguntas de salud:

```bash
curl $URL/salud                             # ¿está vivo?
curl $URL/listo                             # ¿puede recibir tráfico?
bash scripts/observar.sh $URL --radicar 8   # ¿funciona para el usuario?
bash villa-nube/scripts/verificar.sh        # la prueba de humo completa
```

| Señal | Resultado | ¿Qué nos dice? |
| --- | --- | --- |
| `rollout status` | | |
| `/salud` | | |
| `/listo` | | |
| Radicar (`--radicar`) | | |
| `verificar.sh` | | |

**Así se ve** (ensayo real):

```text
$ bash scripts/observar.sh $URL --radicar 6
04:08:56 ✘  500            versión 1.2.0
04:08:57 ✘  500            versión 1.2.0
…
Resumen (código · versión · cuántas):
  500 · 1.2.0 · 6

$ bash villa-nube/scripts/verificar.sh
  ✔ /salud → 200          ✔ /listo → 200
  ✘ POST /solicitudes → 500 Internal Server Error
Resultado: 2 pasaron, 2 fallaron
```

**Busquen la causa en los registros:**

```bash
kubectl logs -l app=villa-nube --tail=100 | grep -B3 TypeError
```

```text
  File "/app/app.py", line 172, in radicar
    antiguedad = (date.today() - fecha_txt).days
TypeError: unsupported operand type(s) for -: 'datetime.date' and 'str'
```

¿Qué línea explica el error? ______________________

![Tres preguntas de salud](img/sondas.png)

**Para entender.** Cada sonda responde **una** pregunta. `/salud` pregunta si el proceso está vivo; `/listo`, si la base de datos responde. Ninguna radica una solicitud, así que ninguna puede ver un error en la función de radicar. Kubernetes hizo exactamente lo que le pedimos y la actualización terminó bien. Lo que faltaba era la tercera pregunta: la **prueba de humo**, una operación real del usuario, corrida justo después de desplegar. Es la misma `verificar.sh` de la Clase 3.

**Decidan con la regla del equipo** y reviertan:

![Continuar, detener o revertir](img/decision.png)

```bash
kubectl rollout undo deployment/villa-nube
kubectl rollout status deployment/villa-nube
bash villa-nube/scripts/verificar.sh
```

- [ ] `verificar.sh` vuelve a pasar con 1.0.0.

**Para conversar en el equipo:** las sondas de Kubernetes dijeron que todo estaba bien. ¿Quién debió detectar este error, y en qué momento? Piensen en tres lugares: el CI de la Clase 4, la prueba de humo después de desplegar y un canary (ejercicio 8). ______________________

> **Sin minikube:** `ejercicios/salidas/05-1.2.0-error-oculto.txt` y `06-reversion-1.2.0.txt`.

## Ejercicio 5 · Completa el Deployment

*Individual · construcción · 10 minutos.*

**Qué vas a aprender:** a reconocer las piezas obligatorias de un Deployment, para poder escribir el de tu proyecto.

Abre `ejercicios/completa-el-deployment.yaml`. Tiene **8 espacios** (`____`) con una pista al lado. Llénalos **sin mirar** `k8s/02-villa-nube.yaml`; úsalo solo si te atascas. Después:

```bash
kubectl apply --dry-run=server -f ejercicios/completa-el-deployment.yaml
```

`--dry-run=server` es como `terraform plan`: Kubernetes revisa el archivo pero **no crea nada**.

- [ ] Dice `deployment.apps/villa-nube-practica created (server dry run)`.

**Para entender: las etiquetas que deben coincidir.** Un Deployment encuentra sus pods por **etiquetas**. El `selector.matchLabels` del Deployment debe coincidir con las `labels` de la plantilla del pod. Y el `selector` del Service debe coincidir con esas mismas etiquetas para enviarles tráfico. Si alguna no coincide, Kubernetes lo rechaza o, peor, el Service no encuentra a nadie.

**Errores que vas a ver**

| Mensaje | Qué significa |
| --- | --- |
| `no matches for kind "____"` | Te faltó el espacio 1: el tipo de objeto |
| `selector does not match template labels` | El espacio 4 no coincide con el `selector` |
| `cannot unmarshal string into ... int32` | Pusiste un número entre comillas, por ejemplo `"8080"` |
| `error converting YAML to JSON` | La sangría no está alineada. En YAML los espacios importan; no uses tabulador |

## Ejercicio 6 · ¿Vivo o listo? La sonda mal diseñada

*En equipos · construcción · 15 minutos.* Alguien del equipo propone: *«Hagamos que la liveness revise también la base de datos. Así es más completa»*. ¿Buena idea?

**Qué vas a aprender:** por qué cada sonda debe hacer una sola pregunta, y cómo una sonda mal diseñada convierte una falla pequeña en una grande.

**Para entender.** Las dos sondas tienen consecuencias distintas cuando fallan:

| Sonda | Si falla, Kubernetes… | Debe preguntar por… |
| --- | --- | --- |
| Readiness | Saca el pod del Service. **No lo reinicia** | Lo que el pod necesita para atender, por ejemplo la base de datos |
| Liveness | **Reinicia** el contenedor | Solo el proceso: ¿está colgado o vivo? |

Reiniciar sirve cuando el proceso se colgó. No sirve cuando el problema está **afuera**, en una dependencia.

**Primero, con las sondas correctas.** Simulen que la base de datos se cae:

```bash
kubectl scale deployment villa-nube-db --replicas=0
kubectl get pods -w          # mira las columnas READY y RESTARTS por 45 segundos; Ctrl+C para salir
```

| Pregunta | Lo que pasó |
| --- | --- |
| ¿Los pods de la API quedaron `1/1` o `0/1`? | |
| ¿Cuántos reinicios (`RESTARTS`)? | |
| ¿Qué recibe un usuario? (`curl $URL/salud`) | |

Vuelvan a encender la base de datos y esperen a que los pods queden `1/1`:

```bash
kubectl scale deployment villa-nube-db --replicas=1
kubectl get pods -w
```

**Ahora, con la propuesta del compañero.** Abran `ejercicios/sondas/liveness-mal-disenada.yaml` y lean qué cambia. **Predigan** qué pasará con `RESTARTS`: ______________________

```bash
kubectl patch deployment villa-nube --patch-file ejercicios/sondas/liveness-mal-disenada.yaml
kubectl rollout status deployment/villa-nube
kubectl scale deployment villa-nube-db --replicas=0
kubectl get pods -w          # 80 segundos; Ctrl+C para salir
```

**Así se ve** (ensayo real, 80 segundos después de apagar la base de datos):

```text
NAME                          READY   STATUS    RESTARTS      AGE
villa-nube-5445458686-4sqj9   0/1     Running   2 (21s ago)   91s
villa-nube-5445458686-cqvss   0/1     Running   2 (11s ago)   101s
villa-nube-5445458686-rbdhr   0/1     Running   2 (21s ago)   111s

Killing   pod/villa-nube-5445458686-rbdhr   Container api failed liveness probe, will be restarted
```

Con las sondas correctas, en cambio, los pods quedaron en `0/1` con `RESTARTS 0`, y volvieron solos a `1/1` segundos después de encender la base de datos.

| Pregunta | Lo que pasó |
| --- | --- |
| ¿Cuántos reinicios después de 80 segundos? | |
| ¿Reiniciar la API arregla la base de datos? | |
| ¿Qué pasaría con 50 réplicas reiniciándose a la vez contra una base de datos que intenta volver? | |

Dejen todo como estaba:

```bash
kubectl scale deployment villa-nube-db --replicas=1
kubectl rollout undo deployment/villa-nube
kubectl rollout status deployment/villa-nube
```

**Conclusión en una frase:** la liveness debe preguntar ______________________ y la readiness debe preguntar ______________________.

> **Sin minikube:** `ejercicios/salidas/08-sonda-bien-disenada.txt` y `09-sonda-mal-disenada.txt`.

## Ejercicio 7 · Tu proyecto: una actualización y una reversión

*Individual, con apoyo del equipo · construcción · 30 minutos.* Este es tu avance del día.

**Qué vas a aprender:** a llevar lo de Villa Nube a tu propio servicio y a dejar evidencia que otra persona pueda seguir.

**Paso 0 · Elige con qué trabajas.**

| Si tienes… | Haz esto |
| --- | --- |
| Tu proyecto con Dockerfile | Copia `proyectos/mi-proyecto.yaml.plantilla` como `proyectos/mi-proyecto.yaml` y reemplaza lo que está en MAYÚSCULAS |
| Un proyecto de práctica (Mercado Raíces, BiciBarrio, Biblioteca La Esquina) | Usa el archivo ya hecho en `proyectos/` |
| Tu proyecto en otra plataforma (Render, Docker, AWS…) | Haz el mismo ejercicio allá: versión estable, cambio, comprobación, reversión. La herramienta no es requisito; las preguntas sí |
| Nada funciona en tu equipo | Usa Villa Nube con 1.2.0 o lee las salidas guardadas, y escribe «simulado» en el registro |

**Paso 1 · Versión estable en Kubernetes.** Ejemplo con Mercado Raíces (cambia el nombre por el tuyo):

```bash
minikube image build -t mercado-raices:1.0.0 ../../proyectos/mercado-raices
kubectl apply --dry-run=server -f proyectos/mercado-raices.yaml
kubectl apply -f proyectos/mercado-raices.yaml
kubectl rollout status deployment/mercado-raices
minikube service mercado-raices --url          # en otra terminal; déjala abierta
```

Comprueba una **operación de usuario** (no solo `/salud`). En Mercado Raíces, crear un pedido; en BiciBarrio, prestar una bicicleta; en Biblioteca, abrir el catálogo. Mira el README de cada proyecto para el comando exacto. Mi operación de usuario es: ______________________

**Paso 2 · Una versión nueva con un cambio visible.** Cambia algo pequeño que se pueda ver (un mensaje, un campo en `/salud`, un texto del sitio). Construye la `1.1.0`:

```bash
minikube image build -t mercado-raices:1.1.0 ../../proyectos/mercado-raices
kubectl set image deployment/mercado-raices app=mercado-raices:1.1.0
kubectl annotate deployment/mercado-raices kubernetes.io/change-cause="1.1.0 · QUÉ CAMBIÉ" --overwrite
kubectl rollout status deployment/mercado-raices
```

> El nombre del contenedor en `set image` es el que dice el archivo después de `- name:` (en los proyectos de práctica es `app`; en Villa Nube es `api`).

**Paso 3 · Comprueba y decide.** ¿La versión nueva funciona para el usuario? ¿Continúas o reviertes? Aunque funcione, **ensaya la reversión**: en un incidente real no es momento de aprender el comando.

```bash
kubectl rollout undo deployment/mercado-raices
kubectl rollout status deployment/mercado-raices
kubectl rollout history deployment/mercado-raices
```

**Paso 4 · Registra.** Copia `plantillas/registro-cambio.md` en tu proyecto y llénalo. Es tu evidencia: estado anterior, cambio, comprobación, decisión, reversión y lo que la reversión **no** devuelve.

**Paso 5 · Que otra persona lo siga (5 minutos).** Intercambia tu registro con alguien del equipo. Esa persona lo lee y responde: ¿qué señal decidió la acción? ¿Qué prueba confirma que volviste? Si no puede responder, ajusta tu registro.

**Un buen registro se ve así** (extracto de ejemplo con Villa Nube):

| Señal | Qué observé | ¿Continuar, detener o revertir? |
| --- | --- | --- |
| `rollout status` | `successfully rolled out` | Continuar |
| Pods listos | 3/3 en 1.2.0 | Continuar |
| Operación de usuario | `POST /solicitudes` → 500 en 6 de 6 intentos | **Revertir** |

> **Ojo con los datos en memoria.** Mercado Raíces y BiciBarrio guardan los datos en memoria: con 2 réplicas, cada pod tiene su propia lista, y cada actualización la borra. Escríbelo en el punto 5 del registro. ¿Qué necesitarían para tener varias réplicas de verdad? (Pista: Villa Nube usa PostgreSQL.)

## Ejercicio 8 · Canary: arriesgar con pocos usuarios

*Demostración del profesor y en equipos si hay tiempo · 10 minutos.*

**Qué vas a aprender:** a limitar el daño de una versión defectuosa exponiéndola primero a una parte de los usuarios.

**Para entender.** Hay cuatro estrategias para cambiar de versión. Ninguna es la mejor siempre: cada una cambia riesgo por costo o complejidad.

![Cuatro estrategias de despliegue](img/estrategias.png)

| Estrategia | Si la versión nueva falla… | Lo que cuesta |
| --- | --- | --- |
| Recreate | Todos los usuarios lo ven, y además hubo un corte | Nada extra |
| Rolling | Lo ven todos al terminar (si la readiness no lo detecta) | Nada extra; dos versiones conviven unos segundos |
| Blue-green | Vuelves en un segundo cambiando el Service | El doble de recursos encendidos |
| Canary | Lo ve solo una parte de los usuarios | Hay que mirar el canary antes de seguir |

En el laboratorio, el canary es un segundo Deployment con 1 pod de la versión nueva. Tiene la etiqueta `app: villa-nube`, así que el Service le envía tráfico igual que a los 3 pods estables: cerca de 1 de cada 4 peticiones.

```bash
kubectl apply -f ejercicios/canary/villa-nube-canary.yaml       # 1 pod de 1.2.0 junto a los 3 de 1.0.0
kubectl get pods -L track
bash scripts/observar.sh $URL --radicar 40
```

**Así se ve** (ensayo real; los números cambian en cada corrida):

```text
NAME                                 READY   STATUS    TRACK
villa-nube-6cc8b64b4c-4jqdc          1/1     Running   estable
villa-nube-6cc8b64b4c-bpvpj          1/1     Running   estable
villa-nube-6cc8b64b4c-wc8bk          1/1     Running   estable
villa-nube-canary-867847c68d-czx4p   1/1     Running   canary

Resumen (código · versión · cuántas):
  201 · 1.0.0 · 24
  500 · 1.2.0 · 16
```

| Pregunta | Respuesta |
| --- | --- |
| ¿Qué parte de las peticiones falló? | |
| ¿De qué versión eran las que fallaron? | |
| Si esto hubiera sido un rolling a 1.2.0, ¿qué parte habría fallado? | |

Abortar el canary es borrar su Deployment: el tráfico vuelve al 100 % estable.

```bash
kubectl delete -f ejercicios/canary/villa-nube-canary.yaml
bash scripts/observar.sh $URL --radicar 10
```

**Piensa como arquitecto.** El reparto es por número de pods, no por porcentaje exacto: con 3 + 1 pods ronda el 25 %, pero varía. Para porcentajes finos (1 %, 5 %) o para enviar el canary solo a ciertos usuarios se usan herramientas como Argo Rollouts o un *service mesh*. ¿Cuánto tiempo dejarías el canary antes de decidir, y qué mirarías? ______________________

> **Sin minikube:** `ejercicios/salidas/07-canary.txt`. El blue-green está en los retos y en `10-blue-green.txt`.

## Ejercicio 9 · Mesa del arquitecto

*En grupos · 25 minutos.* Platzi te enseña **cómo** se usa Kubernetes. Esta mesa es para discutir **cuándo vale la pena, qué cuesta y quién decide**. No hay una respuesta única: gana el mejor argumento.

**Parte A · ¿Kubernetes, un servicio de contenedores o una plataforma? (10 minutos)**

1. **Antes de hablar**, vota en el chat qué usarías en cada caso: **K** (Kubernetes, gestionado como EKS, GKE o AKS), **C** (servicio de contenedores sin clúster, como ECS Fargate o Cloud Run) o **P** (plataforma, como Render o Railway).
2. En tu grupo, defiendan su elección con al menos **tres criterios** de las tarjetas.
3. Una persona hace de **gerente** (pregunta «¿cuánto cuesta y quién lo opera?») y otra de **seguridad** (pregunta «¿quién puede desplegar y cómo volvemos atrás?»).

| Caso | Mi voto | El voto del grupo y su mejor argumento |
| --- | --- | --- |
| **1.** Villa Nube: una API y una base de datos, equipo de tres personas, picos en temporada de impuestos | | |
| **2.** Una empresa de domicilios con 40 servicios, 6 equipos que despliegan varias veces al día | | |
| **3.** Mercado Raíces: una cooperativa sin personal de tecnología que quiere su API en línea este mes | | |

**Tarjetas de criterios:** costo mensual · quién lo opera y de noche · tiempo para empezar · cómo se revierte · dependencia del proveedor · curva de aprendizaje del equipo · lo que pide el negocio.

**Para la discusión.** Las tres opciones resuelven lo mismo que viste hoy: varias copias, actualización gradual, salud y reversión. Cambia **quién opera** la plataforma. En Kubernetes tu equipo decide casi todo y también mantiene casi todo. En un servicio de contenedores, el proveedor opera el clúster y tú solo describes el servicio. En una plataforma, describes aún menos y aceptas sus reglas. A más control, más trabajo.

**Parte B · Revertir sin humanos (10 minutos)**

*El caso real.* El 19 de julio de 2024, CrowdStrike publicó una actualización de **configuración** (no de código) para su sensor de Windows. Llegó a todos los equipos a la vez y más de 8 millones de computadores quedaron reiniciándose en bucle: aeropuertos, bancos y hospitales. Entre sus correcciones, la empresa anunció despliegues por etapas que empiezan con un **canary** y se amplían solo si no hay problemas ([análisis de causa raíz de CrowdStrike](https://www.crowdstrike.com/en-us/blog/channel-file-291-rca-available/)).

En tu grupo: ¿qué del ejercicio 8 habría reducido el daño? ¿Por qué una actualización «de configuración» también necesita canary? ______________________

*El caso del agente.* Abran `ejercicios/agente-ia/propuestas-del-agente.md`. Un agente de IA con acceso a `kubectl` propone seis acciones durante un incidente con la 1.2.0. Para cada una decidan: **la hace sola**, **propone y una persona aprueba**, o **nunca**. Completen la frase: *«Un agente de IA puede revertir automáticamente cuando ______, y siempre debe ______»*.

**Parte C · Tu segunda decisión escrita (5 minutos)**

Copia la plantilla de la Clase 5 (`clases/clase-05/adr/plantilla-adr.md`) como `docs/adr/ADR-002.md` en tu proyecto y escribe: **¿cómo vas a desplegar y revertir tu proyecto, y por qué?** Mira el ejemplo `adr/ADR-002-ejemplo-villa-nube.md`. Basta con tres opciones, una decisión y dos consecuencias.

## Ejercicio 10 · Exit ticket y preparación para la Clase 7

*Individual · 5 minutos.* Responde en el formulario o por chat privado al profesor.

1. En una frase: ¿qué diferencia hay entre readiness y liveness?
2. La 1.2.0 pasó las sondas pero falló al radicar. ¿Qué la detectó?
3. ¿Qué **no** devuelve un `rollout undo`?
4. ¿Qué fue lo más difícil hoy?

**Antes de la Clase 7**

- [ ] Tu manifiesto (`proyectos/mi-proyecto.yaml` o el de práctica), tu registro de cambio y tu `ADR-002` están en GitHub.
- [ ] En el punto 6 del registro escribiste una **dependencia de red o acceso** que podría hacerte creer que la versión está mala cuando el problema es la conexión.
- [ ] Apaga minikube cuando no lo uses: `minikube stop`.
- [ ] Platzi: avanza en M4 · Redes. Mientras lo ves, piensa: «¿qué partes de mi sistema necesitan ser alcanzables desde internet y cuáles no?».

En la Clase 7 seguimos el recorrido de una petición desde el usuario hasta la base de datos: qué se expone, qué no, y cómo distinguir un fallo de versión de un fallo de conexión.

## Comandos, problemas frecuentes y retos

**Los comandos de Villa Nube, de corrido**

```bash
cd clases/clase-06
bash scripts/construir-imagenes.sh                      # una vez
kubectl apply -f k8s/                                   # base de datos + API
kubectl get pods
minikube service villa-nube --url                       # en otra terminal; déjala abierta
export URL=http://127.0.0.1:PUERTO
bash scripts/observar.sh $URL                           # Ctrl+C para terminar
kubectl set image deployment/villa-nube api=villa-nube:1.2.0
kubectl rollout status deployment/villa-nube
kubectl rollout history deployment/villa-nube
kubectl rollout undo deployment/villa-nube
kubectl delete -f k8s/                                  # borra todo (también los datos)
minikube stop                                           # apaga el clúster
```

**Si algo falla**

| Lo que pasa | Qué revisar |
| --- | --- |
| `The connection to the server ... was refused` | minikube está apagado: `minikube start` |
| `kubectl get nodes` dice `NotReady` | El nodo está arrancando. Espera un minuto |
| El pod dice `ErrImageNeverPull` | La imagen no está **dentro de minikube**: `bash scripts/construir-imagenes.sh` o `minikube image build -t NOMBRE:VERSION CARPETA`. `docker build` no sirve: construye en tu Docker, no en el de minikube |
| El pod dice `CrashLoopBackOff` | El contenedor arranca y se cae. Mira por qué: `kubectl logs NOMBRE --previous` |
| El pod se queda en `0/1` | La readiness falla. `kubectl describe pod NOMBRE` → `Events` dice qué ruta y qué código respondió |
| Los pods de Villa Nube en `0/1` y la base de datos en `Pending` | El disco de la base de datos no se creó. `kubectl get pvc`; si sigue `Pending`, `minikube addons enable storage-provisioner` |
| `minikube service ... --url` no termina | Es normal en Windows y macOS: es un túnel. Copia la dirección y deja esa terminal abierta |
| `curl: (7) Failed to connect` | Cerraste la terminal del túnel, o la URL cambió (cambia si borras y creas el Service). Vuelve a pedirla |
| `error: unable to find container named "app"` en `set image` | El nombre del contenedor es otro. Míralo en el archivo, después de `- name:` |
| `field is immutable` al aplicar | Cambiaste el `selector` de un Deployment que ya existe. Bórralo (`kubectl delete -f archivo.yaml`) y créalo de nuevo |
| `Warning: ... last-applied-configuration` al hacer `undo` | Es un aviso, no un error: el archivo y el clúster ya no dicen lo mismo |
| `error: no rollout history found` o `undo` no hace nada | No hay versión anterior: solo has tenido una |
| La terminal dice `export: command not found` | Estás en PowerShell. Usa Git Bash, o en PowerShell: `$env:URL="http://..."` |
| Todo va muy lento o se congela | Poca memoria. Cierra programas, `minikube stop` y `minikube start --memory=2048`, o usa Codespaces |

**Retos opcionales, si terminas antes**

- **Blue-green.** Sigue los comentarios de `ejercicios/blue-green/azul-verde.yaml`: dos entornos completos y un Service que cambia de uno a otro con `kubectl patch`. ¿Cuánto tarda la reversión? ¿Cuánto cuesta tener dos entornos encendidos?
- **Un despliegue que se revierte solo.** `bash scripts/desplegar-con-reversion.sh 1.2.0` (con `URL` definida). Lee el script: es lo que haría un pipeline de entrega continua. ¿Qué señales usa? ¿Qué le falta?
- **Corrige hacia adelante.** En vez de revertir la 1.1.0, dale su configuración: `kubectl set env deployment/villa-nube CANAL_ATENCION=ventanilla-virtual`. ¿Termina la actualización? ¿Cuándo conviene corregir en lugar de revertir?
- **Los datos no se revierten.** `bash scripts/construir-imagenes.sh --todas`, actualiza a `2.0.0`, radica una solicitud y revierte a `1.0.0`. Corre `verificar.sh`. ¿Qué pasó y por qué la 1.0.0 está «lista» pero no funciona? Compara con `ejercicios/salidas/11-migracion-no-se-revierte.txt`. Para empezar de cero: `kubectl delete -f k8s/` y `kubectl apply -f k8s/`.
- **El archivo y el clúster no coinciden.** Después de un `rollout undo`, ¿qué versión dice `k8s/02-villa-nube.yaml` y cuál está corriendo? Es la misma **deriva** que viste en Terraform. ¿Cómo la evitarías?
- Ayuda a otra persona de tu sala: explicar es la mejor forma de aprender.

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
