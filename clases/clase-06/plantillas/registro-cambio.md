# Registro de una actualización y su reversión

> Copia esta tabla en tu proyecto (por ejemplo, `docs/registro-clase-06.md`). Es la evidencia de la Clase 6.
> Si no pudiste ejecutarlo, escribe «simulado» y explica con qué salidas lo analizaste.

**Proyecto:** ______________________ · **Fecha:** AAAA-MM-DD · **Plataforma:** minikube / Docker / otra: ______
**¿Ejecutado o simulado?** ______________________

## 1. Antes del cambio (la versión estable)

| Pregunta | Respuesta | Cómo lo compruebo (comando y resultado) |
| --- | --- | --- |
| ¿Qué versión está activa? | | `kubectl get deployment NOMBRE -o wide` |
| ¿Cómo sé que funciona para el usuario? | | Operación de usuario: |
| ¿Cuántas réplicas listas hay? | | `kubectl get pods` |

## 2. El cambio

| Pregunta | Respuesta |
| --- | --- |
| Versión nueva y qué cambia | |
| Comando con el que actualicé | |
| ¿Qué esperaba ver si salía bien? | |

## 3. La comprobación

| Señal | Qué observé | ¿Continuar, detener o revertir? |
| --- | --- | --- |
| `kubectl rollout status` | | |
| Pods listos (readiness) | | |
| Operación de usuario (prueba de humo) | | |

**Decisión:** ______________________ **porque** ______________________

## 4. La reversión

| Pregunta | Respuesta |
| --- | --- |
| Comando | `kubectl rollout undo deployment/NOMBRE` |
| ¿Cómo sé que volví? (versión y operación de usuario) | |
| ¿Cuánto tardó? | |

## 5. Lo que la reversión NO devuelve

Marca y explica: ¿mi aplicación tiene algo que **no vuelve atrás** al cambiar la imagen?

- [ ] Datos en una base de datos (tablas, columnas, registros nuevos)
- [ ] Configuración o secretos que cambié aparte
- [ ] Archivos o mensajes enviados a otros sistemas
- [ ] Nada de lo anterior, porque: ______________________

## 6. Una dependencia de red o acceso (para la Clase 7)

¿Qué conexión podría fallar y hacerme creer que la versión está mala? ______________________
