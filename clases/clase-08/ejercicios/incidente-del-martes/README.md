# El incidente del martes (registros ficticios)

El martes 1 de diciembre sonó la alerta `RadicarConErrores` en Villa Nube. Aquí está todo lo que quedó: los registros de cada pieza, el ticket de una ciudadana, el chat del equipo, el registro de cambios y el inventario.

| Archivo | Qué es |
| --- | --- |
| `balanceador.log` | Una línea JSON por petición: qué copia atendió (por su dirección IP) y cuánto tardó |
| `api-1.log`, `api-2.log` | Una línea JSON por petición y por evento, en UTC |
| `base-datos-principal.log` | Formato de PostgreSQL, **en hora local** |
| `ticket-de-soporte.txt` | Lo que reportó una ciudadana, con su código de error |
| `chat-del-equipo.txt` | Lo que el equipo dijo mientras pasaba |
| `registro-de-cambios.txt` | Lo que el equipo anotó que cambió |
| `inventario.txt` | Qué dirección tiene cada pieza y en qué hora escribe |

Para buscar, cualquiera de estas sirve (desde `clases/clase-08`):

```bash
grep 7f3a9c2e41d0 ejercicios/incidente-del-martes/*.log
bash scripts/registros.sh --martes "estado>=500"
bash scripts/registros.sh --martes instancia=api-2 nivel=ERROR
```

Las instrucciones están en la guía de la clase, ejercicio 5. Todos los datos son inventados.
