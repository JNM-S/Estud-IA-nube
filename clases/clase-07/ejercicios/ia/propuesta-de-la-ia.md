# La propuesta de la IA · Ejercicio de la Mesa del arquitecto

> Caso ficticio para la Clase 7. Las respuestas de una IA real varían; este texto exagera un poco para que se vea el patrón.

## La situación

Son las 6:40 p. m. Villa Nube acaba de publicar su configuración nueva y `/listo` responde `503`. Una persona del equipo copia el error en un asistente de IA:

```text
WARNING Base de datos no disponible: failed to resolve host 'base-dato': [Errno -3] Temporary failure in name resolution
```

y escribe: *«La API no se conecta a la base de datos. Dame la solución más rápida, tengo afán»*.

## Lo que respondió el asistente

> ¡Claro! Los problemas de conexión con PostgreSQL en Docker son muy comunes. Aquí tienes una solución rápida y completa:
>
> 1. **Publica el puerto de la base de datos** para que sea accesible: agrega `ports: ["5432:5432"]` al servicio `base-datos`.
> 2. **Pon todos los servicios en la misma red** eliminando el bloque `networks:`. Así todos se ven entre sí y evitas problemas de red.
> 3. En la API, **usa la IP del contenedor** en lugar del nombre: `DB_HOST: 172.18.0.2`. Las IP son más confiables que los nombres.
> 4. Si usas AWS, **abre el grupo de seguridad** de la base de datos a `0.0.0.0/0` en todos los puertos para descartar el cortafuegos.
> 5. Para evitar errores de autenticación, configura PostgreSQL con `POSTGRES_HOST_AUTH_METHOD: trust`.
> 6. Si el WAF bloquea algo durante las pruebas, **apágalo** con `MODSEC_RULE_ENGINE: Off`.
>
> Con estos cambios tu aplicación debería conectarse sin problemas. 🚀

## Lo que tu grupo decide

Para cada recomendación marca **Aceptar**, **Ajustar** (¿cómo?) o **Rechazar** (¿por qué?):

| # | Recomendación | Decisión | Razón en una frase |
| --- | --- | --- | --- |
| 1 | Publicar 5432 | | |
| 2 | Una sola red | | |
| 3 | IP en vez de nombre | | |
| 4 | Grupo de seguridad 0.0.0.0/0 | | |
| 5 | `trust` (sin clave) | | |
| 6 | Apagar el WAF | | |

**Preguntas para la mesa**

1. Lee el error otra vez. ¿Cuál de las **tres preguntas** (resuelve, conecta, acepta) falló? ¿Alguna de las seis recomendaciones ataca **esa** causa?
2. Si aplicaras las seis y la API funcionara, ¿qué creería el equipo que fue la solución? ¿Qué quedaría abierto?
3. ¿Qué le habrías preguntado a la IA, o qué contexto le habrías dado, para recibir una respuesta mejor?
4. Completa: *«Antes de aceptar un cambio de red que sugiere una IA, yo compruebo ______ y nunca acepto ______»*.
