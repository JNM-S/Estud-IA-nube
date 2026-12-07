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
- [ ] Opcional: Platzi M4 · Redes avanzadas y conectividad.

**No puedo usar Docker.** Usa **Codespaces** (la guía está en `docs/guia-codespaces.md`). Si tampoco funciona, haz la clase con las **salidas guardadas** en `ejercicios/salidas/`: son lo que mostró la terminal en un ensayo real de toda la clase. Cada ejercicio te dice cuál leer. Escribe en tu evidencia «analizado con salidas guardadas»: es válido.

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

**Paso 2 · Haz la lista** sin mirar `compose.yaml`. Abre `laboratorio/compose.inseguro.yaml` y la salida de `que-esta-expuesto.sh`:

| # | ¿Qué está expuesto? | ¿Quién lo necesita desde afuera? | ¿Qué riesgo trae? |
| --- | --- | --- | --- |
| 1 | | | |
| 2 | | | |
| 3 | | | |
| 4 | | | |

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

**Paso 2 · Completa la tabla de flujos de Villa Nube.** Mira el diagrama del inicio y `laboratorio/compose.yaml` (busca `networks:` en cada servicio).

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

**Paso 4 · Lee una fila con atención.** «zona aplicación → base-datos: NO RESUELVE». El balanceador ni siquiera puede **preguntar** por la base de datos: para él, ese nombre no existe. ¿Por qué eso es más fuerte que una regla que dice «prohibido»? ______________________

**Piensa como arquitecto.** Cada fila de tu tabla debería poder decir **por qué** existe. Si una flecha no tiene razón de negocio, sobra. ¿Hay alguna flecha en la tabla de Villa Nube que quitarías? ______________________

> **Sin Docker:** `ejercicios/salidas/04-fronteras-seguro.txt` y `05-expuesto-seguro.txt`.

## Ejercicio 5 · Las tres fallas y las tres preguntas

*En parejas · 20 minutos.* Una persona provoca la falla; la otra diagnostica sin mirar. Después cambian.

**Qué vas a aprender:** a distinguir una falla de **nombre**, de **puerta** y de **permiso** por sus síntomas, en orden, sin abrir nada.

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

**Paso 2 · Predice antes de diagnosticar.** `/salud` responde y `/listo` no. ¿Cuál de las tres preguntas crees que va a fallar? Escríbelo: ______________________

**Paso 3 · Diagnostica**

```bash
bash scripts/tres-preguntas.sh
cd laboratorio && docker compose logs --tail 5 api-1 && cd ..
```

**Paso 4 · Repite con las fallas B y C** y completa la tabla:

| Falla | /listo | ¿Qué pregunta falló? | El mensaje de error (la parte que importa) | ¿Qué cambiarías? |
| --- | --- | --- | --- | --- |
| A | | | | |
| B | | | | |
| C | | | | |

**Paso 5 · Deja todo como estaba**

```bash
bash scripts/provocar-falla.sh ninguna
```

**Para entender.** Las tres fallas dan el **mismo síntoma** al usuario (503) y el mismo mensaje en `/listo`. La diferencia está en el registro y en el orden de las preguntas:

- **¿Resuelve el nombre?** Si no, ningún puerto ni clave importa: el nombre no existe para quien pregunta. Revisa cómo se escribe y si ambos están en la misma red.
- **¿Conecta a la puerta?** `refused` (rechazada) quiere decir «llegué, pero nadie atiende en ese puerto». `timed out` (sin respuesta) quiere decir «algo en el camino descarta los paquetes»: casi siempre un cortafuegos o una regla.
- **¿Me acepta?** Llegaste y alguien atendió, pero dijo que no: usuario, clave o permiso.

Ninguna de las tres se arregla publicando el puerto de la base de datos. Abrir todo solo esconde la pregunta.

> **Sin Docker:** `ejercicios/salidas/07-falla-a-dns.txt`, `07-falla-b-puerta.txt` y `07-falla-c-permiso.txt`. Ojo: el nombre del archivo dice la respuesta. Predice primero.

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

| Ruta | Capa 7 (8080) | Capa 4 (9000) | ¿Por qué la diferencia? |
| --- | --- | --- | --- |
| `/interno/reportes` | | | |
| `/balanceador/salud` | | | |

**Para entender.** Un WAF **en modo solo anotar** es un control **diseñado**, no **aplicado**: tu sistema tiene un WAF, pero no detiene nada. Se usa a propósito al encender un WAF nuevo, para descubrir qué peticiones legítimas bloquearía (falsas alarmas) antes de bloquear de verdad. El riesgo es olvidarlo así. En tu evidencia, escribe siempre en qué modo está.

**Piensa como arquitecto.** El WAF detuvo `' OR '1'='1`. ¿Eso quiere decir que la aplicación ya no necesita validar sus datos? ¿Qué pasa con un ataque que el WAF **no** conoce? ______________________

> **Sin Docker:** `ejercicios/salidas/08-waf-bloquea.txt`, `09-waf-solo-anota.txt` y `06-capas.txt`.

## Ejercicio 7 · Tu proyecto: flujos, riesgos y fronteras

*Individual o en equipo · 25 minutos.* Es la evidencia de la clase.

**Qué vas a aprender:** a aplicar lo de hoy en tu propio servicio y a declarar con honestidad qué está aplicado y qué es diseño.

**Paso 1 · Copia la plantilla.** `plantillas/tabla-de-flujos.md` → en tu proyecto, `docs/red-clase-07.md`.

**Paso 2 · Llena las partes 1 a 3:** el recorrido, los flujos necesarios y lo que queda expuesto.

**Paso 3 · Pon tu proyecto detrás de un borde.**

- Si usas un **proyecto de práctica**, ya está hecho. Desde `clases/clase-07/proyectos`:

```bash
docker compose -f mercado-raices.yaml up -d --build      # o bici-barrio.yaml, o biblioteca-barrio.yaml
curl -s http://localhost:8080/productos                   # /estaciones en BiciBarrio, / en la biblioteca
curl -s -o /dev/null -w '%{http_code}\n' -G http://localhost:8080/productos --data-urlencode "q=' OR '1'='1"
docker compose -f mercado-raices.yaml down
```

- Si tienes **proyecto propio**, copia `proyectos/mi-proyecto.plantilla.yaml` y reemplaza lo que está en MAYÚSCULAS. Cada red que escribas debe corresponder a una flecha de tu tabla.

**Paso 4 · Dos riesgos y sus controles** (parte 4 de la plantilla). Ejemplos de riesgos: «la base de datos queda alcanzable desde internet», «un ataque de inyección llega a la API», «la clave de la base de datos está en el repositorio», «una sola IP hace miles de peticiones». Para cada uno: un control y lo que ese control **no** resuelve.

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
- **El mismo dibujo en AWS.** `aws-opcional/` tiene la VPC, las subredes, los grupos de seguridad, el balanceador y el WAF en Terraform. Sin cuenta: `bash sin-cuenta/plan-sin-cuenta.sh tu-usuario`. Busca **Flujo 1**, **Flujo 2** y **Flujo 3** en `main.tf`: ¿coinciden con tu tabla? ¿Por qué las reglas dicen «desde este grupo» y no «desde esta IP»?
- **DNS que decide.** Lee `aws-opcional/dns-failover.tf.ejemplo`: un nombre que cambia de región cuando la principal falla, y otro que responde con la región más cercana. ¿Qué es el TTL y por qué importa en una emergencia? ¿Qué pasa con la base de datos?
- **Muchas redes, muchas cuentas.** En empresas grandes hay decenas de VPC. Investiga la diferencia entre **VPC peering** (conecta dos redes, una a una) y **Transit Gateway** (un centro al que se conectan todas). ¿Con cuántas VPC deja de ser práctico el peering? ¿Y qué resuelve **PrivateLink**?
- **Una falsa alarma a propósito.** Sube la paranoia del WAF: en `compose.yaml`, `PARANOIA: "3"`. Vuelve a correr `probar-waf.sh`. ¿Alguna petición normal empezó a fallar? Así se ve el costo de «más seguro».
- **Límite por usuario.** El WAF de AWS de `aws-opcional` bloquea una IP que haga demasiadas peticiones. ¿Cómo lo harías en el balanceador nginx? Pista: `limit_req`.
- Ayuda a otra persona de tu sala: explicar es la mejor forma de aprender.

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
