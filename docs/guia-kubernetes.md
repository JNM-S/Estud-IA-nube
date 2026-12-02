# Guía de Kubernetes: desplegar, cuidar la salud y revertir

Material de apoyo de la Clase 6 · Nube Intermedio. Explica a fondo lo que haces en clase con minikube y Villa Nube: por qué existe Kubernetes, cómo piensa, cómo actualiza sin apagar el servicio, cómo decide si un contenedor está sano y qué puede y qué no puede devolver una reversión. Lee una sección a la vez; cada una termina con lo que debes recordar.

## 1. Por qué existe Kubernetes

Hasta la Clase 5 trabajaste con **un** contenedor: lo construías, lo encendías y, si se caía, lo volvías a encender. En una empresa el problema es otro: decenas de servicios, cada uno con varias copias, repartidos en varias máquinas, actualizándose varias veces por semana. Alguien tiene que decidir en qué máquina corre cada copia, reemplazar las que se caen, repartir las peticiones, publicar versiones nuevas sin cortar el servicio y volver atrás cuando algo sale mal.

Hacer eso a mano no escala. Kubernetes es un **orquestador de contenedores**: una plataforma que hace ese trabajo de forma continua y automática. Nació en Google a partir de su experiencia operando contenedores a gran escala, se publicó como software libre en 2014 y hoy lo mantiene la Cloud Native Computing Foundation. Los tres grandes proveedores de nube lo ofrecen como servicio gestionado (EKS en AWS, GKE en Google Cloud y AKS en Azure).

| Problema | Sin orquestador | Con Kubernetes |
| --- | --- | --- |
| Una copia se cae | Alguien se da cuenta y la enciende | Se crea otra sola, en segundos |
| Hay que publicar una versión | Se apaga la vieja y se enciende la nueva (corte) | Se reemplaza de a una, sin corte |
| La versión nueva no arranca bien | Todos los usuarios lo ven | Se detiene y la vieja sigue atendiendo |
| Hay que volver atrás | Reconstruir o buscar la imagen anterior | Un comando: `rollout undo` |
| Un servicio busca a otro | Direcciones IP escritas a mano | Un nombre fijo (`villa-nube-db`) |
| Llega más tráfico | Encender máquinas y copias a mano | Cambiar un número (o que lo haga solo) |

**Lo que debes recordar:** Kubernetes no hace que tu aplicación funcione mejor; hace que **operarla** sea repetible. Si la aplicación tiene un error, Kubernetes lo va a desplegar con la misma eficiencia.

## 2. La idea central: estado deseado y reconciliación

Kubernetes funciona con una sola idea, repetida en todas sus piezas: **tú declaras cómo quieres que esté el sistema, y Kubernetes trabaja sin parar para que la realidad coincida.**

Cada pieza de Kubernetes que vigila algo (los llamados **controladores**) repite el mismo ciclo:

1. **Observar** cómo está el sistema ahora (por ejemplo: hay 2 pods de Villa Nube).
2. **Comparar** con lo declarado (el Deployment dice 3).
3. **Actuar** para cerrar la diferencia (crear 1 pod).
4. Volver a empezar.

![El bucle de reconciliación](img/reconciliacion.png)

Es la misma idea de Terraform en la Clase 5, con una diferencia importante: Terraform compara **cuando tú corres** `plan` y `apply`; Kubernetes compara **todo el tiempo**. Por eso, cuando borraste un pod en clase, apareció otro sin que nadie lo pidiera.

| | Imperativo (Clase 3) | Declarativo (Terraform) | Declarativo continuo (Kubernetes) |
| --- | --- | --- | --- |
| Qué escribes | Los pasos: `docker run …` | El resultado: un `.tf` | El resultado: un `.yaml` |
| Quién compara | Nadie | Terraform, cuando lo ejecutas | Los controladores, siempre |
| Si algo cambia por fuera | Nadie se entera | Lo ves en el próximo `plan` (deriva) | Se corrige solo, si el objeto lo controla Kubernetes |

**Lo que debes recordar:** no le das órdenes a Kubernetes; le describes un destino. Cuando algo no funciona, la pregunta útil es «¿qué estado declaré y por qué Kubernetes no logra alcanzarlo?».

## 3. Cómo está hecho un clúster

Un clúster de Kubernetes tiene dos partes: el **plano de control**, que decide, y los **nodos**, que ejecutan.

![Arquitectura de un clúster de Kubernetes](img/arquitectura.png)

| Pieza | Dónde vive | Qué hace |
| --- | --- | --- |
| API server | Plano de control | La única puerta de entrada. `kubectl` le habla a ella; las demás piezas también |
| etcd | Plano de control | La base de datos donde se guarda el estado deseado y el actual de todo el clúster |
| Scheduler | Plano de control | Decide en qué nodo va cada pod nuevo, según los recursos libres |
| Controller manager | Plano de control | Los controladores: el de Deployments, el de ReplicaSets y muchos más. Son los que reconcilian |
| kubelet | Cada nodo | Recibe la lista de pods de su nodo, los arranca con el motor de contenedores y ejecuta las **sondas** de salud |
| Motor de contenedores | Cada nodo | containerd o Docker: el que realmente corre los contenedores |
| kube-proxy | Cada nodo | Programa la red para que el tráfico a un Service llegue a sus pods |

**minikube** pone todo eso en una sola máquina (un contenedor dentro de tu Docker Desktop). En la nube, el proveedor opera el plano de control por ti y tú pagas los nodos: esa es la diferencia entre un clúster «gestionado» y uno propio.

Un detalle que explica un error de la clase: minikube tiene **su propio motor de contenedores**. Por eso una imagen construida con `docker build` en tu computador no existe para el clúster (`ErrImageNeverPull`) y hay que construirla con `minikube image build`.

**Lo que debes recordar:** cuando algo falla, ubica la pieza. Si el pod no se crea, mira el scheduler y los eventos; si se crea pero no arranca, mira el kubelet y los registros; si arranca pero no recibe tráfico, mira la readiness y el Service.

## 4. Los objetos que vas a usar

Todo en Kubernetes es un **objeto** descrito en YAML. Todos tienen la misma forma:

```yaml
apiVersion: apps/v1        # qué versión de la API define este tipo de objeto
kind: Deployment           # qué tipo de objeto es
metadata:                  # quién es: nombre, etiquetas, anotaciones
  name: villa-nube
  labels:
    app: villa-nube
spec:                      # qué quieres: el estado deseado
  replicas: 3
  # …
```

Kubernetes agrega una cuarta parte, `status`, con el estado actual. Tú escribes `spec`; Kubernetes escribe `status`. Puedes verla con `kubectl get deployment villa-nube -o yaml`.

| Objeto | Para qué sirve | En Villa Nube |
| --- | --- | --- |
| Pod | Uno o más contenedores que comparten red y viven juntos. Es lo que se ejecuta | Cada copia de la API |
| ReplicaSet | Mantiene N pods idénticos. Casi nunca lo escribes tú | Uno por cada versión que ha tenido Villa Nube |
| Deployment | Maneja ReplicaSets para actualizar de forma controlada y guardar historia | `villa-nube` y `villa-nube-db` |
| Service | Un nombre y una dirección estable que reparte entre pods listos | `villa-nube` (NodePort) y `villa-nube-db` (ClusterIP) |
| Secret | Datos sensibles fuera de la imagen | Usuario y clave de PostgreSQL |
| ConfigMap | Configuración no sensible fuera de la imagen | No se usa en la clase; se verá en el nivel avanzado |
| PersistentVolumeClaim | Una solicitud de disco que sobrevive a los pods | Los datos de PostgreSQL |
| Namespace | Un espacio para separar objetos (por equipo o entorno) | Todo está en `default` |

### Etiquetas y selectores: cómo se encuentran las piezas

Los objetos no se conectan por nombre sino por **etiquetas**. Un selector dice «todos los que tengan estas etiquetas». Es la idea más importante después del estado deseado, porque explica el canary y el blue-green de la clase.

![Etiquetas y selectores](img/etiquetas.png)

- El **Deployment** `villa-nube` selecciona `app=villa-nube, track=estable`: esos son sus pods.
- El **Deployment** `villa-nube-canary` selecciona `app=villa-nube, track=canary`.
- El **Service** `villa-nube` selecciona solo `app=villa-nube`: recibe pods de los dos Deployments. Así funciona el canary sin ninguna herramienta extra.

Si el selector del Deployment no coincide con las etiquetas de su plantilla, Kubernetes lo rechaza (`selector does not match template labels`). Si el selector del Service no coincide con ningún pod, el Service existe pero no tiene a quién enviar tráfico, y los usuarios reciben errores de conexión.

**Lo que debes recordar:** cuando un Service «no funciona», revisa primero si su selector encuentra pods listos: `kubectl get pods -l app=villa-nube`.

## 5. kubectl: cómo hablarle al clúster

`kubectl` es un cliente que envía peticiones al API server. Casi todo lo que necesitas son estos verbos:

| Para qué | Comando | Ejemplo |
| --- | --- | --- |
| Ver objetos | `kubectl get TIPO` | `kubectl get pods`, `kubectl get deploy,svc` |
| Ver más columnas | `-o wide` | `kubectl get pods -o wide` (IP y nodo) |
| Ver el objeto completo | `-o yaml` | `kubectl get deploy villa-nube -o yaml` |
| Filtrar por etiqueta | `-l` | `kubectl get pods -l app=villa-nube` |
| Mostrar una etiqueta como columna | `-L` | `kubectl get pods -L track` |
| Ver cambios en vivo | `-w` | `kubectl get pods -w` (Ctrl+C para salir) |
| Ver detalle y eventos | `kubectl describe TIPO NOMBRE` | `kubectl describe pod villa-nube-…` |
| Ver los registros | `kubectl logs` | `kubectl logs NOMBRE`, `kubectl logs -l app=villa-nube --tail=50` |
| Registros del contenedor anterior | `--previous` | `kubectl logs NOMBRE --previous` (tras un reinicio) |
| Crear o actualizar desde archivo | `kubectl apply -f` | `kubectl apply -f k8s/` |
| Revisar sin crear | `--dry-run=server` | `kubectl apply --dry-run=server -f archivo.yaml` |
| Ver la diferencia antes de aplicar | `kubectl diff -f` | `kubectl diff -f k8s/02-villa-nube.yaml` |
| Borrar | `kubectl delete` | `kubectl delete -f archivo.yaml` |
| Cambiar réplicas | `kubectl scale` | `kubectl scale deploy villa-nube-db --replicas=0` |
| Entrar a un contenedor | `kubectl exec -it` | `kubectl exec -it NOMBRE -- sh` |
| Llegar a un pod desde tu equipo | `kubectl port-forward` | `kubectl port-forward deploy/villa-nube 8080:8080` |
| Ver eventos del clúster | `kubectl get events` | `kubectl get events --sort-by=.lastTimestamp` |

**Tres hábitos que ahorran horas:**

1. Ante cualquier problema, `kubectl describe` y mira la sección **Events** al final. Casi siempre dice el motivo.
2. Antes de aplicar un cambio, `kubectl diff` o `--dry-run=server`: es el `terraform plan` de Kubernetes.
3. `port-forward` sirve para depurar, pero se conecta a **un solo pod**: no lo uses para observar un rolling o un canary. Para eso, entra por el Service (`minikube service --url`).

## 6. La vida de un pod

Un pod pasa por fases, y cada contenedor dentro de él tiene su propio estado. Entender esa secuencia te dice dónde buscar cuando algo no arranca.

![Ciclo de vida de un pod](img/ciclo-pod.png)

| Lo que ves en `STATUS` | Qué está pasando | Dónde mirar |
| --- | --- | --- |
| `Pending` | El pod existe pero no tiene nodo, o espera un disco | `describe` → Events: recursos insuficientes, PVC sin disco |
| `ContainerCreating` | Descargando la imagen o preparando volúmenes | Espera; si tarda mucho, `describe` |
| `ErrImagePull`, `ImagePullBackOff` | No pudo descargar la imagen | Nombre o etiqueta mal escritos, registro privado sin permiso |
| `ErrImageNeverPull` | `imagePullPolicy: Never` y la imagen no está en el nodo | Construir con `minikube image build` |
| `Running` con `0/1` | El contenedor corre pero la readiness falla | `describe` (Readiness probe failed) y `logs` |
| `CrashLoopBackOff` | El contenedor arranca y termina una y otra vez | `logs --previous`: el error de arranque |
| `OOMKilled` (en `describe`) | Usó más memoria que su `limit` | Subir el límite o corregir el consumo |
| `Terminating` | Se está apagando | Normal durante actualizaciones; si dura mucho, revisa el apagado |

**CrashLoopBackOff** merece una explicación: cuando un contenedor termina, el kubelet lo reinicia, pero cada vez espera más (10 s, 20 s, 40 s… hasta 5 minutos). Ese «esperar más» es el *back-off*. Por eso un pod roto no consume toda la máquina reiniciándose.

### Recursos: requests y limits

Cada contenedor puede declarar cuánta CPU y memoria **pide** (`requests`) y cuánta **puede usar como máximo** (`limits`). Villa Nube pide `50m` de CPU (5 % de un núcleo) y `64Mi` de memoria, con un límite de `256Mi`.

- El **scheduler** usa los `requests` para decidir en qué nodo cabe el pod. Si ningún nodo tiene espacio, el pod queda en `Pending`.
- Si el contenedor pasa su límite de **memoria**, el kernel lo mata (`OOMKilled`) y el kubelet lo reinicia.
- Si pasa su límite de **CPU**, no lo matan: lo frenan.

### El apagado ordenado

Cuando Kubernetes apaga un pod (en una actualización, un `scale` o un `delete`):

1. Lo saca del Service, para que no le lleguen peticiones nuevas.
2. Envía la señal `SIGTERM` al proceso: «termina lo que estás haciendo».
3. Espera hasta `terminationGracePeriodSeconds` (30 segundos por defecto).
4. Si el proceso sigue vivo, envía `SIGKILL` y lo termina a la fuerza.

Una aplicación bien hecha atiende `SIGTERM`: deja de aceptar trabajo y termina lo que tiene en curso. Gunicorn, el servidor de Villa Nube, ya lo hace. Por eso en el ensayo un pod aparece unos segundos en `Terminating`.

**Lo que debes recordar:** `STATUS` y `READY` cuentan cosas distintas. `Running 0/1` no es un pod caído: es un pod vivo al que Kubernetes no le confía tráfico.

## 7. Las sondas de salud a fondo

Las sondas (*probes*) son preguntas que el kubelet le hace a cada contenedor de forma periódica. Hay tres, y cada una tiene una consecuencia distinta cuando falla.

![Tres preguntas de salud](img/sondas.png)

| Sonda | Pregunta | Si falla | Si no la defines |
| --- | --- | --- | --- |
| **startup** | ¿Ya terminaste de arrancar? | Mientras no pase, las otras dos no se ejecutan; si se agota, reinicia | Se asume que arrancó de inmediato |
| **readiness** | ¿Puedes recibir tráfico ahora? | El pod sale del Service. **No se reinicia.** En un rolling, no cuenta como disponible | Se asume listo en cuanto arranca: recibe tráfico aunque no pueda atender |
| **liveness** | ¿Estás vivo o te colgaste? | El kubelet **reinicia** el contenedor | Solo se reinicia si el proceso termina por sí solo |

### Cómo se pregunta

| Tipo | Cómo funciona | Cuándo usarlo |
| --- | --- | --- |
| `httpGet` | Hace una petición HTTP; de 200 a 399 es éxito | Servicios web, como Villa Nube |
| `tcpSocket` | Intenta abrir una conexión a un puerto | Servicios que no hablan HTTP |
| `exec` | Ejecuta un comando dentro del contenedor; salida 0 es éxito | Bases de datos (`pg_isready` en la clase) |
| `grpc` | Usa el protocolo estándar de salud de gRPC | Servicios gRPC |

### Los tiempos

| Parámetro | Qué controla | Por defecto | En Villa Nube |
| --- | --- | --- | --- |
| `initialDelaySeconds` | Espera antes de la primera pregunta | 0 | liveness: 10 |
| `periodSeconds` | Cada cuánto pregunta | 10 | readiness: 5 · liveness: 10 |
| `timeoutSeconds` | Cuánto espera la respuesta | 1 | readiness: 3 · liveness: 2 |
| `failureThreshold` | Fallos seguidos antes de actuar | 3 | readiness: 2 · liveness: 3 |
| `successThreshold` | Éxitos seguidos para volver a estar bien (solo readiness) | 1 | 1 |

Con esos números puedes calcular cuánto tarda Kubernetes en reaccionar. En la liveness de Villa Nube: 3 fallos cada 10 segundos son unos **30 segundos** hasta el primer reinicio. Eso coincide con el ensayo de la sonda mal diseñada: 2 reinicios por pod en 80 segundos.

![Cuánto tarda en reaccionar una sonda](img/tiempos-sonda.png)

### Cómo diseñar los endpoints de salud

Villa Nube trae dos endpoints desde la Clase 3, y no es casualidad:

- **`/salud` (liveness):** responde 200 si el proceso puede contestar. **No consulta nada externo.** Si la base de datos se cae, `/salud` sigue en 200, y eso está bien: reiniciar la API no arregla la base de datos.
- **`/listo` (readiness):** responde 200 solo si puede hacer su trabajo, es decir, si la base de datos responde. Si no, 503. Kubernetes deja de enviarle tráfico mientras tanto.

| Antipatrón | Qué pasa | Cómo evitarlo |
| --- | --- | --- |
| Liveness que consulta dependencias | Una caída de la base de datos reinicia todas las réplicas a la vez (lo viste en el ejercicio 6) | La liveness solo mira el proceso |
| Liveness sin `initialDelaySeconds` o sin startup en una app lenta | La matan mientras arranca, una y otra vez (`CrashLoopBackOff`) | Usa una startup probe o un retraso inicial |
| `timeoutSeconds` de 1 con endpoints lentos | Fallos falsos cuando hay carga | Endpoints rápidos y un tiempo realista |
| Readiness igual a liveness | Pierdes la diferencia entre «no puedo atender» y «estoy colgado» | Dos endpoints, dos preguntas |
| Sin readiness | El pod recibe tráfico antes de poder atender, y el rolling no se detiene nunca | Siempre define la readiness |
| Readiness que hace trabajo pesado | La sonda misma carga la base de datos | Una consulta mínima, como `SELECT 1` |

### Lo que ninguna sonda ve

En la versión 1.2.0 las dos sondas respondían 200 y radicar fallaba. Las sondas solo saben lo que les preguntas. Para saber si la versión **sirve**, se necesita una **prueba de humo**: una operación real de usuario corrida después de cada despliegue (`verificar.sh` en la clase), y en producción, métricas de errores observadas durante y después del cambio (tema de la Clase 8).

**Lo que debes recordar:** liveness pregunta por ti; readiness pregunta si puedes atender; la prueba de humo pregunta si el usuario puede hacer lo que vino a hacer.

## 8. Services: un nombre estable para cosas que cambian

Los pods son desechables: cada uno tiene una IP distinta y cambia cada vez que se recrea. Un Service resuelve eso con un **nombre y una IP estables** que reparten el tráfico entre los pods que cumplen su selector **y están listos**.

| Tipo | Quién puede llegar | En la clase |
| --- | --- | --- |
| `ClusterIP` (por defecto) | Solo desde dentro del clúster | `villa-nube-db`: la base de datos no se expone |
| `NodePort` | Desde fuera, por un puerto de cada nodo (30000–32767) | `villa-nube`: entras con `minikube service --url` |
| `LoadBalancer` | Desde fuera, por un balanceador del proveedor de nube | En EKS, GKE o AKS crea un balanceador real |

Además, el clúster tiene un DNS interno: la API encuentra la base de datos con el nombre `villa-nube-db`, igual que en Compose usaba `db`. Para tráfico HTTP con dominios y rutas se usa un **Ingress** o un **Gateway**, que se trabaja en la Clase 7 junto con la pregunta de qué exponer y qué no.

Puedes ver a qué pods está enviando tráfico un Service:

```bash
kubectl get endpointslices -l kubernetes.io/service-name=villa-nube
```

Si la lista está vacía, ningún pod está listo o el selector no encuentra a nadie.

**Lo que debes recordar:** la readiness y el Service trabajan juntos. Un pod que no está listo desaparece de la lista del Service; por eso una versión que no queda lista no le hace daño a nadie.

## 9. Deployments y la actualización gradual

Un Deployment no maneja pods directamente: maneja **ReplicaSets**, y cada ReplicaSet maneja pods de **una** versión de la plantilla. Cuando cambias algo de la plantilla (la imagen, una variable, una sonda), el Deployment crea un ReplicaSet nuevo y va pasando las réplicas del viejo al nuevo.

![Revisiones de un Deployment](img/revisiones.png)

Por eso el nombre de un pod tiene tres partes: `villa-nube` (el Deployment), `6cc8b64b4c` (el ReplicaSet, es decir, la versión de la plantilla) y `8qldx` (el pod). Y por eso `rollout undo` es tan rápido: el ReplicaSet de la versión anterior sigue existiendo con 0 réplicas, y volver es subirlo de nuevo.

Solo los cambios en la **plantilla** del pod crean una revisión. Cambiar `replicas` no.

### Los parámetros que deciden cómo se actualiza

| Parámetro | Qué hace | Por defecto | En Villa Nube |
| --- | --- | --- | --- |
| `strategy.type` | `RollingUpdate` (de a poco) o `Recreate` (todo de una) | RollingUpdate | RollingUpdate |
| `maxSurge` | Cuántos pods de más puede haber durante el cambio | 25 % | 1 |
| `maxUnavailable` | Cuántos pods pueden faltar durante el cambio | 25 % | 0 |
| `minReadySeconds` | Segundos que un pod nuevo debe estar listo antes de contarlo como disponible | 0 | 5 |
| `progressDeadlineSeconds` | Segundos sin avanzar antes de declarar la actualización fallida | 600 | 90 |
| `revisionHistoryLimit` | Cuántos ReplicaSets viejos se guardan para poder volver | 10 | 5 |

![Actualización gradual: de a un pod](img/rolling.png)

**Cómo leer `maxSurge` y `maxUnavailable` con 3 réplicas:**

| Configuración | Pods durante el cambio | Qué pasa |
| --- | --- | --- |
| `maxSurge: 1`, `maxUnavailable: 0` | Entre 3 y 4, nunca menos de 3 listos | Lo más seguro: no se pierde capacidad. Si el nuevo no queda listo, se detiene sin daño |
| `maxSurge: 0`, `maxUnavailable: 1` | Entre 2 y 3 | Sin pods extra (útil si no hay recursos), pero se atiende con menos capacidad |
| `maxSurge: 3`, `maxUnavailable: 0` | Hasta 6 | Más rápido; necesita el doble de recursos un momento |
| Por defecto (25 %, 25 %) | Kubernetes redondea: surge 1, unavailable 0 con 3 réplicas | Parecido al de Villa Nube |

**Ojo con `progressDeadlineSeconds`:** cuando vence, Kubernetes marca la actualización como fallida, pero **no la revierte**. Se queda detenida, con los pods viejos atendiendo y el nuevo sin tráfico. Revertir es una decisión humana o de un pipeline.

### Los comandos de rollout

| Comando | Qué hace |
| --- | --- |
| `kubectl rollout status deploy/villa-nube` | Espera y dice si terminó; sale con error si se pasó del plazo |
| `kubectl rollout history deploy/villa-nube` | Lista las revisiones con su `change-cause` |
| `kubectl rollout history deploy/villa-nube --revision=3` | Muestra la plantilla de una revisión |
| `kubectl rollout undo deploy/villa-nube` | Vuelve a la revisión anterior |
| `kubectl rollout undo deploy/villa-nube --to-revision=2` | Vuelve a una revisión específica |
| `kubectl rollout pause deploy/villa-nube` | Congela la actualización a mitad de camino |
| `kubectl rollout resume deploy/villa-nube` | La continúa |
| `kubectl rollout restart deploy/villa-nube` | Recrea todos los pods con la misma plantilla (útil tras cambiar un Secret) |

**El `change-cause`.** La anotación `kubernetes.io/change-cause` es la frase que aparece en el historial. Sin ella, el historial solo muestra números y nadie sabe qué era cada revisión. Escríbela en cada cambio.

**Lo que debes recordar:** una actualización gradual solo es segura si la readiness es honesta. `maxUnavailable: 0` protege la capacidad; la readiness decide qué cuenta como «listo».

## 10. Estrategias de despliegue

Cambiar de versión siempre es un riesgo. Las estrategias se diferencian en **cuántos usuarios** se exponen a la versión nueva, **qué tan rápido** se puede volver y **cuánto cuesta**.

![Cuatro estrategias de despliegue](img/estrategias.png)

| Estrategia | Cómo funciona | Si la nueva falla | Volver atrás | Costo | Úsala cuando… |
| --- | --- | --- | --- | --- | --- |
| **Recreate** | Apaga todo y enciende la nueva | Todos lo ven, y hubo corte | Otro despliegue completo | Ninguno extra | Dos versiones no pueden convivir (por ejemplo, un cambio de esquema incompatible) y se acepta una ventana de mantenimiento |
| **Rolling** | Reemplaza de a uno, esperando la readiness | Si la readiness lo detecta, nadie; si no, todos al final | `rollout undo`, otro rolling | Ninguno extra; conviven dos versiones unos segundos | Es el punto de partida razonable para casi todo |
| **Blue-green** | Dos entornos completos; un interruptor elige cuál atiende | Nadie, si se prueba el verde antes de cambiar | Instantáneo: volver a cambiar el interruptor | El doble de recursos mientras conviven | Necesitas volver en segundos y puedes pagar el doble un rato |
| **Canary** | La nueva atiende una parte pequeña del tráfico y se amplía por etapas | Solo una parte de los usuarios | Borrar el canary | Hay que observar y decidir en cada etapa | El riesgo es alto o el cambio es difícil de probar antes |

Hay dos técnicas que complementan a las cuatro:

- **Feature flags (banderas de funcionalidad):** la funcionalidad nueva viaja apagada dentro del código y se enciende con una configuración, para unos usuarios primero. Separa «desplegar» de «activar».
- **Shadow o tráfico espejo:** una copia del tráfico real va a la versión nueva, pero su respuesta se descarta. Sirve para medir sin afectar a nadie.

### El canary en la vida real

En la clase el canary se reparte por número de pods (1 de 4, cerca del 25 %, variable). En producción se usan herramientas que controlan el porcentaje y deciden con métricas:

- **Argo Rollouts** y **Flagger** amplían Kubernetes con estrategias canary y blue-green por etapas (por ejemplo 5 %, 25 %, 50 %, 100 %), y revierten solas si las métricas de errores o latencia empeoran.
- Un **service mesh** (Istio, Linkerd) o un Gateway permiten repartir por porcentaje exacto o enviar el canary solo a ciertos usuarios.
- En la nube gestionada, servicios como ECS, Cloud Run o App Runner traen opciones de despliegue gradual o división de tráfico entre revisiones.

El caso de CrowdStrike (julio de 2024) muestra por qué importa: una actualización de configuración distribuida a todos los equipos a la vez dejó millones de computadores con Windows reiniciándose en bucle, y entre las correcciones anunciadas estuvo desplegar por etapas empezando con un canary.

**Lo que debes recordar:** no existe la estrategia más segura en abstracto; existe la que se ajusta al costo de una falla para tu negocio y a lo que puedes pagar.

## 11. Revertir: qué vuelve y qué no

`kubectl rollout undo` devuelve la **plantilla del pod** a una revisión anterior: imagen, variables de entorno, sondas, recursos. Es rápido y confiable. Pero una versión de software casi nunca es solo una imagen.

| Lo que cambió la versión nueva | ¿Lo devuelve un `rollout undo`? | Qué hacer |
| --- | --- | --- |
| La imagen | Sí | — |
| Variables de entorno en la plantilla | Sí | — |
| Un Secret o un ConfigMap que se modificó aparte | **No** | Versionarlos (un nombre por versión) o revertirlos también |
| El esquema de la base de datos | **No** | Cambios compatibles en dos pasos (ver abajo) |
| Datos escritos o transformados | **No** | Copias de seguridad, scripts de corrección, auditoría |
| Mensajes enviados a otros sistemas o correos a usuarios | **No** | Diseñar operaciones que se puedan repetir sin daño (idempotentes) |
| La infraestructura (Terraform) | **No** | Su propio plan de reversión |

### Cambios de base de datos en dos pasos

En el reto de la clase, la versión 2.0.0 renombra una columna. Al volver a 1.0.0, la aplicación queda «lista» (su readiness hace `SELECT 1`), pero radicar falla porque la columna que busca ya no existe. La técnica para evitarlo se llama **expandir y contraer**:

![Expandir y contraer](img/expandir-contraer.png)

1. **Expandir:** agregar la columna nueva sin quitar la vieja. La versión nueva escribe en las dos.
2. **Migrar:** copiar los datos antiguos a la columna nueva.
3. **Cambiar las lecturas:** la siguiente versión lee de la columna nueva.
4. **Contraer:** cuando ninguna versión en uso necesita la columna vieja, quitarla.

En cada paso, la versión anterior sigue funcionando, así que siempre se puede revertir. Es más lento, pero nunca deja a la aplicación sin camino de regreso.

### Revertir o corregir hacia adelante

| Revertir | Corregir hacia adelante |
| --- | --- |
| No entiendes la causa | La causa es clara y pequeña |
| La corrección tomará tiempo | La corrección es una línea o una variable |
| La versión anterior es compatible con los datos actuales | Volver atrás rompería algo (por ejemplo, después de una migración) |
| El daño crece con cada minuto | El daño está contenido (por ejemplo, en un canary) |

### La deriva entre el archivo y el clúster

Después de `kubectl set image` o `rollout undo`, el YAML del repositorio ya no dice lo que corre en el clúster: es la misma **deriva** que viste con Terraform. Kubernetes lo avisa con un `Warning` sobre `last-applied-configuration`. Hay dos formas de evitarla:

- **Declarativo estricto:** cambiar la versión en el archivo, revisarla en un pull request y aplicar con `kubectl apply`. Revertir es revertir el commit.
- **GitOps:** una herramienta dentro del clúster (Argo CD, Flux) compara el clúster con el repositorio y aplica lo que dice Git. El repositorio es la única fuente de verdad, y cualquier cambio manual se deshace solo.

**Lo que debes recordar:** antes de desplegar, pregunta «¿qué no va a volver si revierto?». Si la respuesta incluye datos, el plan de despliegue tiene que incluirlos.

## 12. Configuración y secretos

La configuración vive fuera de la imagen, igual que en la Clase 3, pero ahora en objetos de Kubernetes.

| Forma | Cómo se ve | Para qué |
| --- | --- | --- |
| `env` en la plantilla | `- name: DIAS_VIGENCIA_DOCUMENTO` / `value: "90"` | Valores simples, propios del servicio |
| `ConfigMap` | Un objeto con pares clave-valor o archivos | Configuración compartida o larga |
| `Secret` | Como un ConfigMap, pero para datos sensibles | Claves, tokens, contraseñas |
| `envFrom` | Carga todas las claves de un ConfigMap o Secret como variables | Lo que hace Villa Nube con `villa-nube-db` |

**Un Secret no está cifrado por defecto.** Sus valores se guardan en base64, que es una forma de escribirlos, no de protegerlos: cualquiera con permiso de leer Secrets en ese namespace puede verlos. Por eso, en producción:

- Se restringe quién puede leer Secrets (con RBAC, el control de permisos de Kubernetes).
- Se activa el cifrado en etcd o se usa el del proveedor (EKS, GKE y AKS lo ofrecen).
- Se guardan los secretos en un gestor externo (AWS Secrets Manager, Google Secret Manager, Azure Key Vault, HashiCorp Vault) y se sincronizan al clúster.
- Nunca se suben al repositorio. El `Secret` del laboratorio está en un archivo solo porque es un caso de práctica.

**Un detalle que confunde:** si cambias un valor en la plantilla del Deployment (por ejemplo, con `kubectl set env`), se crea una revisión nueva y los pods se recrean. Si cambias un ConfigMap o un Secret que los pods ya cargaron como variables, **los pods no se enteran** hasta que se reinician (`kubectl rollout restart`).

**Lo que debes recordar:** configuración fuera de la imagen, secretos fuera del repositorio, y un cambio de configuración es un despliegue: merece el mismo cuidado que un cambio de código.

## 13. Kubernetes en la nube y sus alternativas

Lo que aprendiste en minikube es lo mismo que corre en los clústeres gestionados: los manifiestos, `kubectl`, las sondas y los rollouts no cambian. Cambia quién opera el plano de control y cuánto cuesta.

| Servicio | Quién opera el plano de control | Costo del plano de control (aprox., USD) |
| --- | --- | --- |
| Amazon EKS | AWS | US$0,10 por clúster por hora (cerca de US$73 al mes) mientras la versión de Kubernetes tiene soporte estándar; US$0,60 en soporte extendido |
| Google GKE | Google | US$0,10 por clúster por hora, con un crédito mensual de US$74,40 que cubre un clúster zonal o Autopilot |
| Azure AKS | Microsoft | Gratis en el nivel Free (sin SLA, pensado para menos de 10 nodos); el nivel Standard cobra US$0,10 por clúster por hora |

A eso se suman siempre los nodos (las máquinas virtuales), los discos, los balanceadores y el tráfico. Revisa los precios vigentes antes de decidir: cambian.

### Cuándo no usar Kubernetes

Kubernetes es potente y también exigente: alguien tiene que actualizar versiones, revisar seguridad, entender la red y responder de noche. Para muchos proyectos hay opciones más simples que ofrecen lo mismo que viste hoy (varias copias, actualización gradual, salud y reversión):

| Opción | Ejemplos | Qué operas tú | Buena para |
| --- | --- | --- | --- |
| Kubernetes gestionado | EKS, GKE, AKS | Nodos, manifiestos, complementos, actualizaciones | Muchos servicios y equipos, necesidades específicas, portabilidad |
| Contenedores sin clúster | ECS con Fargate, Cloud Run, Azure Container Apps | La definición del servicio | Pocos servicios, equipos pequeños, sin experiencia en Kubernetes |
| Plataforma | Render, Railway, Heroku, App Runner | Casi nada: el repositorio y la configuración | Proyectos pequeños, prototipos, equipos sin personal de operaciones |

Una forma práctica de decidir:

1. ¿Cuántos servicios y cuántos equipos van a desplegar? Con uno o dos servicios, Kubernetes suele ser más de lo necesario.
2. ¿Quién lo va a operar, también de noche? Si nadie, elige algo gestionado.
3. ¿Necesitas algo que solo Kubernetes da (operadores, portabilidad entre nubes, control fino de red)? Si no, prefiere lo simple.
4. ¿Cuánto cuesta el plano de control frente al presupuesto? Para un proyecto pequeño, el costo fijo pesa.

Muchas organizaciones grandes resuelven esta tensión con **ingeniería de plataforma**: un equipo opera Kubernetes y ofrece a los demás una forma simple de desplegar, sin que cada equipo tenga que dominarlo.

**Lo que debes recordar:** aprender Kubernetes te enseña los conceptos de todas las plataformas. Usarlo en producción es otra decisión, y se toma con el costo y el equipo en la mesa.

## 14. Automatizar la decisión: pipelines y agentes de IA

En la clase decidiste a mano: miraste `rollout status`, las sondas y la prueba de humo, y escribiste `rollout undo`. El reto `desplegar-con-reversion.sh` hace lo mismo de forma automática, que es lo que haría un pipeline de entrega continua (CD) después del CI de la Clase 4:

1. Anotar la versión activa.
2. Actualizar la imagen y esperar el rollout con un plazo.
3. Correr la prueba de humo.
4. Si algo falla, revertir, volver a probar y avisar.

Las herramientas de despliegue progresivo (Argo Rollouts, Flagger) llevan esto más lejos: amplían el canary por etapas y revierten solas si las métricas empeoran. Y cada vez más equipos prueban **agentes de IA** que leen registros y métricas y proponen o ejecutan acciones.

Dar autonomía a una máquina para operar producción exige las mismas reglas que pondrías a una persona nueva en el equipo:

| Principio | En la práctica |
| --- | --- |
| Mínimo privilegio | El agente o el pipeline solo puede hacer lo que necesita: por ejemplo, `rollout undo` en un namespace, no borrar objetos ni leer Secrets |
| Acciones reversibles primero | Revertir una imagen es reversible; borrar datos no. Lo irreversible siempre lo aprueba una persona |
| Señales claras | La decisión se basa en señales medibles (prueba de humo, tasa de errores), no en una impresión |
| Límites | Sin reversiones en bucle; si falla dos veces, se detiene y llama a una persona |
| Registro y aviso | Toda acción queda registrada y avisa al equipo. Una reversión silenciosa a las 3 a. m. no es un problema resuelto |
| Conocer las excepciones | Después de una migración de datos, revertir la imagen puede empeorar las cosas |

**Lo que debes recordar:** automatizar una reversión es fácil; lo difícil es decidir **cuándo** está permitido y **quién** responde. Esa decisión es del arquitecto, no de la herramienta.

## 15. Lista de chequeo de un despliegue sano

Úsala para revisar tu proyecto antes de la Clase 9 (auditoría). Cada punto se relaciona con algo que hiciste en clase.

**La imagen**

- [ ] Tiene una etiqueta de versión identificable (semver o SHA), nunca `latest`.
- [ ] La configuración y los secretos llegan de afuera, no están en la imagen.
- [ ] El proceso atiende `SIGTERM` y termina ordenadamente.

**El Deployment**

- [ ] Tiene al menos 2 réplicas, si la aplicación lo permite (sin datos en memoria).
- [ ] `maxUnavailable: 0` o un valor que el negocio tolere.
- [ ] Una **readiness** que pregunta si puede atender, y una **liveness** que solo pregunta por el proceso.
- [ ] `requests` y `limits` de CPU y memoria.
- [ ] Un `progressDeadlineSeconds` razonable y `change-cause` en cada cambio.

**El proceso de despliegue**

- [ ] Una prueba de humo con una operación real de usuario, que se corre después de cada despliegue.
- [ ] Una regla escrita para decidir: continuar, detener o revertir.
- [ ] La reversión ensayada al menos una vez.
- [ ] Se sabe qué **no** se revierte (datos, configuración externa) y hay un plan para eso.
- [ ] La estrategia (rolling, canary, blue-green) está escrita en un ADR con su razón.
- [ ] El archivo del repositorio y el clúster dicen lo mismo (sin deriva).

## 16. Glosario

| Término | Significado |
| --- | --- |
| API server | La puerta de entrada al clúster; todo pasa por ella |
| Back-off | Espera cada vez más larga entre reinicios de un contenedor que falla |
| Blue-green | Estrategia con dos entornos completos y un interruptor |
| Canary | Estrategia que expone la versión nueva a una parte del tráfico primero |
| ClusterIP | Tipo de Service accesible solo dentro del clúster |
| Controlador | Proceso que compara el estado deseado con el actual y actúa |
| CrashLoopBackOff | Estado de un contenedor que arranca y termina repetidamente |
| Deployment | Objeto que maneja réplicas y actualizaciones de una aplicación |
| Deriva | Diferencia entre lo declarado en el repositorio y lo que corre |
| etcd | Base de datos donde Kubernetes guarda el estado del clúster |
| Expandir y contraer | Técnica para cambiar el esquema de datos sin romper la versión anterior |
| GitOps | Práctica en la que el clúster sigue automáticamente lo que dice un repositorio Git |
| kubectl | Cliente de línea de comandos para hablar con el clúster |
| kubelet | Agente de cada nodo que corre los pods y ejecuta las sondas |
| Liveness | Sonda que pregunta si el contenedor está vivo; si falla, se reinicia |
| maxSurge / maxUnavailable | Cuántos pods de más o de menos se permiten durante una actualización |
| minikube | Herramienta que crea un clúster de Kubernetes de un nodo en tu computador |
| NodePort | Tipo de Service accesible desde fuera por un puerto del nodo |
| Nodo | Máquina donde corren los pods |
| Plano de control | Las piezas que deciden: API server, etcd, scheduler, controladores |
| Pod | Uno o más contenedores que se ejecutan juntos; la unidad mínima |
| Prueba de humo | Comprobación rápida de una operación real de usuario tras desplegar |
| Readiness | Sonda que pregunta si el pod puede recibir tráfico; si falla, sale del Service |
| Reconciliación | El ciclo de observar, comparar y actuar |
| ReplicaSet | Objeto que mantiene N pods idénticos de una versión |
| Revisión | Cada versión de la plantilla de un Deployment, guardada para poder volver |
| Rolling update | Actualización que reemplaza los pods de a poco |
| Scheduler | Pieza que decide en qué nodo corre cada pod |
| Selector | Regla que elige objetos por sus etiquetas |
| Service | Nombre y dirección estables que reparten tráfico entre pods listos |
| Startup | Sonda que protege a las aplicaciones lentas mientras arrancan |

## 17. Para seguir aprendiendo

- Documentación oficial de Kubernetes, con buena parte en español: kubernetes.io/es/docs
- Tutorial interactivo «Aprende los fundamentos de Kubernetes»: kubernetes.io/es/docs/tutorials/kubernetes-basics
- Sondas de salud: kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes
- Deployments y rollouts: kubernetes.io/docs/concepts/workloads/controllers/deployment
- minikube: minikube.sigs.k8s.io/docs
- Argo Rollouts (despliegue progresivo): argoproj.github.io/rollouts
- Análisis de causa raíz del incidente de CrowdStrike (2024): crowdstrike.com/en-us/blog/channel-file-291-rca-available
- Precios vigentes: aws.amazon.com/eks/pricing · cloud.google.com/kubernetes-engine/pricing · azure.microsoft.com/pricing/details/kubernetes-service
- En Platzi: los cursos de Kubernetes del nivel avanzado de la ruta (escalado, ConfigMaps y Secrets, Helm).

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
