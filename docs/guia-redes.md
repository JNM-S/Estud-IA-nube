# Guía temática · Redes para la nube, sin miedo

Nube Intermedio · apoyo de la Clase 7. Esta guía explica, desde cero y con calma, las ideas de red que usamos en la clase: direcciones, puertos, nombres, zonas, balanceadores, cortafuegos y WAF. No necesitas experiencia previa. Cada sección termina con lo mismo visto en AWS, Azure y Google Cloud, y con una pregunta para comprobar.

Si tienes poco tiempo, lee las secciones 1, 2, 3 y 6: son las que más se usan en clase.

## 1. Direcciones IP y puertos

Toda máquina conectada a una red tiene una **dirección IP**: un número que la identifica, como `172.20.0.3` o `10.20.0.15`. Un contenedor de Docker también tiene la suya, aunque viva dentro de tu computador.

Dentro de una misma dirección pueden atender muchos programas a la vez. Cada uno escucha en un **puerto**, un número del 1 al 65535. Algunos puertos son costumbre:

| Puerto | Quién suele atender | En el curso |
| --- | --- | --- |
| 80 | Sitios web sin cifrar (HTTP) | La biblioteca estática |
| 443 | Sitios web cifrados (HTTPS) | Lo que usarías en producción |
| 5432 | PostgreSQL | La base de datos de Villa Nube |
| 8080 | Aplicaciones web en desarrollo | La API de Villa Nube y el borde |
| 22 | Acceso remoto a servidores (SSH) | Nunca debería estar abierto a todo internet |

La analogía que usamos en clase: la IP es el **edificio** y el puerto es el **apartamento**. Para entregar algo necesitas las dos cosas: `172.20.0.3:5432`.

Hay direcciones especiales que vale la pena reconocer:

- `127.0.0.1` (o `localhost`): «este mismo computador». Lo que escucha ahí no se alcanza desde ningún otro lado.
- `0.0.0.0`: cuando un programa escucha en ella quiere decir «en **todas** mis direcciones»: la de tu wifi, la de tu red de oficina y, en un servidor en la nube, la pública.
- `10.x.x.x`, `172.16.x.x` a `172.31.x.x` y `192.168.x.x`: direcciones **privadas**. No existen en internet; solo dentro de una red. Docker usa las `172.x` para sus redes, y AWS sugiere las `10.x` para las VPC.

**En la nube.** Cada máquina, contenedor o base de datos recibe una IP privada dentro de la red virtual (VPC en AWS y Google, VNet en Azure). Solo algunas piezas, como un balanceador público, reciben además una IP pública.

**Compruébalo.** Una base de datos escucha en `0.0.0.0:5432` en un servidor de la nube con IP pública. ¿Quién puede intentar conectarse?

## 2. DNS: nombres en vez de números

Las direcciones IP son difíciles de recordar y, sobre todo, **cambian**: cuando Docker recrea un contenedor, cuando la nube reemplaza una máquina, cuando un balanceador escala. Por eso los programas se buscan por **nombre**, y el **DNS** traduce el nombre a la dirección del momento.

```text
la API pregunta:  ¿dónde está base-datos?
el DNS responde:  172.20.0.3
la API conecta:   172.20.0.3:5432
```

Docker Compose trae un DNS interno: el **nombre de cada servicio** es su nombre en la red. Por eso, en Villa Nube, la API usa `DB_HOST: base-datos` y nunca una IP. Si escribes `base-dato`, el DNS responde «no conozco a nadie con ese nombre» y la conexión ni siquiera empieza.

Dos detalles que causan problemas reales:

- **Las respuestas se guardan un tiempo.** Quien pregunta suele recordar la respuesta para no preguntar siempre. En internet ese tiempo se llama **TTL** (por ejemplo, 300 segundos). Si cambias un registro DNS, algunos usuarios siguen yendo a la dirección vieja hasta que vence. En el laboratorio, nginx hacía lo mismo: guardaba la IP de la API al arrancar y, si la API se recreaba, respondía 502. Lo resolvimos con `resolver 127.0.0.11 valid=5s` y `resolve`.
- **El DNS solo responde a quien puede preguntar.** En Docker, un contenedor solo resuelve los nombres de los contenedores con los que comparte red. Por eso «no resuelve» es también una frontera.

**En la nube.** AWS tiene Route 53 (público y privado), Azure tiene Azure DNS y zonas privadas, Google tiene Cloud DNS. Los servicios administrados te dan un nombre, no una IP: un balanceador de AWS se llama algo como `villa-nube-alb-123.us-east-1.elb.amazonaws.com`.

**Compruébalo.** ¿Por qué es mala idea escribir `DB_HOST: 172.20.0.3` aunque hoy funcione?

## 3. Redes y zonas: quién puede ver a quién

Una **red** agrupa a las piezas que se pueden comunicar. La idea central de la Clase 7 es repartir el sistema en **zonas** y poner cada pieza solo en las que necesita:

![El recorrido por las tres zonas](../clases/clase-07/img/recorrido.png)

| Zona | Quién vive ahí | Quién entra |
| --- | --- | --- |
| Pública | El borde (o el balanceador público) | Cualquiera en internet, por un solo puerto |
| De aplicación | Balanceador interno y las copias de la API | Solo el borde |
| De datos | La base de datos | Solo la API |

Las piezas que están en **dos zonas** son los **puentes** (el borde, la API). Todo lo que pasa de una zona a otra pasa por ellas, y por eso se vigilan más.

En Docker Compose, las zonas son redes y cada servicio declara las suyas con `networks:`. `internal: true` marca una red sin salida a internet y sin puertos publicados. En la nube, las zonas son **subredes**:

| | Subred pública | Subred privada |
| --- | --- | --- |
| Ruta a internet | Sí, a través de una puerta de enlace (Internet Gateway) | No entra nada desde internet |
| Qué vive ahí | Balanceadores públicos, a veces un NAT | Aplicaciones, bases de datos |
| Para salir a internet | Directo | Necesita un NAT Gateway, que cobra por hora y por dato |

**Mínimo privilegio aplicado a la red** quiere decir: cada flecha que existe tiene una razón del negocio, y lo que no tiene razón, no existe. Es mejor que una pieza ni siquiera pueda **ver** a otra que confiar en una regla que la prohíbe.

**Compruébalo.** En Villa Nube, ¿qué dos contenedores son puentes entre zonas?

## 4. Cortafuegos y grupos de seguridad: las reglas de paso

Las zonas dicen quién está cerca de quién. Las **reglas** dicen qué puede pasar entre ellos: desde dónde, hacia qué puerto. En la nube, la herramienta del día a día es el **grupo de seguridad** (AWS), el **NSG** (Azure) o las **reglas de cortafuegos de VPC** (Google).

Una regla de entrada responde dos preguntas: **¿desde dónde?** y **¿por qué puerto?** La forma madura de escribirla en AWS es «desde otro grupo», no «desde una IP»:

```hcl
# Flujo 3: solo la app llega a la base de datos, y solo por el 5432
resource "aws_vpc_security_group_ingress_rule" "app_a_base_datos" {
  security_group_id            = aws_security_group.base_datos.id
  referenced_security_group_id = aws_security_group.app.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}
```

Si mañana la app tiene diez copias con IP nuevas, la regla sigue siendo la misma: «quien tenga el grupo `app`». Está completo en `clases/clase-07/aws-opcional/main.tf`.

![La misma red en AWS](../clases/clase-07/img/aws.png)

Dos reglas que nunca deberías ver en un proyecto real:

- `0.0.0.0/0` hacia una base de datos o hacia el puerto 22: el mundo entero puede intentar entrar.
- «Todos los puertos» para «descartar el cortafuegos» mientras se depura: casi siempre se olvida quitarla.

**Compruébalo.** Una regla dice «entrada al 5432 desde 10.20.0.0/16». ¿Es mejor o peor que «desde el grupo app»? ¿Por qué?

## 5. Publicar un puerto en Docker

Un contenedor no se alcanza desde tu computador hasta que publicas un puerto con `ports`:

| Lo que escribes | Qué pasa |
| --- | --- |
| `"8080:8080"` | Abre el 8080 en **todas** las direcciones de tu computador (`0.0.0.0`) y lo pasa al 8080 del contenedor |
| `"127.0.0.1:8080:8080"` | Igual, pero solo desde tu propio computador |
| `"8081:8080"` | Lo que llegue a tu 8081 va al 8080 del contenedor |
| (sin `ports`) | Nadie de afuera llega; solo los contenedores de su red |

Para saber qué está publicado: `docker compose ps` (la columna `PORTS`, las entradas con flecha `->`) o `bash scripts/que-esta-expuesto.sh`.

Un detalle que sorprende: Docker administra sus propias reglas de cortafuegos para los puertos publicados, y su documentación advierte que publicar un puerto es inseguro por defecto. No confíes en que «el cortafuegos del servidor lo bloquea»: si no quieres exponerlo, no lo publiques.

**Compruébalo.** ¿Qué diferencia hay entre `5432/tcp` y `0.0.0.0:5432->5432/tcp` en la columna `PORTS`?

## 6. Diagnosticar: las tres preguntas

Cuando algo no conecta, el error puede estar en tres lugares distintos, y se descubren **en orden**:

![Las tres preguntas](../clases/clase-07/img/tres-preguntas.png)

| Pregunta | Si falla, el mensaje suele decir | Causas comunes | Cómo lo compruebas |
| --- | --- | --- | --- |
| 1. ¿Resuelve el nombre? | `failed to resolve host`, `Temporary failure in name resolution`, `Name or service not known`, `NXDOMAIN` | Nombre mal escrito; no comparten red; registro DNS inexistente | `getent hosts NOMBRE` o `nslookup NOMBRE` desde quien pregunta |
| 2. ¿Conecta a la puerta? | `Connection refused` (rápido) · `timed out` (tarda) | Puerto equivocado; el servicio no arrancó; un cortafuegos descarta | `nc -z NOMBRE PUERTO` o el script `tres-preguntas.sh` |
| 3. ¿Me acepta? | `password authentication failed`, `403 Forbidden`, `401 Unauthorized`, `AccessDenied` | Clave, usuario, permisos, una regla del WAF | El registro del servicio que rechaza |

Dos ideas para quedarse:

- **Refused y timed out son distintos.** Refused: llegaste y alguien te dijo «aquí no atiende nadie». Timed out: nadie dijo nada, porque algo en el camino tiró los paquetes. En la nube, un grupo de seguridad mal escrito casi siempre se ve como **timed out**.
- **Pregunta desde el lugar correcto.** Que tú llegues a la base de datos desde tu computador no dice nada sobre si la API llega. Por eso `tres-preguntas.sh` corre **dentro** de la API.

Y la regla de oro: **abrir todo no es diagnosticar.** Si el nombre está mal escrito, publicar el puerto no sirve de nada y deja una puerta abierta.

**Compruébalo.** El registro dice `connection to server at "172.19.0.2", port 5432 failed: FATAL: password authentication failed`. ¿Qué preguntas pasaron y cuál falló?

## 7. Balanceadores: capa 4 y capa 7

Un **balanceador** recibe las peticiones y las reparte entre varias copias de un servicio. Así, si una copia cae, las otras siguen atendiendo, y se pueden agregar copias cuando hay más gente.

![Capa 7 y capa 4](../clases/clase-07/img/capas.png)

| | Capa 4 (transporte) | Capa 7 (aplicación) |
| --- | --- | --- |
| Qué ve | Direcciones y puertos: el sobre | La petición completa: ruta, cabeceras, cuerpo |
| Qué puede hacer | Repartir conexiones, muy rápido, de cualquier protocolo | Decidir por ruta, reescribir, agregar cabeceras, contestar él mismo, reintentar |
| Cuándo se usa | Bases de datos, protocolos que no son web, mucho tráfico, IP fija | APIs y sitios web, varias aplicaciones detrás de un mismo nombre |
| AWS | Network Load Balancer | Application Load Balancer |
| Azure | Azure Load Balancer | Application Gateway |
| Google | Balanceador de red | Balanceador HTTP(S) |

El balanceador también hace **chequeos de salud**: pregunta a cada copia si está lista (en Villa Nube, `/listo`, igual que la readiness de la Clase 6) y deja de enviar tráfico a las que no responden.

**Compruébalo.** Necesitas que `/admin` responda 403 para todo el mundo. ¿Qué tipo de balanceador usas?

## 8. WAF: el cortafuegos que lee las peticiones

Un cortafuegos normal decide por dirección y puerto. Un **WAF** (cortafuegos de aplicación web) lee el **contenido** de cada petición web y la compara con reglas que describen ataques conocidos:

![Cómo decide el WAF](../clases/clase-07/img/waf.png)

| Familia de reglas (OWASP CRS) | Busca | Ejemplo de ataque |
| --- | --- | --- |
| 942 · Inyección SQL | Fragmentos de SQL donde debería haber datos | `?id=1' OR '1'='1` |
| 941 · XSS | Código para el navegador escondido en un campo | `<script>alert(1)</script>` |
| 930 · Lectura de archivos | Subir de carpeta para leer archivos del servidor | `../../etc/passwd` |
| 932 · Ejecución de comandos | Comandos del sistema dentro de un parámetro | `; cat /etc/passwd` |
| 913 · Herramientas de ataque | Programas conocidos de escaneo | `User-Agent: sqlmap` |

El CRS funciona por **puntaje**: cada regla que coincide suma puntos y, al llegar al umbral (5 en el laboratorio), la petición se bloquea con 403. El **nivel de paranoia** (de 1 a 4) decide cuántas reglas se activan: más alto detecta más, pero también bloquea más peticiones legítimas (**falsas alarmas**).

Los tres modos:

| Modo | Qué hace | Cuándo |
| --- | --- | --- |
| `On` (bloquear) | Detiene y anota | Cuando ya revisaste las falsas alarmas |
| `DetectionOnly` (solo anotar) | Deja pasar y anota | Al encender un WAF nuevo, una o dos semanas |
| `Off` | Nada | Nunca sin dejarlo escrito |

Lo que un WAF **no** hace: corregir errores de lógica de tu aplicación, detener a alguien con una clave robada, reconocer un ataque que no tiene regla. No reemplaza validar los datos en la aplicación. Y es un componente más, que también se configura mal: en el caso Capital One de 2019, según los análisis públicos, el WAF mal configurado fue la puerta de entrada.

**En la nube.** AWS WAF (con grupos de reglas administradas como `AWSManagedRulesCommonRuleSet` y `AWSManagedRulesSQLiRuleSet`), Azure WAF y Google Cloud Armor. Cobran por regla y por cantidad de peticiones.

**Compruébalo.** Tu WAF está en `DetectionOnly`. ¿Es correcto escribir en tu evidencia «el sistema está protegido por un WAF»?

## 9. Conectar muchas redes

Las empresas grandes no tienen una red: tienen decenas, una por equipo o por ambiente. Para que se hablen hay tres herramientas, que en el curso solo se ven en diagrama:

| Herramienta | Qué hace | Cuándo |
| --- | --- | --- |
| **Peering** (emparejamiento) | Conecta dos redes, una con otra | Pocas redes. Con muchas, el número de conexiones crece muy rápido: 10 redes necesitan 45 |
| **Transit Gateway** (AWS) · Virtual WAN (Azure) · Network Connectivity Center (Google) | Un centro al que se conectan todas | Muchas redes, reglas centralizadas |
| **PrivateLink** (AWS) · Private Link (Azure) · Private Service Connect (Google) | Expone **un servicio** a otra red sin conectar las redes completas | Consumir un servicio de otro equipo o de un proveedor sin abrir tu red |

Y el DNS también puede **decidir**: Route 53, Traffic Manager o Cloud DNS pueden responder con la región más cercana al usuario (**por latencia**) o cambiar a una región de respaldo cuando la principal falla su chequeo de salud (**conmutación ante fallo**). Ojo: el DNS mueve el tráfico, no los datos. Hay un ejemplo en `clases/clase-07/aws-opcional/dns-failover.tf.ejemplo`.

**Compruébalo.** Tu empresa tiene 3 redes y va a llegar a 20. ¿Peering o un centro de tránsito?

## 10. Respuestas

1. Sección 1: cualquiera en internet que llegue a esa IP pública.
2. Sección 2: porque la IP cambia cuando el contenedor se recrea; el nombre del servicio es lo estable.
3. Sección 3: el borde (pública y aplicación) y las API (aplicación y datos).
4. Sección 4: peor. «Toda la VPC» incluye piezas que no necesitan la base de datos; «desde el grupo app» es mínimo privilegio.
5. Sección 5: `5432/tcp` es un puerto solo para su red; `0.0.0.0:5432->5432/tcp` está publicado en todas las direcciones de tu computador.
6. Sección 6: el nombre resolvió y la puerta conectó; falló la tercera (permiso: la clave).
7. Sección 7: capa 7, porque hay que leer la ruta.
8. Sección 8: no. El WAF está diseñado y encendido, pero no detiene nada: escribe el modo.
9. Sección 9: un centro de tránsito; con 20 redes, el peering necesitaría 190 conexiones.

## Fuentes para profundizar

- Docker: [Networking in Compose](https://docs.docker.com/compose/how-tos/networking/) y [Port publishing and mapping](https://docs.docker.com/engine/network/port-publishing/).
- OWASP: [Core Rule Set](https://coreruleset.org/) y [OWASP Top 10](https://owasp.org/www-project-top-ten/).
- AWS: [Security groups](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-groups.html), [Application Load Balancer](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/introduction.html), [AWS WAF](https://docs.aws.amazon.com/waf/latest/developerguide/waf-chapter.html).
- Caso Capital One: [Krebs on Security, 2019](https://krebsonsecurity.com/2019/08/what-we-can-learn-from-the-capital-one-hack/).

> Material de apoyo generado con asistencia de IA a partir de las fuentes citadas y revisado por el profesor del curso.
