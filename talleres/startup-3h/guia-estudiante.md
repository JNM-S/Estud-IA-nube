# Taller Startup en 3 horas — Guía del estudiante

Taller extra · Estud-IA, Arquitectura en la nube, nivel intermedio · David Felipe Lemus Giraldo y Emanuel Madrid Restrepo

## Antes de empezar

En 3 horas tu equipo publica una app real en internet, armada con tres servicios administrados y un pipeline que la prueba y la despliega en cada cambio. No instalas nada: todo se hace desde el navegador.

| Pieza | Plataforma | Qué hace | Costo en el taller |
| --- | --- | --- | --- |
| Código | GitHub | Guarda el código y corre las pruebas (GitHub Actions) | Gratis |
| Base de datos | Supabase | PostgreSQL administrado: guarda los registros de tu app | Plan gratuito |
| API | Render | Recibe las peticiones, valida y habla con la base de datos | Plan gratuito |
| Frontend | Vercel | La página que ve el usuario en el navegador | Plan Hobby (gratuito) |

Administrado significa que tú no instalas, parchas ni vigilas servidores: el proveedor lo hace. Tú solo traes el código y la configuración.

```mermaid
flowchart LR
    U["Navegador<br/>(celular o PC)"] -- HTTPS --> V["Vercel<br/>frontend · API_URL"]
    V -- JSON --> R["Render<br/>API · DATABASE_URL"]
    R -- SQL --> S["Supabase<br/>PostgreSQL · RLS"]
    G["GitHub<br/>código · pruebas · deploy hook"] -. cada push .-> V
    G -. solo si pasan las pruebas .-> R
    style R fill:#FF7C1A,stroke:#FF7C1A,color:#000
    style G fill:#000,stroke:#000,color:#fff
```

*Línea continua: petición del usuario. Línea punteada: despliegue del código.*

Cuando alguien guarda un registro, la petición pasa por Vercel, Render y Supabase. Cuando cambias el código, Vercel despliega en cada push; desde la Misión 4, Render despliega solo si pasan las pruebas.

### Checklist antes de llegar

- [ ] Tengo cuenta en GitHub y sé mi usuario y contraseña.
- [ ] Entré a supabase.com, render.com y vercel.com con el botón **Continue with GitHub** (así no creas contraseñas nuevas).
- [ ] Uso Chrome, Edge o Firefox actualizado.
- [ ] Tengo abierto un bloc de notas para la hoja de datos de abajo.

### Roles del equipo (rotan en cada misión)

- **Piloto**: tiene el teclado y hace los clics.
- **Copiloto**: lee la guía en voz alta, paso por paso, y no deja saltar pasos.
- **Verificador**: revisa el resultado esperado de la misión y anota los datos en la hoja.

Todo el equipo trabaja sobre las cuentas del **dueño del repositorio**, la persona que crea el repo en la Misión 0.

### Hoja de datos del equipo

Vas a copiar estos datos de una plataforma y pegarlos en otra. Llénala a medida que avanzas.

| Dato | Dónde lo consigues | Dónde lo pegas | Valor |
| --- | --- | --- | --- |
| Variante elegida | Misión 0 | Render: `VARIANTE` |  |
| URL del repositorio | GitHub, Misión 0 | Render y Vercel |  |
| Contraseña de la base de datos | Supabase, Misión 1 | Dentro de `DATABASE_URL` |  |
| `DATABASE_URL` (Session pooler) | Supabase → Connect, Misión 1 | Render: `DATABASE_URL` |  |
| URL de la API | Render, Misión 2 | Vercel: `API_URL` |  |
| URL del frontend | Vercel, Misión 3 | Render: `CORS_ORIGIN` |  |
| Deploy hook de Render | Render → Settings, Misión 4 | GitHub: secreto `RENDER_DEPLOY_HOOK` |  |

La contraseña, `DATABASE_URL` y el deploy hook son **secretos**: nunca los pegues en el código, en el chat del grupo ni en una foto.

### Agenda

| Hora | Bloque | Minutos |
| --- | --- | --- |
| 0:00 | Gancho: del push a internet en 90 segundos (lo hace el profesor) | 10 |
| 0:10 | Capítulo teórico: administrado o nube grande | 15 |
| 0:25 | Misión 0: tu idea y tu repositorio | 25 |
| 0:50 | Misión 1: base de datos en Supabase | 20 |
| 1:10 | Misión 2: API en Render | 25 |
| 1:35 | Pausa | 10 |
| 1:45 | Misión 3: frontend en Vercel | 25 |
| 2:10 | Misión 4: pruebas y despliegue con GitHub Actions | 30 |
| 2:40 | Demo day, ADR del equipo y cierre | 20 |

**Regla de oro:** si llevas 5 minutos atascado en el mismo paso, mira primero la tabla *Si algo falla* de la misión y después levanta la mano. Atascarse es parte del taller.

## Capítulo teórico · Administrado o nube grande (15 min)

La misma app se puede montar en AWS o en plataformas administradas como Vercel, Render y Supabase. Lo que cambia es cuánta responsabilidad asumes y cuánto control conservas. Ninguna opción es mejor en abstracto: se elige según el contexto, y esa elección se deja por escrito.

### El concepto: un espectro de abstracción

Entre más arriba subes en el espectro, menos administras tú y menos puedes cambiar.

| Nivel | Qué entregas tú | Qué administra el proveedor | Ejemplos |
| --- | --- | --- | --- |
| Servidor propio | Todo: equipo, red, sistema, app | Nada | Un servidor en la oficina |
| IaaS | Sistema operativo, runtime, app, red virtual | Hardware y virtualización | Amazon EC2 |
| Contenedores administrados | Imagen de contenedor y configuración | Servidores, balanceo, escalado | Amazon ECS con Fargate |
| PaaS | Código y variables de entorno | Todo lo de abajo, más el runtime | Render, Azure App Service |
| BaaS | Tablas, reglas y datos | La base de datos completa y su operación | Supabase, Firebase |
| Funciones (serverless) | Funciones sueltas | Todo, y cobra por ejecución | AWS Lambda |

**Modelo de responsabilidad compartida.** AWS lo resume como seguridad *de* la nube frente a seguridad *en* la nube: el proveedor protege la infraestructura y lo que te toca a ti depende de los servicios que elijas ([AWS](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/shared-responsibility.html)). La propia AWS señala que, al modernizar, más responsabilidad pasa al proveedor y que usar servicios administrados es una buena práctica de su marco ([AWS](https://docs.aws.amazon.com/prescriptive-guidance/latest/strategy-accelerating-security-maturity/understanding-the-security-scope.html)). Supabase usa la misma lógica: asegura la infraestructura y tú respondes por el tratamiento de datos, el consentimiento y los permisos de tu app ([Supabase](https://supabase.com/docs/guides/security/gdpr-compliance)).

**Dato para la discusión:** las plataformas administradas suelen ser una capa encima de las nubes grandes. Cada proyecto de Supabase se crea en una región de AWS que tú eliges, y ahí quedan la base de datos y sus copias ([Supabase](https://supabase.com/legal/privacy-resources/data-residency-and-transfers-faq)). Con Supabase no dejas AWS: le pagas a alguien para que lo opere por ti.

### La misma app en dos arquitecturas

```mermaid
flowchart LR
    subgraph T["En el taller"]
        direction LR
        T1["Vercel"] --> T2["Render"] --> T3["Supabase"]
        T4["Variables en Render"]
    end
    subgraph A["En AWS"]
        direction LR
        A1["S3 + CloudFront"] --> A2["ECS Express Mode<br/>(Fargate)"] --> A3["RDS for PostgreSQL"]
        A4["Secrets Manager"]
    end
```

*Frontend, API, base de datos y secretos: las mismas cuatro piezas en cada carril.*

Las cuatro piezas son las mismas en los dos carriles. En AWS, además, diseñas la red privada, los permisos, los secretos y el monitoreo; en el taller eso lo resuelve cada plataforma.

| Pieza | En el taller | En AWS | Lo que configuras de más en AWS |
| --- | --- | --- | --- |
| Frontend | Vercel | S3 + CloudFront (o Amplify Hosting) | Bucket, distribución CDN, certificado, dominio |
| API | Render | ECS Express Mode (Fargate + balanceador), o Lambda + API Gateway | Imagen de contenedor en ECR, roles IAM, red |
| Base de datos | Supabase | RDS for PostgreSQL | Subredes privadas, security groups, copias, parámetros |
| Secretos | Variables en Render | Secrets Manager o Parameter Store | Quién puede leer cada secreto (IAM) |
| Red | Invisible | VPC, subredes, tablas de rutas | Todo el diseño de red |
| Logs y métricas | Panel de cada plataforma | CloudWatch | Alarmas, retención, paneles |
| CI/CD | GitHub Actions + deploy hook | GitHub Actions con OIDC, o CodePipeline | Roles para que el pipeline despliegue |

**Ojo con App Runner.** Era el equivalente más cercano a Render, pero AWS lo cerró a clientes nuevos desde el 30 de abril de 2026 y recomienda ECS Express Mode ([AWS](https://docs.aws.amazon.com/apprunner/latest/dg/apprunner-availability-change.html)). Express Mode crea por ti un servicio de ECS sobre Fargate con su URL, un balanceador con SSL/TLS, escalado automático, monitoreo y red ([AWS](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/express-service-overview.html)). No cobra extra: pagas los recursos que crea, como Fargate y el balanceador ([AWS](https://docs.amazonaws.cn/en_us/AmazonECS/latest/developerguide/express-service-overview.html)). Hasta la nube grande se está moviendo hacia lo administrado.

### Pros y contras

| Criterio | Plataformas administradas (taller) | AWS |
| --- | --- | --- |
| Tiempo hasta estar en línea | Minutos, con clics | Horas o días; menos con plantillas de IaC |
| Curva de aprendizaje | Baja: código y variables | Alta: red, IAM, servicios |
| Control y personalización | Limitado a lo que ofrece la plataforma | Casi total |
| Red privada | La base de datos queda en internet, protegida con contraseña y SSL | La base de datos vive en una subred privada |
| Costo al empezar | Gratis o casi gratis | Bajo, pero fácil de disparar sin alarmas |
| Costo a escala | Sube rápido: pagas el margen de la plataforma | Más barato por unidad si lo optimizas |
| Escalabilidad | Buena hasta cierto punto, según el plan | Muy alta, con más diseño |
| Operación | El proveedor responde por la infraestructura | Tú vigilas, parchas y respondes |
| Cumplimiento y auditoría | Depende de las certificaciones de cada proveedor | Certificaciones amplias y control fino |
| Dependencia del proveedor | Media: tres proveedores, cambiar uno es fácil | Alta si usas servicios propios de AWS |

### Cómo decidir

Inclínate por **plataformas administradas** cuando:

- Estás validando una idea (MVP) y lo que importa es salir rápido.
- El equipo es pequeño y nadie puede estar de guardia por la infraestructura.
- El tráfico es bajo o incierto.

Inclínate por **AWS (o Azure, o Google Cloud)** cuando:

- Hay regulación estricta: banca, salud o datos sensibles que exigen red privada y auditoría.
- El volumen es alto y estable, y el costo por unidad pesa.
- Necesitas integrarte con otros servicios de esa nube o con la red de la empresa.
- La organización ya tiene equipo y estándares de nube.

**La ruta común es evolutiva:** empezar administrado y migrar cuando el negocio lo justifique. Tu API facilita ese camino porque toda la configuración vive en variables de entorno: para moverla se recrean el servicio y las variables, no el código.

### Calidad: los seis pilares de Well-Architected

Para comparar arquitecturas sin caer en gustos usamos el marco Well-Architected de AWS, que evalúa con seis pilares: excelencia operativa, seguridad, confiabilidad, eficiencia de rendimiento, optimización de costos y sostenibilidad ([AWS](https://docs.aws.amazon.com/wellarchitected/latest/framework/definitions.html)). Son los atributos de calidad que vimos en la Clase 2.

| Pilar | En el taller | En AWS bien configurado |
| --- | --- | --- |
| Excelencia operativa | Pipeline con pruebas, deploy hook, logs en cada panel | Infraestructura como código, alarmas y procedimientos de operación |
| Seguridad | Secretos en variables, RLS, CORS, HTTPS automático. Base de datos con dirección pública | IAM de mínimo privilegio, red privada, cifrado con llaves propias, Secrets Manager |
| Confiabilidad | Health check en `/salud` y rollback en Render. Una sola instancia gratuita que se duerme | Varias zonas de disponibilidad, escalado automático, réplicas de base de datos |
| Eficiencia de rendimiento | CDN de Vercel, API y base de datos en la misma región | Tamaño de instancia a la medida, cachés, CDN |
| Optimización de costos | Gratis para empezar, caro por unidad al crecer | Pago por uso con presupuestos y alarmas, más barato si se optimiza |
| Sostenibilidad | Infraestructura compartida; la API se apaga sin tráfico | Recursos al tamaño justo y apagado de lo que no se usa |

### Decisiones de arquitectura (ADR)

Un ADR (*Architecture Decision Record*) es un documento corto que registra y explica una sola decisión de arquitectura; el término lo acuñó Michael Nygard en 2011 ([Martin Fowler](https://www.martinfowler.com/bliki/ArchitectureDecisionRecord.html)). El formato de Nygard trae contexto, decisión, estado y consecuencias ([ThoughtWorks, vía GitHub](https://github.com/peter-evans/lightweight-architecture-decision-records)), y las consecuencias incluyen lo que se vuelve más difícil, no solo lo positivo ([plantilla de Nygard](https://gist.github.com/DmytroLitvinov/8cae5975248ad43e12012e05cad78432)). Estas son las cuatro decisiones detrás del taller.

#### ADR-001 · Usar plataformas administradas en lugar de AWS

- **Estado:** aceptada.
- **Contexto:** taller de 3 horas, participantes sin experiencia, sin presupuesto. Cada equipo debe salir con su app en línea.
- **Decisión:** Vercel, Render y Supabase en sus planes gratuitos.
- **Alternativas:** AWS con ECS Express Mode, RDS y S3 + CloudFront: demasiada red e IAM para 3 horas, y riesgo de cobros. Un servidor virtual propio: habría que instalarlo y mantenerlo.
- **Consecuencias:** en línea en minutos, sin costo y sin servidores. A cambio: arranque en frío, base de datos con dirección pública, límites de los planes y tres proveedores que vigilar.

#### ADR-002 · Solo la API habla con la base de datos

- **Estado:** aceptada.
- **Contexto:** Supabase permite que el navegador consulte la base de datos directamente con su llave pública, protegido por políticas RLS.
- **Decisión:** el navegador llama a la API en Render y solo la API usa `DATABASE_URL`. RLS sin políticas cierra el acceso público.
- **Alternativas:** navegador directo a Supabase con políticas RLS: una pieza menos y más rápido, pero las reglas del negocio quedan en SQL y son más difíciles de probar.
- **Consecuencias:** validación y reglas en un solo lugar, cubiertas por pruebas automáticas. A cambio: una pieza más que desplegar y un salto de red adicional.

#### ADR-003 · Toda la configuración en variables de entorno

- **Estado:** aceptada.
- **Contexto:** el mismo código corre en el portátil, en las pruebas y en producción, y maneja secretos.
- **Decisión:** `VARIANTE`, `DATABASE_URL`, `CORS_ORIGIN` y `API_URL` viven fuera del código.
- **Alternativas:** escribir las direcciones en el código: más simple al principio, pero cada cambio exige editar y desplegar, y los secretos terminan en el repositorio.
- **Consecuencias:** se puede cambiar de proveedor sin tocar el código y los secretos no están en GitHub. A cambio: `API_URL` se lee al construir el sitio en Vercel, así que cambiarla exige volver a desplegar.

#### ADR-004 · La API se despliega solo si pasan las pruebas

- **Estado:** aceptada.
- **Contexto:** Render desplegaba cualquier push a `main`, aunque tuviera errores.
- **Decisión:** Auto-Deploy apagado en Render; GitHub Actions corre las pruebas y, si pasan, llama el deploy hook.
- **Alternativas:** la opción **After CI Checks Pass** de Render: sin YAML, pero con menos control sobre qué se revisa. Sin pipeline: más rápido, pero un error llega a producción.
- **Consecuencias:** nada que rompa las pruebas llega a producción. A cambio: un secreto más que cuidar, y el frontend en Vercel sigue desplegando sin pruebas.

### Ejercicio para el cierre: el ADR de tu equipo (5 min)

En la cartulina, respondan con este formato: *si tu app la empezara a usar un banco con 100.000 clientes, ¿se quedan en estas plataformas o migran a AWS?*

```markdown
# ADR-005 · [Título de la decisión]

Estado: propuesta

Contexto: [qué cambió en el negocio y qué fuerzas pesan: usuarios, regulación, costos, equipo]

Decisión: [qué van a hacer, en una frase que empiece por "Vamos a…"]

Alternativas: [qué otra opción consideraron y por qué no la eligieron]

Consecuencias: [qué se vuelve más fácil y qué se vuelve más difícil]
```

### Para pensar

Supabase corre sobre AWS. Si un banco exige que la base de datos esté en su propia red privada, ¿qué opciones tiene sin abandonar por completo lo administrado?

## Misión 0 · Tu idea y tu repositorio (25 min)

Al terminar esta misión el equipo tiene una idea con nombre, una variante elegida y un repositorio propio en GitHub con todo el código.

### Paso 1 · Lluvia de ideas con 3 preguntas (10 min)

Cada persona escribe en post-its, uno por idea, sin discutir. Después pegan todo en la cartulina y agrupan.

1. **¿Qué problema resuelves y para quién?** Ejemplo: "La peluquería de mi tía agenda por WhatsApp y se le cruzan las citas".
2. **¿Cuál es la única acción que esa persona debe poder hacer?** Solo una. Ejemplo: "reservar una cita".
3. **¿Qué datos hay que guardar para esa acción?** Ejemplo: nombre, servicio, fecha y hora.

Voten con un punto por persona y elijan una idea.

### Paso 2 · Elige la variante más parecida a tu idea (3 min)

La plantilla trae cuatro ideas listas. Elige la que más se parezca a la tuya; en el paso 5 le cambias el nombre y los colores.

| Variante | Idea | Qué guarda | Regla del negocio |
| --- | --- | --- | --- |
| `agendaya` | Reservas para un negocio local | Cliente, servicio, fecha, hora, nota | No puede haber dos reservas el mismo día a la misma hora |
| `antojo` | Pedidos de un emprendimiento de comida | Cliente, producto, cantidad, celular, fecha de entrega | Entre 1 y 20 unidades por pedido |
| `parcero` | Tutorías entre estudiantes | Estudiante, materia, tema, detalle, contacto | Siempre hay forma de contactar a quien pide |
| `huellitas` | Mascotas en adopción | Nombre, especie, edad, descripción, contacto | Edad entre 0 y 25 años |

Anota la variante en la hoja de datos, en minúsculas y sin tildes: es el valor de `VARIANTE`.

### Paso 3 · Dibuja tu arquitectura en la cartulina (5 min)

Dibujen cuatro cajas: **GitHub**, **Vercel**, **Render** y **Supabase**. Con flechas, respondan:

- ¿Por dónde viaja la petición cuando alguien guarda un registro? (Navegador → Vercel → Render → Supabase)
- ¿Dónde vive cada secreto? (`DATABASE_URL` solo en Render; el deploy hook solo en GitHub)
- ¿Qué pieza le avisa a cuál cuando cambias el código?

Peguen la cartulina en la pared: la van a usar en el demo day.

### Paso 4 · Crea tu repositorio desde la plantilla (5 min)

Lo hace **el dueño del repositorio**, con su cuenta.

1. Abre la plantilla del taller: `github.com/dlemusg/startup-3h-plantilla`.
2. Arriba a la derecha haz clic en el botón verde **Use this template** → **Create a new repository**.
3. En **Owner** deja tu usuario. En **Repository name** escribe `startup-` y el nombre de tu idea, por ejemplo `startup-agenda-tia-marta`.
4. Marca **Public**.
5. Clic en **Create repository**. En unos segundos ves tu repositorio con las carpetas `api`, `web`, `db` y `mision-4`.
6. Copia la URL del navegador en la hoja de datos.

Qué hay en el repositorio:

| Carpeta | Qué contiene | Dónde corre |
| --- | --- | --- |
| `db/` | Un archivo SQL por variante: crea la tabla y carga datos de ejemplo | Supabase |
| `api/` | API en Node.js con Express, pruebas automáticas y las 4 variantes | Render |
| `web/` | Página en HTML, CSS y JavaScript sin frameworks | Vercel |
| `mision-4/` | El workflow de GitHub Actions incompleto, para la Misión 4 | GitHub |

### Paso 5 · Ponle tu marca (opcional, 2 min)

Puedes editar desde el navegador, sin instalar nada.

1. En tu repositorio abre `api/src/variantes/` y el archivo de tu variante, por ejemplo `agendaya.js`.
2. Haz clic en el lápiz ✏️ (Edit this file).
3. Cambia solo estas líneas: `nombre`, `eslogan`, `icono` (un emoji), `color` (un color como `#7c3aed`) y, si quieres, las `opciones` de las listas.
4. Clic en **Commit changes…** → **Commit changes**.

No cambies `tabla` ni el `nombre` de los campos: deben coincidir con la tabla que creas en la Misión 1.

### Cómo sabes que terminaste

- [ ] La cartulina tiene la idea, las 3 respuestas y el dibujo de la arquitectura.
- [ ] El repositorio existe en la cuenta del dueño y se ven las carpetas `api`, `web`, `db` y `mision-4`.
- [ ] La variante y la URL del repositorio están en la hoja de datos.

### Si algo falla

| Síntoma | Causa probable | Qué hacer |
| --- | --- | --- |
| No aparece el botón **Use this template** | No iniciaste sesión en GitHub | Inicia sesión y recarga la página |
| El repositorio salió vacío | Usaste **Fork** o **New repository** | Bórralo y repite el paso 4 con **Use this template** |
| No encuentro el lápiz para editar | Estás viendo una carpeta, no un archivo | Haz clic sobre el nombre del archivo `.js` |

## Misión 1 · Base de datos en Supabase (20 min)

Al terminar esta misión tienes una base de datos PostgreSQL en la nube con la tabla de tu idea, tres registros de ejemplo y la cadena de conexión copiada en la hoja de datos.

### Paso 1 · Crea el proyecto (5 min)

1. Entra a `supabase.com/dashboard` con **Continue with GitHub**.
2. Si te pide crear una organización: **Name** = tu nombre, **Type** = Personal, **Plan** = Free → **Create organization**.
3. Clic en **New project**.
4. **Project name**: el mismo nombre de tu repositorio, por ejemplo `startup-agenda-tia-marta`.
5. **Database Password**: escribe una contraseña de **solo letras y números**, de 12 caracteres o más, por ejemplo `Taller2026Nube3h`. Sin símbolos como `@`, `#`, `/` o `?`: rompen la cadena de conexión. Anótala en la hoja de datos.
6. **Region**: elige **East US (North Virginia)**. En la Misión 2 pondrás la API en la misma región para que estén cerca.
7. Clic en **Create new project** y espera 1 o 2 minutos hasta que el proyecto termine de crearse.

### Paso 2 · Crea la tabla con SQL (5 min)

1. En otra pestaña abre tu repositorio en GitHub → carpeta `db/` → el archivo de tu variante, por ejemplo `agendaya.sql`.
2. Arriba a la derecha del archivo haz clic en el ícono **Copy raw file** (dos cuadritos).
3. Vuelve a Supabase. En el menú de la izquierda abre **SQL Editor**.
4. Crea una consulta nueva (**New query** o el botón **+**), pega el contenido y haz clic en **Run** (o `Ctrl + Enter`).
5. Si aparece una advertencia de *destructive operation*, es por la línea `drop table if exists`: confirma con **Run this query**.
6. Abajo debe aparecer **Success. No rows returned**.

### Paso 3 · Comprueba los datos (2 min)

1. En el menú de la izquierda abre **Table Editor**.
2. Haz clic en tu tabla (`reservas`, `pedidos`, `tutorias` o `mascotas`). Debes ver 3 filas de ejemplo.
3. Observa la columna `id`: la base de datos la numera sola. `creado_en` también se llena sola.

### Paso 4 · Copia la cadena de conexión (5 min)

Este es el paso donde más equipos se equivocan. Ve despacio.

1. Arriba, en la barra del proyecto, haz clic en el botón **Connect**.
2. En la pestaña de cadena de conexión (**Connection String**), deja el tipo **URI**.
3. En **Method** elige **Session pooler**. No uses **Direct connection**: Render no puede llegar a esa dirección.
4. Copia la cadena. Se ve así:

```
postgresql://postgres.abcdefghij:[YOUR-PASSWORD]@aws-0-us-east-1.pooler.supabase.com:5432/postgres
```

5. Pégala en tu bloc de notas y reemplaza `[YOUR-PASSWORD]` por tu contraseña. **Borra también los corchetes** `[` y `]`.
6. Revisa que tenga estas tres cosas: el usuario empieza por `postgres.`, el servidor termina en `pooler.supabase.com` y el puerto es `5432`.
7. Guárdala en la hoja de datos como `DATABASE_URL`.

### Cómo sabes que terminaste

- [ ] En **Table Editor** ves tu tabla con 3 filas.
- [ ] Tienes la `DATABASE_URL` del Session pooler, con tu contraseña y sin corchetes.

### Si algo falla

| Síntoma | Causa probable | Qué hacer |
| --- | --- | --- |
| `relation "..." already exists` | Corriste otro SQL antes | Vuelve a correr tu archivo completo: empieza borrando la tabla |
| `syntax error at or near` | Copiaste solo una parte del archivo | Usa **Copy raw file** y pega todo |
| No ves la tabla en **Table Editor** | El esquema seleccionado no es `public` | Arriba a la izquierda del Table Editor elige el esquema `public` |
| No aparece **Session pooler** | Estás en otra pestaña del panel Connect | Busca la opción **Method** dentro de la cadena de conexión |
| No guardaste la contraseña | Se muestra solo al crear el proyecto | **Project Settings** → **Database** → **Reset database password** y escribe una nueva |

### Para pensar

El SQL activa RLS (*Row Level Security*) sin ninguna política. Eso bloquea el acceso a la tabla con las llaves públicas de Supabase. ¿Por qué tu API sí podrá leerla? Pista: mira qué usuario aparece al inicio de la `DATABASE_URL`. Y una más: ¿quién hace las copias de seguridad y actualiza PostgreSQL en este modelo?

## Misión 2 · API en Render (25 min)

Al terminar esta misión tu API está en internet, en una dirección `https://….onrender.com`, conectada a tu base de datos de Supabase.

### Paso 1 · Crea el servicio web (5 min)

1. Entra a `dashboard.render.com` con **GitHub**.
2. Clic en **+ New** → **Web Service**.
3. En **Git Provider** elige **GitHub**. Si tu repositorio no aparece, haz clic en **Configure GitHub** (o **Configure account**), elige **Only select repositories**, marca tu repositorio y guarda.
4. Selecciona tu repositorio y haz clic en **Connect**.

### Paso 2 · Llena el formulario exactamente así (5 min)

| Campo | Valor | Por qué |
| --- | --- | --- |
| **Name** | `startup-tu-idea-api` | Forma la dirección de tu API |
| **Language** | `Node` | La API está escrita en JavaScript con Node.js |
| **Branch** | `main` | La rama que se despliega |
| **Region** | `Virginia (US East)` | La misma zona que tu base de datos en Supabase |
| **Root Directory** | `api` | El código de la API está en esa carpeta, no en la raíz |
| **Build Command** | `npm ci` | Instala las librerías exactas de `package-lock.json` |
| **Start Command** | `npm start` | Enciende la API (`node src/server.js`) |
| **Instance Type** | `Free` | Plan gratuito |

### Paso 3 · Variables de entorno (5 min)

Más abajo, en **Environment Variables**, agrega dos variables con **+ Add Environment Variable**:

| NAME | VALUE |
| --- | --- |
| `VARIANTE` | Tu variante en minúsculas: `agendaya`, `antojo`, `parcero` o `huellitas` |
| `DATABASE_URL` | La cadena del Session pooler que guardaste en la Misión 1 |

Abre **Advanced** y en **Health Check Path** escribe `/salud`. Render llamará esa ruta para saber si tu API está viva antes de mandarle tráfico.

Clic en **Deploy Web Service**.

### Paso 4 · Lee los logs mientras despliega (5 min)

Render te muestra los **Logs** en vivo. Lean juntos lo que pasa; el despliegue toma de 2 a 5 minutos.

1. `Cloning from https://github.com/…`: Render descarga tu código.
2. `Running build command 'npm ci'` y luego `Build successful`: instaló las librerías.
3. `Running 'npm start'` y `… escuchando en el puerto 10000 (versión abc1234)`: la API encendió. La versión es el commit desplegado.
4. `Your service is live`: ya está en internet.

### Paso 5 · Prueba tu API (5 min)

1. Arriba, debajo del nombre del servicio, copia la dirección `https://startup-tu-idea-api.onrender.com` y anótala en la hoja de datos como URL de la API.
2. Ábrela en el navegador agregando `/salud` al final. Debes ver algo así:

```json
{"estado":"ok","variante":"agendaya","version":"abc1234","baseDeDatos":"conectada","cors":"abierto a cualquier origen"}
```

3. Ahora abre `/api/registros`. Deben salir los 3 registros de ejemplo que creaste en Supabase.

Todas las rutas de la API, con un ejemplo de registro para tu variante, están en el anexo [Las rutas de tu API y ejemplos por variante](#anexo--las-rutas-de-tu-api-y-ejemplos-por-variante), al final de esta guía.

### Cómo sabes que terminaste

- [ ] En `/salud` dice `"baseDeDatos":"conectada"`.
- [ ] En `/api/registros` ves los 3 registros de ejemplo.
- [ ] La URL de la API está en la hoja de datos.

### Si algo falla

Para corregir una variable: pestaña **Environment** → **Edit** → cambia el valor → **Save, rebuild, and deploy**.

| Síntoma | Causa probable | Qué hacer |
| --- | --- | --- |
| `Build failed` y `Could not read package.json` | Falta **Root Directory** | **Settings** → **Root Directory** = `api` |
| `/salud` dice `sin configurar (falta DATABASE_URL)` | No agregaste la variable o tiene otro nombre | Revisa que se llame exactamente `DATABASE_URL` |
| `sin conexión: … ENETUNREACH` o `timeout` | Usaste la *Direct connection* | Copia la cadena del **Session pooler** en Supabase |
| `password authentication failed` | Contraseña equivocada o quedaron los corchetes | Revisa la contraseña dentro de la cadena, sin `[` ni `]` |
| `Tenant or user not found` | El usuario no tiene el sufijo del proyecto | El usuario debe ser `postgres.tuproyecto`, tal como lo da Supabase |
| `/api/registros` dice que la tabla no existe | `VARIANTE` no coincide con el SQL que corriste | Corrige `VARIANTE` o corre el SQL correcto en Supabase |
| `VARIANTE="..." no existe` en los logs | Escribiste la variante con mayúscula, tilde o espacio | Usa exactamente uno de los 4 valores en minúsculas |
| La página tarda casi un minuto en responder | El plan gratuito duerme la API tras 15 minutos sin uso | Es normal: espera, la segunda vez responde rápido |
| Render pide una tarjeta | Cambió la política del plan gratuito | Avísale al profesor |

### Para pensar

En ningún momento elegiste sistema operativo, versión de Linux ni servidor web: eso es *Platform as a Service* (PaaS). ¿Qué pierdes a cambio? Y sobre el plan gratuito: si tu API se duerme a los 15 minutos, ¿la usarías para un negocio real? ¿Qué harías?

## Misión 3 · Frontend en Vercel (25 min)

Al terminar esta misión tu app completa está en una dirección `https://….vercel.app` que puedes abrir desde el celular, y la API solo acepta llamadas desde ese sitio.

### Paso 1 · Importa el proyecto (5 min)

1. Entra a `vercel.com` con **Continue with GitHub**. Si es tu primera vez, elige el plan **Hobby** y escribe tu nombre.
2. Clic en **Add New…** → **Project**.
3. En **Import Git Repository** busca tu repositorio y haz clic en **Import**. Si no aparece, usa el enlace para ajustar los permisos de la app de GitHub (**Adjust GitHub App Permissions**), agrega tu repositorio y vuelve.

### Paso 2 · Configura antes de desplegar (5 min)

| Campo | Valor | Por qué |
| --- | --- | --- |
| **Project Name** | `startup-tu-idea` | Forma la dirección `startup-tu-idea.vercel.app` |
| **Framework Preset** | `Other` | El sitio no usa frameworks |
| **Root Directory** | `web` (clic en **Edit**, elige la carpeta, **Continue**) | El frontend vive en esa carpeta |
| **Build and Output Settings** | No toques nada | El archivo `web/vercel.json` ya dice `npm run build` y la carpeta `dist` |

Abre **Environment Variables** y agrega una:

| Key | Value |
| --- | --- |
| `API_URL` | La URL de tu API en Render, por ejemplo `https://startup-tu-idea-api.onrender.com`. Sin `/salud` al final |

Clic en **Deploy**. Tarda unos 30 segundos.

### Paso 3 · Abre tu app (5 min)

1. Cuando aparezca la pantalla de felicitaciones, haz clic en **Continue to Dashboard**.
2. En **Domains** copia la dirección `https://startup-tu-idea.vercel.app` y anótala en la hoja de datos como URL del frontend.
3. Ábrela. Arriba ves el tablero de la arquitectura con tres luces: **Frontend**, **API** y **Base de datos**. Las tres deben estar en verde.
4. Llena el formulario y guarda un registro. Debe aparecer en la lista de la derecha.
5. Vuelve a Supabase → **Table Editor** → tu tabla y recarga: el registro nuevo está ahí. Acabas de recorrer las tres capas.

Si la primera carga tarda, es la API despertando en Render (plan gratuito). La página te lo avisa.

### Paso 4 · Cierra la puerta con CORS (10 min)

Hoy tu API acepta llamadas de cualquier sitio web. Vas a decirle que solo acepte las de tu frontend.

1. En Render abre tu servicio → **Environment** → **Edit** → **+ Add**.
2. **Key** = `CORS_ORIGIN` y **Value** = la URL de tu frontend, por ejemplo `https://startup-tu-idea.vercel.app`. Sin barra `/` al final y con `https://`.
3. **Save, rebuild, and deploy** y espera a que diga **Live**.
4. Abre `/salud` en tu API: el campo `cors` ahora muestra tu dirección en lugar de `abierto a cualquier origen`.
5. Recarga tu app en Vercel: las tres luces siguen en verde.

**Reto:** en Vercel, pestaña **Deployments**, abre tu despliegue y usa su dirección larga (la que tiene letras y números al azar). La luz de la API se pone roja: ese sitio no está en `CORS_ORIGIN`, así que el navegador bloquea la respuesta.

### Cómo sabes que terminaste

- [ ] Las tres luces están en verde en tu dirección `.vercel.app`.
- [ ] Guardaste un registro desde la página y lo viste en Supabase.
- [ ] `/salud` muestra tu dirección de Vercel en el campo `cors`.
- [ ] Abriste tu app desde el celular.

### Si algo falla

| Síntoma | Causa probable | Qué hacer |
| --- | --- | --- |
| La página dice **Falta API\_URL** | Agregaste la variable después de desplegar | **Deployments** → **⋯** del último despliegue → **Redeploy**. Vercel lee `API_URL` solo al construir |
| `404: NOT_FOUND` | Falta **Root Directory** | **Settings** → **Build and Deployment** → **Root Directory** = `web` → **Redeploy** |
| Luz de API en rojo con mensaje de CORS | `CORS_ORIGIN` no coincide letra por letra con tu dirección | Copia la dirección desde la barra del navegador, sin `/` al final |
| Luz de API en rojo y `API_URL` mal escrita | Falta `https://` o hay un error de tipeo | Corrige la variable en Vercel y haz **Redeploy** |
| Luz de base de datos en rojo | Problema de la Misión 2 | Abre `/salud` de tu API y mira el mensaje |
| Al guardar sale *Ese día y esa hora ya están reservados* | La regla del negocio de AgendaYa funcionó | Elige otro horario: es el comportamiento esperado |

### Para pensar

En Render, las variables se leen cada vez que la API arranca. En Vercel, `API_URL` se lee solo al construir el sitio. ¿Por qué hay esa diferencia? Pista: ¿hay un servidor corriendo tu página en Vercel? Y sobre CORS: si alguien llama tu API con `curl` desde una terminal, ¿CORS lo detiene? ¿A quién protege realmente?

## Misión 4 · Pruebas y despliegue con GitHub Actions (30 min)

Al terminar esta misión, cada push corre las pruebas de la API y solo despliega en Render si todas pasan. Lo vas a comprobar rompiendo tu app a propósito.

Hoy Render despliega cualquier cambio que llegue a `main`, aunque tenga errores. Lo vas a cambiar por este flujo: **push → pruebas → si pasan, GitHub avisa a Render → Render despliega**.

### Paso 1 · Copia el deploy hook de Render (3 min)

1. En Render abre tu servicio → **Settings**.
2. Busca la sección **Deploy** → **Deploy Hook** y copia la URL. Empieza por `https://api.render.com/deploy/…`.
3. Es un secreto: quien tenga esa URL puede desplegar tu API. Guárdala solo en la hoja de datos.

### Paso 2 · Guárdalo como secreto en GitHub (3 min)

1. En tu repositorio de GitHub abre **Settings** (la pestaña del repositorio, no la de tu perfil).
2. Menú de la izquierda: **Secrets and variables** → **Actions**.
3. Clic en **New repository secret**.
4. **Name**: `RENDER_DEPLOY_HOOK`. **Secret**: pega la URL del deploy hook.
5. Clic en **Add secret**. GitHub ya no te deja ver el valor: así se protege.

### Paso 3 · Apaga el despliegue automático de Render (2 min)

1. En Render, **Settings** → **Auto-Deploy** → **Edit**.
2. Elige **Off** y guarda.

Desde ahora Render no despliega solo: espera la orden de GitHub Actions.

### Paso 4 · Completa el workflow (10 min)

1. En tu repositorio abre `mision-4/ci.yml` y copia todo con **Copy raw file**.
2. Vuelve a la página principal del repositorio → **Add file** → **Create new file**.
3. En el nombre escribe exactamente `.github/workflows/ci.yml`. Cada `/` crea una carpeta: verás aparecer `.github` y `workflows`.
4. Pega el contenido y reemplaza cada `____` por la respuesta correcta.

| Espacio | Pregunta | Pista |
| --- | --- | --- |
| 1 | ¿Qué rama dispara el workflow? | Arriba a la izquierda en tu repositorio, en el selector de ramas |
| 2 | ¿Qué versión de Node.js? | La 22, entre las comillas |
| 3 | ¿Qué comando corre las pruebas? | En `api/package.json`, sección `scripts` |
| 4 | ¿Qué job debe pasar antes de desplegar? | El nombre interno del primer job, sin espacios |
| 5 | ¿Cómo se llama el secreto? | Lo creaste en el paso 2 |

<details>
<summary>Respuestas (ábrelas solo si te atascas más de 5 minutos)</summary>

1 = `main` · 2 = `22` · 3 = `npm test` · 4 = `pruebas` · 5 = `RENDER_DEPLOY_HOOK`

</details>

5. Cuida la sangría: YAML usa espacios, nunca tabulaciones, y no muevas ninguna línea.
6. Clic en **Commit changes…** → **Commit changes**.

### Paso 5 · Mira el pipeline correr (4 min)

1. Abre la pestaña **Actions** de tu repositorio. Aparece la ejecución **Pruebas y despliegue**.
2. Haz clic sobre ella. Verás dos cajas unidas por una línea: **Pruebas de la API** → **Desplegar en Render**.
3. Entra a **Pruebas de la API** → paso **Correr las pruebas**. Al final debe decir `# pass 20` y `# fail 0`.
4. Cuando **Desplegar en Render** quede en verde, ve a Render → **Events**: aparece un despliegue nuevo.
5. Cuando termine, abre `/salud` de tu API. El campo `version` coincide con los primeros 7 caracteres del commit que ves en GitHub.

### Paso 6 · Rompe tu app a propósito (5 min)

1. Abre `api/src/validar.js` y haz clic en el lápiz ✏️.
2. Busca la línea `return errores;` (cerca de la línea 41) y cámbiala por `return [];`. Con eso la API dejaría pasar registros vacíos.
3. **Commit changes** con el mensaje `Rompo la validación a propósito`.
4. En **Actions**: **Pruebas de la API** queda en rojo y **Desplegar en Render** aparece en gris (*skipped*). Entra al log y lee qué prueba falló y por qué.
5. En Render **no** hay despliegue nuevo. Prueba tu app: si envías el formulario vacío, todavía te rechaza. La versión buena sigue en línea.

### Paso 7 · Arréglalo (3 min)

1. Vuelve a `api/src/validar.js` y deja la línea otra vez como `return errores;`.
2. **Commit changes**.
3. Comprueba que el pipeline vuelve a verde y que Render despliega.

### Cómo sabes que terminaste

- [ ] Viste una ejecución en verde que desplegó en Render.
- [ ] Viste una ejecución en rojo que **no** desplegó.
- [ ] La última ejecución está en verde y tu app sigue funcionando.

### Si algo falla

| Síntoma | Causa probable | Qué hacer |
| --- | --- | --- |
| No aparece nada en **Actions** | El archivo no está en `.github/workflows/` | Revisa el nombre completo del archivo y su carpeta |
| `Invalid workflow file` | Sangría mal hecha o quedó un `____` | Compara línea por línea con `mision-4/ci.yml` |
| `npm ci` falla con un error de `package-lock.json` | Se borró la línea `working-directory: api` | Restáurala tal como estaba |
| **Desplegar en Render** falla con `curl: (3)` o `No host part` | El secreto tiene otro nombre o está vacío | El nombre en el YAML y en GitHub debe ser idéntico: `RENDER_DEPLOY_HOOK` |
| `curl: (22) … 404` | Copiaste mal el deploy hook o lo regeneraste | Copia el hook otra vez y actualiza el secreto (**Update**) |
| Render despliega aunque las pruebas fallen | Auto-Deploy sigue en **On Commit** | Repite el paso 3 |

### Para pensar

Render tiene una opción, **After CI Checks Pass**, que espera a que pasen los checks de GitHub sin deploy hook. ¿Cuándo preferirías esa opción y cuándo tu propio YAML? Y si este fuera el pipeline de un banco, ¿qué otra revisión le agregarías antes de desplegar?

## Demo day y cierre (20 min)

Cada equipo tiene 90 segundos para mostrar su app en vivo; después todo el grupo discute qué se gana y qué se pierde con este tipo de arquitectura.

### Tu pitch de 90 segundos

1. **El problema y para quién** (15 s): la respuesta a la primera pregunta de la cartulina.
2. **La app en vivo** (30 s): muestra el código QR de tu dirección `.vercel.app` para que el público la abra en el celular y cree un registro. En Chrome: menú **⋮** → **Compartir** → **Crear código QR**.
3. **La arquitectura** (25 s): señala la cartulina y explica por dónde viaja un registro.
4. **Lo que se rompió** (20 s): un error real que tuvieron y cómo lo resolvieron.

El público vota con post-its en tres categorías: **mejor idea**, **arquitectura mejor explicada** y **equipo que más aprendió de un error**.

### Preguntas para el cierre

| Tema | Pregunta para discutir |
| --- | --- |
| Dependencia del proveedor | Si mañana Render sube sus precios, ¿qué tendrías que cambiar para mover tu API? ¿Y la base de datos? |
| Costos a escala | Hoy todo es gratis. ¿Qué crece primero si tu app llega a 10.000 usuarios? |
| Dónde viven los datos | Tus datos están en Virginia, Estados Unidos. Si guardas datos personales de clientes colombianos, ¿qué te exige la ley de protección de datos (habeas data)? |
| Arranque en frío | ¿Qué negocio aguanta que la primera visita tarde un minuto? ¿Cuál no? |
| Administrado o propio | ¿En qué caso preferirías montar tus propios servidores en vez de usar estas plataformas? |

### Lo mismo en una nube grande

Esta arquitectura tiene equivalentes en los proveedores que viste en el curso. Lo que cambia es cuánto configuras tú.

| En el taller | Qué es | En AWS | En Azure | En Google Cloud |
| --- | --- | --- | --- | --- |
| Vercel | Hosting de sitios con CDN | Amplify Hosting o S3 + CloudFront | Static Web Apps | Firebase Hosting |
| Render | Plataforma para correr la API (PaaS) | ECS Express Mode (App Runner ya no acepta clientes nuevos) | App Service | Cloud Run |
| Supabase | PostgreSQL administrado | RDS for PostgreSQL | Azure Database for PostgreSQL | Cloud SQL |
| GitHub Actions | Integración y despliegue continuos | CodePipeline | Azure Pipelines | Cloud Build |

### Resumen de la configuración

| Plataforma | Configuración | Valor |
| --- | --- | --- |
| Supabase | Región | East US (North Virginia) |
| Supabase | Conexión | Session pooler, puerto 5432 |
| Render | Root Directory · Build · Start | `api` · `npm ci` · `npm start` |
| Render | Variables | `VARIANTE`, `DATABASE_URL`, `CORS_ORIGIN` |
| Render | Health Check Path · Auto-Deploy | `/salud` · Off (después de la Misión 4) |
| Vercel | Root Directory · Preset | `web` · Other |
| Vercel | Variables | `API_URL` |
| GitHub | Secreto · Workflow | `RENDER_DEPLOY_HOOK` · `.github/workflows/ci.yml` |

### Después del taller

- Tu app queda en línea en los planes gratuitos. Supabase pausa los proyectos gratuitos que pasan días sin uso; desde su panel los reactivas.
- Si no vas a seguir con el proyecto, borra el servicio en Render, el proyecto en Vercel y el proyecto en Supabase.
- ¿Quieres seguir? Agrega un campo nuevo: cámbialo en `api/src/variantes/`, agrégalo a la tabla con `alter table … add column` en Supabase y haz push. El pipeline hace el resto.

## Anexo · Las rutas de tu API y ejemplos por variante

Las cuatro variantes usan la misma API: lo único que cambia es la variable `VARIANTE` en Render. Cambia `https://tu-api.onrender.com` por la URL de tu API (está en la hoja de datos).

### Dónde está cada cosa en tu repositorio

| Qué buscas | Archivo |
| --- | --- |
| Las rutas de la API, con un comentario que explica cada una | `api/src/app.js` |
| Los campos, opciones y textos de tu variante | `api/src/variantes/agendaya.js`, `antojo.js`, `parcero.js` o `huellitas.js` |
| Las reglas que revisan cada registro antes de guardarlo | `api/src/validar.js` |
| La tabla y los 3 registros de ejemplo | `db/agendaya.sql`, `antojo.sql`, `parcero.sql` o `huellitas.sql` |
| Las pruebas que corre GitHub Actions | `api/test/app.test.js` y `api/test/validar.test.js` |
| La página que llama a la API | `web/sitio/app.js` |

### Las cuatro rutas

| Método y ruta | Qué hace | Cómo probarla |
| --- | --- | --- |
| `GET /salud` | Dice si la API está viva y si llega a la base de datos. Render la usa como health check | Ábrela en el navegador |
| `GET /api/meta` | Devuelve el nombre, los colores y los campos de tu variante. Con esto la página arma el formulario | Ábrela en el navegador |
| `GET /api/registros` | Devuelve los últimos 50 registros guardados, del más reciente al más antiguo | Ábrela en el navegador |
| `POST /api/registros` | Valida y guarda un registro nuevo | Con el formulario de tu app o con `curl` (ver abajo) |

Respuestas del `POST`:

| Código | Cuándo |
| --- | --- |
| `201` | Se guardó. Devuelve `{"registro": {…}}` con el `id` y la fecha `creado_en` |
| `400` | Falta un campo obligatorio o un valor no cumple las reglas. Devuelve `{"error": "…", "errores": […]}` |
| `409` | Solo en AgendaYa: ese día y esa hora ya están reservados |
| `500` o `503` | Problema con la base de datos o falta `DATABASE_URL` en Render. El mensaje dice qué revisar |

### Ejemplos por variante

Las fechas van en formato `AAAA-MM-DD`. Los campos de tipo opción solo aceptan los valores de la lista, escritos igual (con tildes y mayúsculas).

#### AgendaYa · reservas (tabla `reservas`)

| Campo | Obligatorio | Valores |
| --- | --- | --- |
| `cliente` | Sí | Texto, máximo 120 caracteres |
| `servicio` | Sí | `Corte`, `Barba`, `Corte y barba`, `Tinte` |
| `fecha` | Sí | `AAAA-MM-DD` |
| `hora` | Sí | `9:00`, `10:00`, `11:00`, `14:00`, `15:00`, `16:00`, `17:00` |
| `nota` | No | Texto, máximo 1000 caracteres |

```json
{"cliente": "Laura Gómez", "servicio": "Corte y barba", "fecha": "2026-12-15", "hora": "10:00", "nota": "Llego 5 minutos tarde"}
```

Regla del negocio: si mandas dos veces la misma fecha y hora, la segunda responde `409` con el mensaje «Ese día y esa hora ya están reservados. Elige otro horario.».

#### Antojo · pedidos de comida (tabla `pedidos`)

| Campo | Obligatorio | Valores |
| --- | --- | --- |
| `cliente` | Sí | Texto, máximo 120 caracteres |
| `producto` | Sí | `Brownie`, `Torta de zanahoria`, `Galletas de avena`, `Cheesecake` |
| `cantidad` | Sí | Número entero de 1 a 20 |
| `telefono` | Sí | Texto, máximo 120 caracteres |
| `entrega` | No | `AAAA-MM-DD` |

```json
{"cliente": "Andrés Ríos", "producto": "Brownie", "cantidad": 6, "telefono": "300 123 4567", "entrega": "2026-12-12"}
```

#### Parcero · tutorías (tabla `tutorias`)

| Campo | Obligatorio | Valores |
| --- | --- | --- |
| `estudiante` | Sí | Texto, máximo 120 caracteres |
| `materia` | Sí | `Programación`, `Matemáticas`, `Bases de datos`, `Inglés`, `Nube` |
| `tema` | Sí | Texto, máximo 120 caracteres |
| `detalle` | No | Texto, máximo 1000 caracteres |
| `contacto` | Sí | Texto, máximo 120 caracteres |

```json
{"estudiante": "Valentina Ruiz", "materia": "Bases de datos", "tema": "Llaves foráneas", "detalle": "No entiendo cuándo usar on delete cascade", "contacto": "vruiz@correo.com"}
```

#### Huellitas · adopción (tabla `mascotas`)

| Campo | Obligatorio | Valores |
| --- | --- | --- |
| `nombre` | Sí | Texto, máximo 120 caracteres |
| `especie` | Sí | `Perro`, `Gato`, `Otro` |
| `edad` | Sí | Número entero de 0 a 25 |
| `descripcion` | No | Texto, máximo 1000 caracteres |
| `contacto` | Sí | Texto, máximo 120 caracteres |

```json
{"nombre": "Canela", "especie": "Perro", "edad": 3, "descripcion": "Juguetona y vacunada", "contacto": "Fundación Patitas · 310 987 6543"}
```

### Probar el POST con curl (opcional)

Desde una terminal (en tu computador o en un Codespace del repositorio), cambia la URL y pega el JSON de tu variante:

```bash
curl -X POST https://tu-api.onrender.com/api/registros \
  -H "Content-Type: application/json" \
  -d '{"cliente": "Laura Gómez", "servicio": "Corte y barba", "fecha": "2026-12-15", "hora": "10:00"}'
```

Para ver un error de validación, quita un campo obligatorio o escribe una opción que no está en la lista: la API responde `400` y te dice qué corregir. Después abre `/api/registros` en el navegador y busca tu registro.

Si ya configuraste `CORS_ORIGIN` (Misión 3), `curl` sigue funcionando: CORS solo lo aplica el navegador.
