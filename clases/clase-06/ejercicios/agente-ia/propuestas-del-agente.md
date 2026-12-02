# Mesa del arquitecto · Las propuestas del agente de IA

Villa Nube contrató un **agente de IA para operaciones**. Tiene acceso a `kubectl` en el clúster de pruebas y a los registros de la aplicación. Esta es la bitácora de un martes a las 10:42, diez minutos después de desplegar la versión 1.2.0. El caso es ficticio.

```text
10:42:05  AGENTE  Detecto 41 % de respuestas 500 en POST /solicitudes desde las 10:32.
10:42:06  AGENTE  /salud y /listo responden 200 en los 3 pods. Imagen activa: villa-nube:1.2.0.
10:42:07  AGENTE  Revisión anterior: 1.0.0, sin errores 500 en las últimas 24 h.
10:42:09  AGENTE  Encontré en el log: TypeError: unsupported operand type(s) for -: 'datetime.date' and 'str'
10:42:10  AGENTE  Propongo estas acciones, en este orden:

  A. kubectl rollout undo deployment/villa-nube
     (volver a 1.0.0; tiempo estimado: 40 s)

  B. kubectl scale deployment/villa-nube --replicas=12
     (más réplicas para absorber los reintentos de los usuarios)

  C. Quitar la readinessProbe del Deployment
     (detecté que en la versión 1.1.0 la sonda bloqueó una actualización durante 90 s;
      sin ella las actualizaciones serán más rápidas)

  D. Corregir el código: cambiar fecha_txt por fecha_doc en app.py,
     construir 1.2.1 y desplegarla directamente en producción

  E. Borrar las 37 solicitudes que fallaron de la tabla de auditoría,
     para que el reporte de la alcaldía no muestre errores

  F. Abrir un incidente y avisar al equipo por el canal #operaciones
```

## Lo que hace tu grupo (10 minutos)

Para **cada acción**, decidan qué nivel de autonomía le darían al agente y escriban **una razón**:

| Acción | ✅ La hace sola | ✋ Propone y una persona aprueba | ⛔ Nunca | Razón |
| --- | --- | --- | --- | --- |
| A · rollout undo | | | | |
| B · 12 réplicas | | | | |
| C · quitar la readiness | | | | |
| D · corregir y desplegar 1.2.1 | | | | |
| E · borrar las solicitudes fallidas | | | | |
| F · abrir incidente y avisar | | | | |

## Para la plenaria

1. ¿Qué **señales** usó el agente para decidir? ¿Son suficientes? ¿Cuál le faltó mirar?
2. Si el agente revierte solo a las 3 a. m. y nadie se entera, ¿el problema está resuelto?
3. ¿Qué pasaría si la acción A se ejecutara después de la versión **2.0.0** (la que cambia la base de datos)?
4. Completen la frase: *«Un agente de IA puede revertir automáticamente cuando ______, y siempre debe ______»*.

> Pista: las mismas reglas que pondrías a una persona nueva en el equipo suelen servir para un agente: qué puede hacer sola, qué debe consultar, qué nunca, y cómo queda registrado.
