# RB-01 · Radicar falla o está lenta

**Lo activan:** `RadicarConErrores` y `RadicarLenta` (y `NadieRadica`, si la tienes).
**Lo sigue:** quien esté de turno. No necesitas conocer el código de la API.
**Objetivo:** que los ciudadanos vuelvan a radicar. Entender la causa a fondo viene **después**.

Todos los comandos se escriben desde `clases/clase-08`. Anota la hora de cada paso en el registro del incidente.

## 1 · Confirma lo que siente el ciudadano (2 minutos)

```bash
bash scripts/alertas.sh
URL=http://localhost:8080 bash villa-nube/scripts/verificar.sh
```

- ¿La alerta sigue en `firing`? ¿Las pruebas P1 a P4 pasan?
- **Si todo pasa y la alerta ya está en `inactive`:** fue un pico. Anótalo y ve al paso 6.

## 2 · ¿Es todo o es una parte? (3 minutos)

```bash
bash scripts/metricas.sh
```

| Lo que ves | Qué quiere decir | Ve a |
| --- | --- | --- |
| **Una sola copia** tiene errores o p95 alto; la otra está bien | El problema está en esa copia (su configuración, su disco, su versión) | Paso 3 |
| **Las dos copias** tienen errores | El problema es algo que comparten: la base de datos, la red, la versión | Paso 4 |
| Una copia dice `¿arriba? NO` | Esa copia no responde. Sigue **RB-02** | RB-02 |
| Todo dice `sin datos` | No llegan peticiones. El problema está **antes** de la API: balanceador, DNS o borde | Clase 7: tres preguntas |

## 3 · Una copia mala (5 minutos)

```bash
bash scripts/registros.sh instancia=api-2 "estado>=500"          # si falla
bash scripts/registros.sh instancia=api-2 "duracion_ms>=1000"    # si está lenta
```

1. Busca en el registro **qué** falla: el campo `detalle` o `guardar_ms`.
2. **¿Qué cambió en esa copia?** Revisa el registro de cambios y mira la configuración con la que está corriendo:
   ```bash
   cd laboratorio && docker compose exec api-2 env | grep -E 'DB_|RETRASO|APP_VERSION'; cd ..
   ```
   Compárala con lo que dice `laboratorio/compose.yaml`. Si hay una variable que el archivo no tiene, alguien cambió la copia por fuera del archivo.
3. **Acción segura:** vuelve la copia a lo que dice el archivo.
   ```bash
   bash scripts/provocar-incidente.sh ninguno      # en el laboratorio
   docker compose up -d                            # en general: lo que dice compose.yaml
   ```
   La otra copia aguanta mientras tanto. **No** arregles entrando al contenedor: el arreglo se pierde y el archivo queda mintiendo.

## 4 · Las dos copias fallan (5 minutos)

```bash
bash scripts/registros.sh nivel=ERROR
curl -s http://localhost:8080/listo
```

- Si el `detalle` habla de la base de datos (`failed to resolve`, `connection refused`, `password authentication failed`), sigue las **tres preguntas de la Clase 7** (`clases/clase-07`): nombre, puerta o permiso.
- Si nada cambió en la red ni en la base de datos, ¿hubo un despliegue? Revisa la versión en `/salud` y, si es nueva, sigue la **reversión de la Clase 6**.

## 5 · Verifica que se arregló (3 minutos)

```bash
bash scripts/trafico.sh 60
bash scripts/metricas.sh
bash scripts/alertas.sh
```

- Las dos copias: `% errores` en 0 y p95 por debajo de 1 s.
- La alerta pasa a `inactive` (puede tardar uno o dos minutos: mira el último minuto de datos).

## 6 · Cierra

- [ ] Escribe el registro del incidente (`plantillas/registro-de-incidente.md`): síntoma, evidencia, hipótesis, decisión.
- [ ] Si el arreglo cambió una configuración, **que quede en el archivo** (Compose o Terraform) y en Git.
- [ ] Si este runbook te faltó en algún paso, corrígelo hoy.

## Cuándo escalar

- A los **15 minutos** sin entender qué pasa: llama al responsable de Villa Nube.
- **Nunca** subas el umbral de la alerta para que deje de sonar. **Nunca** abras puertos ni reglas «a ver si es eso».
