# Clase 7 · Guía del estudiante y ejercicios

Conectividad, acceso y exposición del servicio · Nube Intermedio · Semana 4. No necesitas experiencia previa con redes: vamos paso a paso, todo corre en tu computador con **Docker Compose** (lo mismo de la Clase 3) y no necesitas cuenta de nube.

## Antes de empezar

### El problema de hoy

En la Clase 6 aprendiste a detectar una versión mala y a volver atrás. Pero no todo lo que falla es la versión. Muchas veces la aplicación está perfecta y lo que falla es **el camino**: un nombre mal escrito, un puerto equivocado, una clave que cambió, una regla que bloquea. Y cuando el equipo tiene afán, la «solución» más común es **abrir todo** hasta que funcione. Funciona… y queda una puerta abierta que nadie recuerda.

Hoy respondemos tres preguntas que se hace cualquier equipo antes de poner un servicio en internet:

1. **¿Por dónde pasa la petición de un usuario?** Desde su navegador hasta la base de datos.
2. **¿Qué debe ser público y qué no?** Y cómo comprobarlo, en vez de suponerlo.
3. **Cuando algo no conecta, ¿cómo sé si es el nombre, la puerta o el permiso?** Sin abrir todo.

### La idea central: fronteras

Un sistema en la nube se organiza en **zonas**. Cada pieza vive solo en las zonas que necesita y solo puede hablar con sus vecinas:

![El recorrido de una petición por las tres zonas](img/recorrido.png)

- **Zona pública:** la única puerta. Aquí vive el **borde**, con un cortafuegos de aplicación web (WAF) que revisa cada petición.
- **Zona de aplicación:** el **balanceador** y las dos copias de la API. Internet no las ve.
- **Zona de datos:** la **base de datos**. Ni el borde ni el balanceador la ven: solo la API.

En AWS, Azure o Google Cloud las zonas se llaman **subredes públicas y privadas**, y las reglas de quién habla con quién se llaman **grupos de seguridad** o **reglas de cortafuegos**. Hoy las construimos con redes de Docker porque la idea es la misma y no cuesta nada.

### Te llevas

- Villa Nube detrás de un borde con WAF, con tres zonas y **una sola puerta publicada**.
- Una forma de diagnosticar una conexión que falla: **las tres preguntas**.
- La **tabla de flujos** de tu proyecto con dos riesgos y su control, y una comprobación permitida y otra denegada: es tu evidencia del día.
- Tu tercera decisión de arquitectura escrita (`ADR-003`).

**Cómo vamos a trabajar.** Primero lo hace el profesor, luego lo haces con él y después en tu proyecto. Al final, la **Mesa del arquitecto**: ¿qué expongo a internet? ¿Vale la pena un WAF? ¿Qué hago si una IA me dice «abre todo»? Si algo falla, copia en el chat el comando que escribiste y la primera línea que dice `Error`.

### Alistamiento (antes de la clase)

- [ ] Tienes la carpeta del curso actualizada: en `estudia-nube`, `git pull`. Debe aparecer `clases/clase-07`.
- [ ] Docker Desktop está abierto y `bash scripts/verificar-instalacion.sh` (desde `clases/clase-07`) termina con `Todo listo para la Clase 7.`
- [ ] Descargaste las imágenes (tarda unos minutos la primera vez; mejor en casa que en clase):

```bash
cd estudia-nube/clases/clase-07/laboratorio
docker compose pull borde balanceador base-datos
docker compose build
```

- [ ] Apagaste minikube y los laboratorios de clases anteriores: `minikube stop` y `docker ps` (no debe haber nada usando el puerto 8080).
- [ ] Leíste **«Redes en 10 minutos»** (justo abajo) y respondiste sus cuatro preguntas. Si alguna no te salió, tráela a clase.
- [ ] Opcional: Platzi M4 · Redes avanzadas y conectividad.

**No puedo usar Docker.** Usa **Codespaces** (la guía está en `docs/guia-codespaces.md`). Si tampoco funciona, haz la clase con las **salidas guardadas** en `ejercicios/salidas/`: son lo que mostró la terminal en un ensayo real de toda la clase. Cada ejercicio te dice cuál leer. Escribe en tu evidencia «analizado con salidas guardadas»: es válido.

### Redes en 10 minutos (léelo antes de la clase)

Si nunca has trabajado con redes, esta sección es para ti. Son seis ideas; con ellas entiendes todo lo que pasa hoy. Al final hay cuatro preguntas para comprobar. Si quieres ir más despacio o más a fondo, la guía temática `docs/guia-redes.md` explica lo mismo con más ejemplos y con su equivalente en AWS, Azure y Google Cloud.

**1 · Dirección IP y puerto: el edificio y el apartamento**

Cada contenedor tiene una **dirección IP**, por ejemplo `172.20.0.3`. Piensa en ella como la dirección de un edificio. Dentro del edificio hay varios apartamentos numerados: los **puertos**. Un programa «atiende» en un puerto: PostgreSQL en el 5432, la API de Villa Nube en el 8080.

Para hablar con un programa necesitas las dos cosas: `172.20.0.3:5432` quiere decir «el edificio 172.20.0.3, apartamento 5432». Si llegas al edificio correcto pero tocas el apartamento equivocado, nadie abre.

**2 · DNS: el directorio**

Nadie se aprende las direcciones IP, y además **cambian**: cada vez que Docker recrea un contenedor, le puede dar otra. Por eso usamos **nombres**. El **DNS** es el directorio que traduce un nombre a una dirección: `base-datos` → `172.20.0.3`.

Docker trae su propio DNS: el **nombre de cada servicio** de `compose.yaml` funciona como nombre de red. Por eso la API se configura con `DB_HOST: base-datos` y no con una IP. Si escribes mal el nombre, el directorio no lo encuentra.

**3 · Las redes de Docker: quién puede ver a quién**

Una **red** es un grupo de contenedores que se pueden ver entre sí. Un contenedor **solo** ve a los que comparten al menos una red con él; para los demás, su nombre no existe. Así se ve en `laboratorio/compose.yaml` (resumido):

```yaml
services:
  borde:
    ports: ["8080:8080"]          # la única puerta publicada en tu computador
    networks: [publica, aplicacion]
  balanceador:
    networks: [aplicacion]
  api-1:
    networks: [aplicacion, datos]
  base-datos:
    networks: [datos]

networks:
  publica: {}
  aplicacion:
    internal: true                # sin salida a internet y sin puertos publicados
  datos:
    internal: true
```

Léelo así:

| Contenedor | Está en | Puede hablar con |
| --- | --- | --- |
| borde | publica, aplicacion | quien llegue por el 8080, y el balanceador |
| balanceador | aplicacion | el borde y las API. **No** la base de datos |
| api-1, api-2 | aplicacion, datos | el balanceador y la base de datos |
| base-datos | datos | solo las API |

Fíjate en el **borde** y en las **API**: están en **dos redes**. Son los **puentes**: lo que pasa de una zona a otra pasa por ellos, y por eso son los que se vigilan (el borde con el WAF). `internal: true` quiere decir que esa red no tiene salida a internet y que nadie de afuera entra por ella.

**4 · Publicar un puerto: abrir una puerta hacia afuera**

Por defecto, un contenedor no se puede alcanzar desde tu computador. La línea `ports` lo cambia:

| Lo que escribes | Quién puede entrar |
| --- | --- |
| `ports: ["8080:8080"]` | Cualquiera que alcance tu computador por la red: el wifi de tu casa o de la oficina. En un servidor en la nube, **internet** |
| `ports: ["127.0.0.1:8080:8080"]` | Solo tu propio computador |
| Sin `ports` | Nadie de afuera. Solo los contenedores que comparten su red |

El primer número es la puerta en tu computador; el segundo, la del contenedor. `"8081:8080"` quiere decir «lo que llegue a mi 8081, pásalo al 8080 del contenedor».

**5 · Las tres respuestas cuando intentas conectar**

Cuando un programa intenta llegar a otro, pasa por tres preguntas, siempre en este orden:

1. **¿Resuelve el nombre?** Si el DNS no lo encuentra: `failed to resolve host`, `Temporary failure in name resolution` o `Name or service not known`. Nombre mal escrito, o no comparten red.
2. **¿Conecta a la puerta?** Si llegas al edificio y nadie atiende en ese apartamento: `Connection refused` (rápido). Si nadie contesta nada: `timed out` (tarda); casi siempre un cortafuegos que descarta los paquetes sin avisar.
3. **¿Me acepta?** Llegaste y alguien atendió, pero dice que no: `password authentication failed`, `403 Forbidden`. Usuario, clave o permiso.

Cada respuesta te dice **dónde no buscar**. Si el nombre no resuelve, cambiar la clave no sirve de nada.

**6 · Capa 4 y capa 7: el sobre y la carta**

Una petición web es como una carta dentro de un sobre. El **sobre** (capa 4, transporte) solo dice de qué dirección y puerto viene, y a cuál va. La **carta** (capa 7, aplicación) dice qué pides: `GET /solicitudes`, con qué datos, desde qué navegador.

Un balanceador de **capa 4** solo mira el sobre: reparte rápido, pero no sabe qué pediste. Uno de **capa 7** abre la carta: puede decidir por la ruta (`/interno` → no), agregar datos y contestar él mismo. Un **WAF** también abre la carta, para buscar ataques escondidos en ella: por eso trabaja en capa 7.

**Compruébalo (respuestas al final de la guía)**

1. La API tiene `DB_HOST: base-dato` (sin la «s»). ¿Cuál de las tres preguntas falla?
2. ¿Puede el balanceador hablar con la base de datos? ¿Por qué?
3. ¿Qué diferencia hay entre `ports: ["5432:5432"]` y no escribir `ports`?
4. Un balanceador debe negar la ruta `/admin`. ¿Lo hace en capa 4 o en capa 7?

### Las 8 palabras de hoy

| Palabra | Qué significa | En Villa Nube |
| --- | --- | --- |
| Exposición | Qué partes de tu sistema se pueden alcanzar, y desde dónde | Solo el borde, en el puerto 8080 |
| Flujo | Una comunicación necesaria: origen → destino, por un puerto, con una razón | balanceador → api-1, puerto 8080, «para repartir las peticiones» |
| Red / subred | Un grupo de piezas que se pueden ver entre sí | `publica`, `aplicacion` y `datos` |
| DNS | El servicio que traduce un **nombre** a una **dirección** | `base-datos` → `172.20.0.3` |
| Puerto | La «puerta» numerada de un servicio dentro de una dirección | PostgreSQL atiende en 5432; la API en 8080 |
| Balanceador | Recibe las peticiones y las reparte entre varias copias | nginx: `balanceador` reparte entre `api-1` y `api-2` |
| WAF | Cortafuegos de aplicación web: revisa el **contenido** de cada petición y bloquea ataques conocidos | ModSecurity con las reglas OWASP CRS, en el `borde` |
| Mínimo privilegio | Cada pieza tiene solo el acceso que necesita, nada más | La base de datos solo acepta a la API |

### Los comandos de hoy

Todos se escriben desde `clases/clase-07` (los de `docker compose`, desde `clases/clase-07/laboratorio`).

| Comando | Qué hace | ¿Cambia algo? |
| --- | --- | --- |
| `docker compose up -d --build` | Enciende el laboratorio | **Sí** |
| `docker compose ps` | Lista los contenedores, su estado y sus **puertos publicados** | No |
| `docker compose logs NOMBRE` | Lo que escribió un contenedor | No |
| `bash scripts/recorrido.sh` | Sigue seis peticiones y muestra quién atendió cada una | No |
| `bash scripts/probar-fronteras.sh` | Prueba quién llega a quién: lo permitido y lo denegado | No |
| `bash scripts/que-esta-expuesto.sh` | Qué puertos están publicados en tu computador | No |
| `bash scripts/provocar-falla.sh a` | Cambia la configuración de la API para que algo falle | **Sí** |
| `bash scripts/tres-preguntas.sh` | Diagnostica la conexión de la API a su base de datos | No |
| `bash scripts/probar-waf.sh` | Envía peticiones normales y ataques, y muestra qué bloqueó el WAF | No |
| `bash scripts/capas.sh` | Compara el balanceador en capa 7 y en capa 4 | No |
| `docker compose down` | Apaga el laboratorio (`-v` borra también los datos) | **Sí** |

### El laboratorio

Está en `clases/clase-07` del repositorio del curso, github.com/dlemusg/Estud-IA-Nube-Int. Es un caso inventado: no uses datos personales reales.

| Carpeta | Qué tiene |
| --- | --- |
| `villa-nube/` | La API de Trámites, versión estable 1.0.0 (la misma de la Clase 6). Hoy no cambia la aplicación: cambia el camino |
| `laboratorio/` | `compose.yaml` (con fronteras), `compose.inseguro.yaml` (el «de afán»), la configuración del `balanceador/` y las `fallas/` |
| `scripts/` | Verificar la instalación, recorrido, fronteras, exposición, fallas, tres preguntas, WAF, capas y el ensayo completo |
| `ejercicios/` | La propuesta de la IA, el ejercicio para completar y las **salidas guardadas** |
| `proyectos/` | Los proyectos de práctica detrás de un borde con WAF y la plantilla para el tuyo |
| `plantillas/` | La tabla de flujos y riesgos (tu evidencia) |
| `adr/` | El ejemplo `ADR-003` de Villa Nube |
| `aws-opcional/` | La misma arquitectura en AWS con Terraform: VPC, subredes, grupos de seguridad, ALB y WAF |

## Ejercicio 1 · ¿Es la versión o es la conexión?

*En parejas · apertura · 5 minutos.*

**Qué vas a aprender:** que antes de revertir una versión o «abrir» una regla, hay que saber **dónde** está el problema.

Son las 6:40 p. m. El equipo de Villa Nube cambió la configuración del servidor y el soporte recibe esto: *«El portal abre, pero cuando intento radicar dice "servicio no disponible". Esta mañana funcionaba»*. Alguien del equipo propone: *«Revirtamos a la versión de ayer»*. Otra persona dice: *«No, abramos el puerto de la base de datos a ver si es eso»*.

**Paso 1.** ¿Qué cambió hoy: la **versión** de la aplicación o la **configuración**? ______________________

**Paso 2.** ¿Revertir la versión resolvería el problema? ¿Y abrir el puerto? ______________________

**Paso 3.** Si «el portal abre» pero radicar falla, ¿qué parte del recorrido sí funciona y cuál no? ______________________

**Para entender.** En la Clase 6 viste que `/salud` y `/listo` hacen preguntas distintas. Hoy esa diferencia es una pista: si `/salud` responde y `/listo` no, la aplicación está viva pero **no llega a su base de datos**. Eso puede ser la versión… o el camino. Antes de actuar, se pregunta.

## Ejercicio 2 · Sigue conmigo: Villa Nube detrás de un borde

*Individual, al mismo tiempo que el profesor · 20 minutos.* Marca la casilla cuando veas el resultado.

**Qué vas a aprender:** a encender un sistema con tres zonas y a seguir el recorrido de una petición por cada capa.

**Paso 1 · Enciende el laboratorio**

```bash
cd estudia-nube/clases/clase-07/laboratorio
docker compose up -d --build
docker compose ps
```

- [ ] Ves cinco servicios: `borde`, `balanceador`, `api-1`, `api-2` y `base-datos`, todos `Up` (los que tienen chequeo de salud dicen `healthy`).
- [ ] En la columna `PORTS`, **solo el borde** dice `0.0.0.0:8080->8080/tcp`. Los demás no tienen flecha `->`.

```text
SERVICE       STATUS                    PORTS
api-1         Up 36 seconds (healthy)   8080/tcp
api-2         Up 36 seconds (healthy)   8080/tcp
balanceador   Up 30 seconds             80/tcp
base-datos    Up 40 seconds (healthy)   5432/tcp
borde         Up 30 seconds (healthy)   0.0.0.0:8080->8080/tcp, [::]:8080->8080/tcp
```

**Para entender · cómo leer `PORTS`.** `5432/tcp` **sin flecha** quiere decir «el contenedor atiende en ese puerto, pero solo para su red»: tu computador no lo ve. `0.0.0.0:8080->8080/tcp` **con flecha** quiere decir «lo que llegue al 8080 de mi computador, pásalo al 8080 del contenedor»: esa sí es una puerta hacia afuera. `[::]` es lo mismo en la versión nueva de las direcciones (IPv6). El `80/tcp` del balanceador es un puerto que trae la imagen de nginx y que no usamos: el nuestro escucha en 8080 y 9000.

**Predice antes de ver.** Si solo el borde tiene un puerto publicado, ¿cómo llega tu petición a la API? ______________________

**Paso 2 · Las pruebas de siempre, ahora pasando por el borde**

```bash
cd ..
URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh
```

- [ ] P1 a P4 pasan (`✔`). Son las mismas pruebas de aceptación de la Clase 3: el usuario no nota que ahora hay un borde y un balanceador.

**Paso 3 · El recorrido**

```bash
bash scripts/recorrido.sh
```

Verás algo así (las direcciones cambian en tu computador):

```text
== 1 · Seis peticiones a http://localhost:8080/salud: ¿quién las atendió? ==
  #    Código  Copia    X-Atendido-Por         X-Version
  1    200     api-1    172.21.0.3:8080        1.0.0
  2    200     api-2    172.21.0.4:8080        1.0.0
  ...
```

- [ ] Responden **las dos copias**, una y otra vez: el balanceador reparte.
- [ ] En el registro del balanceador, la columna `desde=` **no** es tu computador: es la dirección del **borde**.

**Para entender · las columnas.** `Copia` sale de la respuesta de `/salud` de la API (`"pod":"api-1"`). `X-Atendido-Por` es una **cabecera**: una línea extra que el balanceador agrega a la respuesta con la dirección de la copia que atendió. Las dos dicen lo mismo de dos formas: una la escribe la aplicación y otra la escribe la red. Si alguna vez no coinciden, alguien está mintiendo… o hay otro balanceador en medio.

**Piensa como arquitecto.** Cada capa solo conoce a su vecina: la API ve al balanceador, el balanceador ve al borde, el borde ve al usuario. ¿Qué ventaja tiene eso si alguien logra entrar a una de las capas? ¿Y qué desventaja tiene cuando quieres saber qué usuario hizo una petición? ______________________

> **Sin Docker:** `ejercicios/salidas/01-arranque.txt`, `02-verificar.txt` y `03-recorrido.txt`.

## Ejercicio 3 · El laboratorio de afán: encuentra las puertas abiertas

*En parejas · 15 minutos.*

**Qué vas a aprender:** que un sistema puede funcionar perfecto y estar expuesto, y a **comprobar** la exposición en vez de suponerla.

Un compañero tenía afán y armó Villa Nube «de la forma más rápida». Las pruebas pasan. Tu trabajo es encontrar lo que sobra.

**Paso 1 · Apaga el laboratorio seguro y enciende el de afán**

```bash
cd laboratorio
docker compose down
docker compose -f compose.inseguro.yaml up -d --build
docker compose -f compose.inseguro.yaml ps
cd ..
bash scripts/que-esta-expuesto.sh
```

```text
Contenedor                          Puertos publicados
villa-nube-inseguro-balanceador-1   0.0.0.0:8080->8080/tcp 0.0.0.0:9000->9000/tcp
villa-nube-inseguro-api-2-1         0.0.0.0:8082->8080/tcp
villa-nube-inseguro-api-1-1         0.0.0.0:8081->8080/tcp
villa-nube-inseguro-base-datos-1    0.0.0.0:5432->5432/tcp
```

Compáralo con el laboratorio seguro, donde solo el borde tiene un puerto publicado (`ejercicios/salidas/05-expuesto-seguro.txt`).

**Paso 2 · Haz la lista** sin mirar `compose.yaml`. Abre `laboratorio/compose.inseguro.yaml` y la salida de `que-esta-expuesto.sh`:

| # | ¿Qué está expuesto? | ¿Quién lo necesita desde afuera? | ¿Qué riesgo trae? |
| --- | --- | --- | --- |
| 1 | | | |
| 2 | | | |
| 3 | | | |
| 4 | | | |
| 5 | | | |

Pista: además del 8080, que sí se necesita, hay puertas publicadas que nadie usa desde afuera. Y faltan dos cosas: mira qué servicio de `compose.yaml` no aparece aquí, y busca el bloque `networks`.

**Paso 3 · Compruébalo**

```bash
bash scripts/probar-fronteras.sh inseguro
URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh
```

- [ ] Desde tu computador **conecta** a `localhost:5432`: la base de datos está abierta a cualquiera que alcance tu computador (el wifi de la oficina, por ejemplo). Y su clave es `admin`.
- [ ] Las pruebas de aceptación **también pasan**. Nada en ellas te avisa.

**Paso 4 · Apaga el de afán** (para no dejarlo encendido):

```bash
cd laboratorio && docker compose -f compose.inseguro.yaml down -v && cd ..
```

**Para entender.** `0.0.0.0:5432` quiere decir «escucha en **todas** las direcciones de este computador». En tu portátil, eso es tu red de casa o de la oficina. En un servidor en la nube, eso es **internet**. Hay programas que recorren internet buscando puertos de bases de datos abiertos todo el día. Las pruebas de aceptación revisan que el usuario **pueda** hacer algo; ninguna revisa que un extraño **no pueda**. Por eso hoy escribimos pruebas de las dos clases.

> **Sin Docker:** `ejercicios/salidas/10-laboratorio-de-afan.txt`.

## Ejercicio 4 · La tabla de flujos: lo permitido y lo denegado

*En grupos · 15 minutos.*

**Qué vas a aprender:** a describir la red como **flujos con razón** y a probar que lo que no está en la tabla, no pasa.

**Paso 1 · Vuelve al laboratorio seguro**

```bash
cd laboratorio && docker compose up -d && cd ..
```

**Paso 2 · Completa la tabla de flujos de Villa Nube.** Mira el diagrama del inicio y `laboratorio/compose.yaml` (busca `networks:` en cada servicio). Dos personas pueden hablar solo si comparten una red: cada red compartida es una flecha posible.

Así se escribe la razón de una fila:

| Así no | Así sí |
| --- | --- |
| «Para que funcione» | «Para que el ciudadano pueda radicar su solicitud desde su casa» |
| «Conexión a la base de datos» | «Para guardar y leer las solicitudes radicadas» |
| «Porque sí» | Si no encuentras la razón, quizá la flecha sobra |

| # | Origen | Destino | Puerto | Por qué lo necesita |
| --- | --- | --- | --- | --- |
| 1 | Ciudadano (internet) | borde | 8080 | |
| 2 | borde | | | |
| 3 | | api-1 y api-2 | | |
| 4 | | | 5432 | |

**Paso 3 · Pruébalo**

```bash
bash scripts/probar-fronteras.sh
```

```text
  Lo que DEBE pasar (comunicación necesaria):
  ✔  tu computador          localhost:8080 (borde)   esperado: CONECTA      obtenido: CONECTA
  ...
  Lo que NO debe pasar (restricciones):
  ✔  tu computador          localhost:5432 (base)    esperado: NO CONECTA   obtenido: NO CONECTA
  ✔  zona aplicación        base-datos:5432          esperado: NO RESUELVE  obtenido: NO RESUELVE
```

- [ ] Las cinco comprobaciones permitidas dicen `CONECTA`.
- [ ] Las seis denegadas dicen `NO CONECTA` o `NO RESUELVE`.

**Para entender · tres formas de «no».** `NO CONECTA` desde tu computador: no hay puerta publicada. `NO RESUELVE` desde una zona: el nombre no existe para quien pregunta, porque no comparten red. En la nube verías una tercera: `SIN RESPUESTA` (timed out), cuando una regla de cortafuegos descarta los paquetes en silencio.

**Paso 4 · Lee una fila con atención.** «zona aplicación → base-datos: NO RESUELVE». El balanceador ni siquiera puede **preguntar** por la base de datos: para él, ese nombre no existe. ¿Por qué eso es más fuerte que una regla que dice «prohibido»? ______________________

**Piensa como arquitecto.** Cada fila de tu tabla debería poder decir **por qué** existe. Si una flecha no tiene razón de negocio, sobra. ¿Hay alguna flecha en la tabla de Villa Nube que quitarías? ______________________

> **Sin Docker:** `ejercicios/salidas/04-fronteras-seguro.txt` y `05-expuesto-seguro.txt`.

## Ejercicio 5 · Las tres preguntas con una falla real

*Con el profesor y en parejas · 15 minutos en clase. Las fallas B y C quedan para casa.*

**Qué vas a aprender:** a diagnosticar una conexión que falla haciendo las tres preguntas en orden, sin abrir nada.

![Las tres preguntas](img/tres-preguntas.png)

**Paso 1 · Provoca la falla A**

```bash
bash scripts/provocar-falla.sh a
```

```text
Lo que ve un ciudadano:
  GET /salud  → 200
  GET /listo  → 503   {"estado":"no_listo","motivo":"base de datos no disponible"}
```

**Paso 2 · Predice antes de diagnosticar.** `/salud` responde y `/listo` no. Recuerda la Clase 6: la API está **viva**, pero no **lista**. ¿Cuál de las tres preguntas crees que falla? Escríbelo antes de seguir: ______________________

**Paso 3 · Diagnostica**

```bash
bash scripts/tres-preguntas.sh
```

```text
La api-1 intenta llegar a  base-dato:5432  como usuario tramites

1. ¿Resuelve el nombre?  (DNS)
   ✘ no: [Errno -3] Temporary failure in name resolution

Diagnóstico: falla de NOMBRE (DNS). Revisa cómo se escribe el nombre y si ambos están en la misma red.
```

El script se detuvo en la primera pregunta: si el nombre no existe, no tiene sentido preguntar por la puerta ni por la clave.

**Paso 4 · Encuentra lo mismo en el registro de la API.** El script es una ayuda; en tu proyecto no lo vas a tener. La API escribe lo mismo cada vez que alguien le pregunta `/listo`:

```bash
cd laboratorio
docker compose logs api-1 api-2 | grep "no disponible" | tail -1
cd ..
```

```text
2026-12-07 01:53:34,070 WARNING Base de datos no disponible: failed to resolve host 'base-dato': [Errno -3] Temporary failure in name resolution
```

Lee la línea de derecha a izquierda: **qué pasó** (`Temporary failure in name resolution`: el DNS no encontró el nombre), **con qué nombre** (`base-dato`) y **quién lo dice** (la API, con `WARNING`). Ahora mira `laboratorio/fallas/dns.yaml`: ¿qué le cambió a la API?

**Paso 5 · Arréglalo y comprueba**

```bash
bash scripts/provocar-falla.sh ninguna
```

- [ ] `GET /listo → 200`. Arreglarlo fue **devolver el nombre correcto**, no abrir una puerta.

**Para entender.** Las fallas A, B y C dan el **mismo síntoma** al usuario (503) y el mismo mensaje en `/listo`. Lo que cambia es el registro y la pregunta que falla:

- **¿Resuelve el nombre?** Si no, ningún puerto ni clave importa. Revisa cómo se escribe y si ambos están en la misma red.
- **¿Conecta a la puerta?** `Connection refused` (rápido) quiere decir «llegué, pero nadie atiende en ese puerto». `timed out` (tarda) quiere decir «nadie contestó»: casi siempre un cortafuegos o una regla que descarta los paquetes.
- **¿Me acepta?** Llegaste y alguien atendió, pero dijo que no: usuario, clave o permiso.

Ninguna de las tres se arregla publicando el puerto de la base de datos. Abrir todo solo esconde la pregunta.

**Para casa · las fallas B y C (15 minutos).** Con el laboratorio encendido, repite los pasos 1 a 5 con `provocar-falla.sh b` y después con `c`. Si no tienes Docker, usa las salidas guardadas, pero **predice antes de abrirlas**: el nombre del archivo dice la respuesta.

| Falla | /listo | ¿Qué pregunta falló? | La parte del mensaje que importa | ¿Qué cambió en `laboratorio/fallas/`? |
| --- | --- | --- | --- | --- |
| A | 503 | 1 · nombre | `Temporary failure in name resolution` | `DB_HOST: base-dato` |
| B | | | | |
| C | | | | |

> **Sin Docker:** `ejercicios/salidas/07-falla-a-dns.txt` (en clase); `07-falla-b-puerta.txt` y `07-falla-c-permiso.txt` (para casa).

## Ejercicio 6 · El WAF y las dos capas del balanceador

*Individual · 15 minutos.*

**Qué vas a aprender:** qué detiene un WAF, qué no, y por qué se enciende primero en modo «solo anotar».

![Qué hace el WAF](img/waf.png)

**Paso 1 · Prueba el WAF**

```bash
bash scripts/probar-waf.sh
```

- [ ] Las peticiones normales pasan (200 y 201), también el apellido con apóstrofo `O'Connor`.
- [ ] Los cinco ataques reciben `403`: nunca llegaron a la aplicación.
- [ ] Al final aparecen las **reglas** que se activaron, con su número y su mensaje.

```text
  Peticiones normales (deben pasar):
  ✔  1. Listar solicitudes                                esperado: 200  obtenido: 200
  ✔  2. Radicar una solicitud                             esperado: 201  obtenido: 201
  ✔  3. Un apellido con apóstrofo: O'Connor              esperado: 201  obtenido: 201

  Peticiones de ataque (el WAF debe detenerlas):
  ✔  4. Inyección SQL en la URL:  ' OR '1'='1            esperado: 403  obtenido: 403
  ✔  5. Inyección SQL: UNION SELECT                      esperado: 403  obtenido: 403
  ✔  6. Script en el nombre (XSS)                         esperado: 403  obtenido: 403
  ✔  7. Leer archivos del servidor: ../../etc/passwd      esperado: 403  obtenido: 403
  ✔  8. Herramienta de ataque conocida (sqlmap)           esperado: 403  obtenido: 403

== Lo que anotó el WAF (reglas que se activaron) ==
      2   regla 942100 · SQL Injection Attack Detected via libinjection
      2   regla 930110 · Path Traversal Attack (/../) or (/.../)
      1   regla 941100 · XSS Attack Detected via libinjection
      ...
```

**Para entender · cómo decide el WAF.** El WAF no tiene una lista de «peticiones malas». Tiene cientos de **reglas**, y cada una busca una señal: comillas seguidas de `OR`, la palabra `<script>`, un `../` para subir de carpeta. Cada regla que coincide **suma puntos**. Con 5 puntos (`ANOMALY_INBOUND`), la petición se bloquea con `403`. Por eso `O'Connor` pasa: un apóstrofo solo no suma lo suficiente. Los números dicen la familia: 942 es inyección SQL, 941 scripts (XSS), 930 lectura de archivos, 913 herramientas de ataque.

**Paso 2 · Pásalo a «solo anotar»**

```bash
cd laboratorio
docker compose -f compose.yaml -f fallas/waf-solo-anota.yaml up -d borde
cd .. && bash scripts/probar-waf.sh
```

- [ ] Ahora los ataques **pasan** (200 y 201)… y aun así quedan las reglas en el registro.

**Paso 3 · Vuelve a bloquear:** `cd laboratorio && docker compose up -d borde && cd ..`

**Paso 4 · Capa 7 y capa 4**

```bash
bash scripts/capas.sh
```

![Capa 7 y capa 4](img/capas.png)

```text
  Ruta                   Puerta Cód. Capa      X-Atendido-Por       Respuesta
  /salud                 8080   200   capa-7    172.18.0.3:8080      {"estado":"ok","pod":"api-2","version":"1.0.0"}
  /salud                 9000   200   -         -                    {"estado":"ok","pod":"api-1","version":"1.0.0"}

  /balanceador/salud     8080   200   -         -                    balanceador ok
  /balanceador/salud     9000   404   -         -                    <!doctype html>

  /interno/reportes      8080   403   -         -                    <html>
  /interno/reportes      9000   404   -         -                    <!doctype html>
```

| Ruta | Capa 7 (8080) | Capa 4 (9000) | ¿Por qué la diferencia? |
| --- | --- | --- | --- |
| `/interno/reportes` | | | |
| `/balanceador/salud` | | | |

**Para entender · por qué 404 en capa 4.** Por el 9000 la petición llega intacta a la API, porque el balanceador no la leyó. La API no tiene ninguna ruta `/interno` ni `/balanceador`, así que responde `404` (no existe). Por el 8080 el balanceador sí leyó la ruta y decidió antes: `403` (prohibido) o contestó él mismo. Ojo con la diferencia: **404** es «no existe», **403** es «existe, pero no puedes».

**Para entender.** Un WAF **en modo solo anotar** es un control **diseñado**, no **aplicado**: tu sistema tiene un WAF, pero no detiene nada. Se usa a propósito al encender un WAF nuevo, para descubrir qué peticiones legítimas bloquearía (falsas alarmas) antes de bloquear de verdad. El riesgo es olvidarlo así. En tu evidencia, escribe siempre en qué modo está.

**Piensa como arquitecto.** El WAF detuvo `' OR '1'='1`. ¿Eso quiere decir que la aplicación ya no necesita validar sus datos? ¿Qué pasa con un ataque que el WAF **no** conoce? ______________________

> **Sin Docker:** `ejercicios/salidas/08-waf-bloquea.txt`, `09-waf-solo-anota.txt` y `06-capas.txt`.

## Ejercicio 7 · Tu proyecto: flujos, riesgos y fronteras

*Individual o en equipo · 30 minutos.* Es la evidencia de la clase.

**Qué vas a aprender:** a aplicar lo de hoy en tu propio servicio y a declarar con honestidad qué está aplicado y qué es diseño.

**Antes de empezar, mira cómo se ve una evidencia bien hecha:** `plantillas/ejemplo-resuelto-patitas.md`, una clínica veterinaria inventada. Fíjate en tres cosas: cada flecha tiene una razón del negocio, cada control dice si está aplicado o es diseño, y cada riesgo dice lo que su control **no** resuelve.

**Paso 1 · Copia la plantilla.** `plantillas/tabla-de-flujos.md` → en tu proyecto, `docs/red-clase-07.md`.

**Paso 2 · Llena las partes 1 a 3:** el recorrido, los flujos necesarios y lo que queda expuesto. Empieza por dibujar el recorrido con flechas, de izquierda a derecha; cada flecha es una fila de la tabla.

**Paso 3 · Pon tu proyecto detrás de un borde.**

- Si usas un **proyecto de práctica**, ya está hecho. Desde `clases/clase-07/proyectos`:

```bash
docker compose -f mercado-raices.yaml up -d --build      # o bici-barrio.yaml, o biblioteca-barrio.yaml
curl -s http://localhost:8080/productos                   # /estaciones en BiciBarrio, / en la biblioteca
curl -s -o /dev/null -w '%{http_code}\n' -G http://localhost:8080/productos --data-urlencode "q=' OR '1'='1"
docker compose -f mercado-raices.yaml down
```

- Si tienes **proyecto propio**, sigue estos pasos:

1. **Copia la plantilla** en la carpeta de tu proyecto, al lado de tu `Dockerfile`: `proyectos/mi-proyecto.plantilla.yaml` → `compose.redes.yaml`.
2. **El borde.** En `BACKEND` escribe `http://app:` y el puerto en que escucha tu aplicación **dentro** del contenedor: 8080 si es Python como Villa Nube, 3000 si es Node, 80 si es nginx con un sitio estático. Si no sabes cuál es, mira la línea `EXPOSE` de tu `Dockerfile`.
3. **La app.** En `build` escribe la carpeta donde está tu `Dockerfile` (casi siempre `.`). Borra la línea `ports` si la tenías en otro Compose: hoy solo se publica el borde.
4. **¿Tienes base de datos?** Si no, borra el servicio `base-datos`, la red `datos` y las líneas `DB_HOST` y `DB_PASSWORD`. Dos zonas están bien. Si sí, crea un archivo `.env` con `DB_PASSWORD=una-clave-tuya` y agrégalo a `.gitignore`.
5. **Revisa que esté bien escrito:** `docker compose -f compose.redes.yaml config -q`. Si no sale nada, está bien. Si sale un error, dice la línea.
6. **Enciende y prueba:**

```bash
docker compose -f compose.redes.yaml up -d --build
docker compose -f compose.redes.yaml ps                # solo el borde con flecha ->
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:8080/
docker compose -f compose.redes.yaml down
```

Si recibes `502`, el borde no llega a tu app: revisa el puerto de `BACKEND` (paso 2) y corre `docker compose -f compose.redes.yaml logs app`. Si recibes `403` en una petición normal, es una falsa alarma del WAF: anota la regla y sigue con `MODSEC_RULE_ENGINE: DetectionOnly`.

Cada red que escribas debe corresponder a una flecha de tu tabla.

**Paso 4 · Dos riesgos y sus controles** (parte 4 de la plantilla). Un riesgo bien escrito dice **qué podría pasar, a quién afecta y por dónde entraría**: no «hackers», sino «alguien envía una inyección SQL en el formulario público y lee los datos de todos los usuarios». Ideas para empezar:

| Riesgo | Un control posible | Lo que ese control NO resuelve |
| --- | --- | --- |
| La base de datos queda alcanzable desde afuera | Sin `ports` y solo en la red `datos` | Un atacante que ya entró a la API sí llega a ella |
| Un ataque de inyección llega a la API | WAF con OWASP CRS en el borde | Ataques sin regla y errores de lógica de la app |
| La clave de la base de datos está en el repositorio | `.env` fuera de Git (`.gitignore`) | Una clave que ya se subió sigue en el historial: hay que cambiarla |
| Una misma IP hace miles de peticiones | Límite por IP (en AWS WAF; en nginx `limit_req`) | Muchas IP distintas a la vez |

Para cada riesgo: probabilidad, impacto, un control, si está **aplicado o es diseño**, y lo que **no** resuelve.

**Paso 5 · Dos comprobaciones** (parte 5): una permitida y una denegada, con el comando y el resultado. Ejemplo denegado: `curl -s -o /dev/null -w '%{http_code}' -G http://localhost:8080/ --data-urlencode "q=' OR '1'='1"` → `403`.

**Paso 6 · Sube a GitHub** tu `docs/red-clase-07.md` y tu archivo de Compose.

> **Sin Docker:** `ejercicios/salidas/11-proyectos.txt` tiene los tres proyectos de práctica. Tu tabla de flujos y tus riesgos se hacen igual; las comprobaciones, márcalas como «diseño» o «analizado con salidas guardadas».

## Ejercicio 8 · Mesa del arquitecto

*En grupos · 25 minutos.* Platzi te enseña **cómo** se configura una red. Esta mesa es para discutir **qué exponer, cuánto cuesta proteger y quién decide**. No hay una respuesta única: gana el mejor argumento.

**Parte A · ¿Qué expongo y cuánto protejo? (10 minutos)**

1. **Antes de hablar**, vota en el chat para cada caso: **1** (solo el balanceador público, sin WAF), **2** (balanceador + WAF administrado), **3** (nada público: acceso solo por VPN o red privada).
2. En tu grupo, defiendan su elección con al menos **tres criterios** de las tarjetas.
3. Una persona hace de **gerente** («¿cuánto cuesta al mes?») y otra de **atacante** («¿por dónde entraría yo?»).

| Caso | Mi voto | El voto del grupo y su mejor argumento |
| --- | --- | --- |
| **1.** Villa Nube: ciudadanos radican desde su casa; datos personales; alcaldía pequeña | | |
| **2.** El panel interno donde los funcionarios de Villa Nube aprueban solicitudes | | |
| **3.** Biblioteca La Esquina: un catálogo estático, sin datos de usuarios | | |

**Tarjetas de criterios:** qué datos hay · quién necesita entrar y desde dónde · costo mensual · falsas alarmas · quién revisa los registros · qué pasa si falla el control · lo que pide el negocio.

**Para la discusión.** En la nube, cada pieza de protección **cobra**: un WAF por regla y por petición, un balanceador por hora, un NAT Gateway (la salida a internet de las subredes privadas) por hora y por dato. Para un catálogo estático, quizá basta con una CDN. Para datos personales, quizá el WAF es lo mínimo. La pregunta no es «¿es más seguro?» (siempre lo es) sino «¿el riesgo que reduce vale lo que cuesta y lo que complica?».

**Parte B · El WAF que abrió la puerta (5 minutos)**

*El caso real.* En 2019, Capital One, un banco de Estados Unidos, reportó que un atacante obtuvo datos de más de 100 millones de clientes. Según los análisis públicos, el ataque empezó en un **WAF de código abierto (ModSecurity) mal configurado** en AWS: el atacante logró que el WAF hiciera peticiones en su nombre a un servicio interno de la nube y obtuviera credenciales temporales. Esas credenciales tenían **demasiados permisos**: podían leer cientos de buckets de S3 ([Krebs on Security](https://krebsonsecurity.com/2019/08/what-we-can-learn-from-the-capital-one-hack/)).

En tu grupo: el control de seguridad fue la entrada. ¿Qué de lo que viste hoy (mínimo privilegio, zonas, «diseñado vs aplicado») habría reducido el daño? ______________________

**Parte C · La propuesta de la IA (5 minutos)**

Abran `ejercicios/ia/propuesta-de-la-ia.md`. Un asistente de IA propone seis cambios «rápidos» para un error de conexión. Para cada uno decidan **aceptar**, **ajustar** o **rechazar**, y respondan: ¿alguna de las seis ataca la causa real del error? Completen la frase: *«Antes de aceptar un cambio de red que sugiere una IA, yo compruebo ______ y nunca acepto ______»*.

**Parte D · Tu tercera decisión escrita (5 minutos)**

Copia la plantilla de la Clase 5 (`clases/clase-05/adr/plantilla-adr.md`) como `docs/adr/ADR-003.md` en tu proyecto y escribe: **¿qué expone tu proyecto a internet y cómo protege esa entrada, y por qué?** Mira el ejemplo `adr/ADR-003-ejemplo-villa-nube.md`. Basta con tres opciones, una decisión y dos consecuencias.

## Ejercicio 9 · Exit ticket y preparación para la Clase 8

*Individual · 5 minutos.* Responde en el formulario o por chat privado al profesor.

1. En una frase: ¿qué diferencia hay entre `connection refused` y `failed to resolve host`?
2. ¿Por qué la base de datos de Villa Nube no está en la red `aplicacion`?
3. ¿Qué **no** detiene un WAF?
4. ¿Qué fue lo más difícil hoy?

**Antes de la Clase 8**

- [ ] Hiciste las **fallas B y C** del ejercicio 5 y llenaste su tabla.
- [ ] Tu tabla de flujos (`docs/red-clase-07.md`), tu archivo de Compose y tu `ADR-003` están en GitHub.
- [ ] En la parte 6 de la tabla escribiste qué **señal** te diría si una falla es de versión o de conexión.
- [ ] Apaga el laboratorio cuando no lo uses: `cd laboratorio && docker compose down`.
- [ ] Platzi: avanza en M6 · Observabilidad. Mientras lo ves, piensa: «hoy diagnostiqué con `tres-preguntas.sh`; ¿cómo lo sabría si no pudiera entrar al contenedor?».

En la Clase 8 seguimos el recorrido de hoy, pero con **telemetría**: registros, métricas y trazas que te dejan ver qué pasó sin entrar a cada contenedor, una alerta que sirva para actuar y un incidente controlado con su runbook.

## Comandos, problemas frecuentes y retos

**Los comandos de Villa Nube, de corrido**

```bash
cd clases/clase-07
bash scripts/verificar-instalacion.sh
cd laboratorio && docker compose up -d --build && cd ..
URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh
bash scripts/recorrido.sh
bash scripts/probar-fronteras.sh
bash scripts/provocar-falla.sh a        # luego b, c y ninguna
bash scripts/tres-preguntas.sh
bash scripts/probar-waf.sh
bash scripts/capas.sh
cd laboratorio && docker compose down   # -v borra también los datos
```

**Si algo falla**

| Lo que pasa | Qué revisar |
| --- | --- |
| `Bind for 0.0.0.0:8080 failed: port is already allocated` | Otro laboratorio está encendido. `docker ps`, y apágalo con `docker compose down` en su carpeta (o `docker stop NOMBRE`) |
| `docker compose up` se queda en `Waiting` mucho tiempo | La primera vez descarga imágenes. Si pasan más de 3 minutos, `docker compose ps` y `docker compose logs NOMBRE` del que no arranca |
| `curl: (7) Failed to connect to localhost port 8080` | El borde no está encendido: `docker compose ps`. Si dice `Restarting`, `docker compose logs borde` |
| `502 Bad Gateway` o `503` en todo | El borde no llega al balanceador, o el balanceador no llega a la API. Mira `docker compose logs balanceador` |
| En tu proyecto: `502` justo después de recrear la app | Tu proxy (nginx) guardó la IP vieja de la app. Reinícialo (`docker compose restart NOMBRE`) o haz que vuelva a resolver el nombre, como `laboratorio/balanceador/nginx.conf` (`resolver` y `resolve`) |
| `/salud` responde pero `/listo` da 503 | La API no llega a su base de datos. Corre `bash scripts/tres-preguntas.sh`. ¿Quedó una falla aplicada? `bash scripts/provocar-falla.sh ninguna` |
| `probar-fronteras.sh` dice `ERROR (¿existe la red …?)` | El laboratorio está apagado, o encendiste el de afán. Las redes se crean con `docker compose up` |
| Una petición normal tuya recibe `403` | El WAF la confundió con un ataque (falsa alarma). Mira la regla en `docker compose logs borde` y busca su número. Para seguir: modo `DetectionOnly`, y anótalo en tu evidencia |
| La falla C no falla | La clave de la base de datos se fija la primera vez que se crea su volumen. Si cambiaste `DB_PASSWORD` antes, `docker compose down -v` y enciende de nuevo |
| En Git Bash: `the input device is not a TTY` | Agrega `-T` después de `exec` (los scripts ya lo hacen), o usa `winpty docker compose exec …` |
| En PowerShell: `URL=... : The term 'URL=...' is not recognized` | Usa Git Bash, o en PowerShell: `$env:URL="http://localhost:8080"; bash villa-nube/scripts/verificar.sh` |
| Todo va muy lento | Cierra minikube (`minikube stop`) y otros laboratorios; el de hoy usa cinco contenedores pequeños |

**Retos opcionales, si terminas antes**

- **Completa las fronteras.** `ejercicios/completa/fronteras.yaml`: Mercado Raíces con un panel y una base de datos. Llena cada `____` y explica cada red con una flecha de la tabla de flujos.
- **Más a fondo.** `docs/guia-redes.md`: direcciones privadas, TTL del DNS, grupos de seguridad, balanceadores, el WAF por dentro y cómo se conectan muchas redes, con preguntas y respuestas.
- **El mismo dibujo en AWS.** `aws-opcional/` tiene la VPC, las subredes, los grupos de seguridad, el balanceador y el WAF en Terraform. Sin cuenta: `bash sin-cuenta/plan-sin-cuenta.sh tu-usuario`. Busca **Flujo 1**, **Flujo 2** y **Flujo 3** en `main.tf`: ¿coinciden con tu tabla? ¿Por qué las reglas dicen «desde este grupo» y no «desde esta IP»?
- **DNS que decide.** Lee `aws-opcional/dns-failover.tf.ejemplo`: un nombre que cambia de región cuando la principal falla, y otro que responde con la región más cercana. ¿Qué es el TTL y por qué importa en una emergencia? ¿Qué pasa con la base de datos?
- **Muchas redes, muchas cuentas.** En empresas grandes hay decenas de VPC. Investiga la diferencia entre **VPC peering** (conecta dos redes, una a una) y **Transit Gateway** (un centro al que se conectan todas). ¿Con cuántas VPC deja de ser práctico el peering? ¿Y qué resuelve **PrivateLink**?
- **Una falsa alarma a propósito.** Sube la paranoia del WAF: en `compose.yaml`, `PARANOIA: "3"`. Vuelve a correr `probar-waf.sh`. ¿Alguna petición normal empezó a fallar? Así se ve el costo de «más seguro».
- **Límite por usuario.** El WAF de AWS de `aws-opcional` bloquea una IP que haga demasiadas peticiones. ¿Cómo lo harías en el balanceador nginx? Pista: `limit_req`.
- Ayuda a otra persona de tu sala: explicar es la mejor forma de aprender.

**Respuestas de «Redes en 10 minutos»**

1. La primera: el nombre no resuelve. El directorio no tiene a nadie llamado `base-dato`.
2. No. El balanceador solo está en la red `aplicacion` y la base de datos solo en `datos`: no comparten ninguna red, así que para él ese nombre no existe.
3. Con `ports: ["5432:5432"]`, cualquiera que alcance tu computador por la red entra a la base de datos. Sin `ports`, solo la alcanzan los contenedores de su misma red.
4. En capa 7: para negar una ruta hay que leer la petición, y capa 4 no la lee.

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
