# Ejemplo resuelto · Tabla de flujos y riesgos de Patitas

> Así se ve una evidencia de la Clase 7 bien hecha. **Patitas** es un caso inventado: una clínica veterinaria de barrio con una API para agendar citas, un panel para los veterinarios y una base de datos. No es un proyecto de práctica del curso, para que no lo copies: úsalo para comparar el nivel de detalle.

**Proyecto:** Patitas · **Fecha:** 2026-12-09 · **Uso:** caso de ejemplo

## 1. El recorrido de una petición

`dueño de la mascota → borde (WAF) → api-citas → base-datos`
`veterinario (red de la clínica) → panel → api-citas → base-datos`

## 2. Los flujos necesarios

| # | Origen | Destino | Puerto | Por qué lo necesita (en palabras del negocio) | ¿Aplicado o diseño? |
| --- | --- | --- | --- | --- | --- |
| 1 | Internet (dueños) | borde | 8080 | Los dueños agendan citas desde su celular, a cualquier hora | Aplicado (Compose) |
| 2 | borde | api-citas | 8000 | Solo las peticiones que el WAF deja pasar llegan a la API | Aplicado |
| 3 | Red de la clínica | panel | 8081 | Los veterinarios ven la agenda del día desde los computadores de la clínica | Diseño: hoy el panel se publica en `127.0.0.1` |
| 4 | panel | api-citas | 8000 | El panel lee y actualiza las citas a través de la API, nunca directo a la base | Aplicado |
| 5 | api-citas | base-datos | 5432 | Guardar y leer las citas y los datos de las mascotas | Aplicado |

Una flecha que **no** está: panel → base-datos. El panel podría leer la base directo y sería más rápido de programar, pero tendría su propia clave y sus propias reglas. Todo pasa por la API.

## 3. Lo que queda expuesto

| Componente | ¿Público o privado? | ¿Por qué? | Cómo lo compruebo (comando y resultado) |
| --- | --- | --- | --- |
| borde | Público | Los dueños entran desde internet | `docker compose ps` → `0.0.0.0:8080->8080/tcp` |
| panel | Solo la clínica | Lo usan cinco veterinarios en la sede | `docker compose ps` → `127.0.0.1:8081->80/tcp` |
| api-citas | Privado | Solo la llaman el borde y el panel | `docker compose ps` → sin flecha `->` |
| base-datos | Privado | Solo la llama la API | `curl telnet://localhost:5432` → `Failed to connect` |

## 4. Dos riesgos priorizados

| # | Riesgo (qué podría pasar y a quién afecta) | Probabilidad | Impacto | Control | ¿Aplicado o diseño? |
| --- | --- | --- | --- | --- | --- |
| 1 | Alguien envía una inyección SQL en el formulario de citas y lee los teléfonos y direcciones de todos los dueños | Media (el formulario es público) | Alto (datos personales) | WAF con OWASP CRS en el borde, en modo bloqueo | Aplicado |
| 2 | Un veterinario se conecta al panel desde un café y alguien en la misma red wifi lo ve | Baja | Medio (agenda y nombres) | El panel no se publica a internet: solo `127.0.0.1` en el servidor de la clínica; a futuro, VPN | Diseño (la VPN no existe todavía) |

**Lo que estos controles NO resuelven:** el WAF no detiene a alguien que tiene una clave válida robada, ni un error de lógica (por ejemplo, que la API deje ver citas de otro dueño cambiando un número en la URL). Eso se resuelve en la aplicación, con autenticación y validación.

## 5. Las dos comprobaciones

| Tipo | Desde | Hacia | Comando | Resultado esperado | Resultado obtenido |
| --- | --- | --- | --- | --- | --- |
| Permitida | Mi computador | borde | `curl -s -o /dev/null -w '%{http_code}' http://localhost:8080/citas` | `200` | `200` |
| Denegada | Mi computador | borde, con ataque | `curl -s -o /dev/null -w '%{http_code}' -G http://localhost:8080/citas --data-urlencode "dueno=' OR '1'='1"` | `403` | `403` |

## 6. Para la Clase 8

Si `/listo` da 503 y `/salud` 200 justo después de un despliegue, primero miro si cambió la versión (Clase 6). Si no cambió, corro las tres preguntas desde la API: si falla el nombre o la clave, es configuración, no versión. Me gustaría ver esto sin entrar al contenedor: un registro que diga qué pregunta falló.

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
