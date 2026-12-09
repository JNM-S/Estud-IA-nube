# Tabla de flujos y riesgos de red · Evidencia de la Clase 7

> Copia este archivo en tu proyecto (por ejemplo, `docs/red-clase-07.md`) y llénalo.
> Si no pudiste ejecutar algo, escribe «diseño» o «analizado con salidas guardadas»: es válido si lo declaras.

**Proyecto:** ______________________ · **Fecha:** AAAA-MM-DD · **Uso:** proyecto propio / proyecto de práctica: ______

## 1. El recorrido de una petición

Escribe, de izquierda a derecha, por dónde pasa una petición de tu usuario. Ejemplo de Villa Nube:
`ciudadano → borde (WAF) → balanceador → api-1/api-2 → base-datos`

Mi recorrido: ____________________________________________

## 2. Los flujos necesarios

Una fila por cada flecha del recorrido. Si no puedes llenar «por qué lo necesita», esa flecha sobra.

| # | Origen | Destino | Puerto | Por qué lo necesita (en palabras del negocio) | ¿Aplicado o diseño? |
| --- | --- | --- | --- | --- | --- |
| 1 | Internet (usuarios) | | | | |
| 2 | | | | | |
| 3 | | | | | |

## 3. Lo que queda expuesto

| Componente | ¿Público o privado? | ¿Por qué? | Cómo lo compruebo (comando y resultado) |
| --- | --- | --- | --- |
| | | | |
| | | | |

## 4. Dos riesgos priorizados

| # | Riesgo (qué podría pasar y a quién afecta) | Probabilidad (baja/media/alta) | Impacto (bajo/medio/alto) | Control | ¿Aplicado o diseño? |
| --- | --- | --- | --- | --- | --- |
| 1 | | | | | |
| 2 | | | | | |

**Lo que este control NO resuelve:** ______________________

## 5. Las dos comprobaciones

| Tipo | Desde | Hacia | Comando | Resultado esperado | Resultado obtenido |
| --- | --- | --- | --- | --- | --- |
| Permitida | | | | | |
| Denegada | | | | | |

## 6. Para la Clase 8

Si mañana tu servicio falla, ¿qué señal te diría si es un problema de **versión** (Clase 6) o de **conexión** (hoy)?
______________________
