# ADR-003 · Qué se expone de la API de Trámites y cómo se protege la entrada

> Ejemplo del caso Villa Nube. Usa la plantilla de la Clase 5 (`../../clase-05/adr/plantilla-adr.md`) para escribir el tuyo.

**Fecha:** 2026-12-09 · **Estado:** aceptada

## Contexto
La API de Trámites recibe datos personales de los ciudadanos (nombre y documento). Hoy tiene cuatro piezas: un balanceador, dos copias de la API y una base de datos PostgreSQL. En la Clase 7 encontramos que la versión «de afán» publicaba **cuatro puertas** en el computador (balanceador, las dos API y la base de datos con clave `admin`) y que todo funcionaba igual: nadie lo habría notado. El equipo es de tres personas y no tiene a nadie dedicado a seguridad. El presupuesto es de una alcaldía pequeña.

## Opciones que consideramos
| Opción | A favor | En contra |
|---|---|---|
| A · Todo en una red, solo se publica el balanceador | Muy simple; un solo cambio respecto a la versión de afán | Si alguien entra a cualquier contenedor, llega a la base de datos |
| B · Tres zonas (pública, aplicación, datos) y solo el borde publicado | Cada pieza alcanza solo a su vecina; la base de datos no existe para el borde ni para el balanceador | Más redes que explicar y mantener; un error de red se confunde con un error de versión |
| C · B + WAF con reglas administradas en el borde | Detiene ataques conocidos (inyección SQL, scripts) antes de la aplicación; queda registro | Puede bloquear peticiones legítimas (falsas alarmas); cuesta en la nube; no reemplaza validar en la aplicación |
| D · C + acceso privado (sin entrada desde internet, solo VPN de la alcaldía) | La superficie expuesta es casi nula | Los ciudadanos no pueden radicar desde su casa: rompe la necesidad del negocio |

## Decisión
Elegimos **C**: tres zonas, solo el borde publicado, y un WAF con reglas administradas. Lo encendemos primero **solo anotando** (`DetectionOnly`, o `count` en AWS) durante una semana para descubrir falsas alarmas, y después en modo de **bloqueo**. La base de datos nunca se publica y su clave vive fuera del código.

Descartamos D porque el negocio necesita que el ciudadano llegue desde internet. Dejamos D para la consola de administración, cuando exista.

## Consecuencias
- Lo que ganamos: un atacante que llega a la API no ve la base de datos por la red del balanceador; los ataques conocidos se detienen y quedan registrados.
- Lo que aceptamos perder o el riesgo que asumimos: el WAF puede bloquear a un ciudadano legítimo; tenemos que revisar su registro. El WAF **no** protege contra fallas de lógica de la aplicación ni contra credenciales robadas.
- Qué tendría que pasar para revisar esta decisión: más de una falsa alarma por semana en modo bloqueo, o una auditoría que exija acceso privado para todo el sistema.
