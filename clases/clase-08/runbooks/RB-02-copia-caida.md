# RB-02 · Una copia de la API no responde

**Lo activa:** `CopiaDeApiCaida` (severidad **ticket**: se atiende en horario laboral, no despierta a nadie).
**Por qué no es urgente:** el balanceador manda todo a la otra copia y los ciudadanos no lo notan. **Pero ya no hay respaldo**: si la otra copia cae, cae todo.

Desde `clases/clase-08`:

## 1 · Confirma que el ciudadano no lo nota (1 minuto)

```bash
bash scripts/metricas.sh        # la copia caída dice «¿arriba? NO»; el TOTAL debe tener 0 % de errores
URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh
```

Si el TOTAL tiene errores, **no es solo una copia caída**: sigue RB-01.

## 2 · ¿Por qué no responde? (5 minutos)

```bash
docker compose -f laboratorio/compose.yaml ps -a api-1 api-2
docker compose -f laboratorio/compose.yaml logs --tail 20 api-1
```

| Estado | Qué quiere decir |
| --- | --- |
| `Exited` | Se apagó (alguien la paró, o se cayó). Mira las últimas líneas de su registro |
| `Restarting` | Arranca y se cae una y otra vez. El registro dice por qué |
| `Up (unhealthy)` | Está encendida pero no contesta su `/salud` |

## 3 · Recupera (2 minutos)

```bash
docker compose -f laboratorio/compose.yaml up -d
```

## 4 · Verifica y cierra

- [ ] `bash scripts/alertas.sh`: `CopiaDeApiCaida` vuelve a `inactive` en menos de un minuto.
- [ ] Si se cayó sola, anota la causa. Si no la encuentras, anota **qué señal te faltó** para encontrarla.
