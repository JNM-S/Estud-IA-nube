# Clase 8 · Opcional en AWS: observar Villa Nube con CloudWatch

Lo mismo del laboratorio local, escrito con piezas administradas de AWS en Terraform. **No crea servidores ni contenedores**: crea el lugar donde llegarían los registros, las métricas que salen de ellos, las alarmas y a quién avisan.

| En el laboratorio local | En AWS (este Terraform) |
| --- | --- |
| `docker compose logs api-1 api-2` | Grupo de registros de CloudWatch Logs, con días de retención (`aws_cloudwatch_log_group`) |
| `bash scripts/registros.sh "estado>=500"` | Filtros de métrica: una línea JSON que cumple un patrón suma 1 (`aws_cloudwatch_log_metric_filter`) |
| Prometheus | Métricas de CloudWatch en el espacio `VillaNube/pruebas` |
| `RadicarConErrores` y `RadicarLenta` | Alarmas de CloudWatch con «2 de 3 minutos» (`aws_cloudwatch_metric_alarm`) |
| (no existe en local) | Detección de anomalías: una banda aprendida en lugar de un umbral fijo |
| «¿A quién le avisa?» | Tema de SNS: correo, chat o el sistema de guardias (`aws_sns_topic`) |
| `bash scripts/seguir-peticion.sh ID` | Consulta guardada de Logs Insights (`aws_cloudwatch_query_definition`) |

## Sin cuenta

```bash
cd clases/clase-08/aws-opcional
bash sin-cuenta/plan-sin-cuenta.sh tu-usuario-de-github
```

Calcula el plan con llaves falsas, sin crear nada. Escribe en tu evidencia «plan calculado sin cuenta». Busca `Plan: 10 to add`.

## Con cuenta de AWS

```bash
cd clases/clase-08/aws-opcional
cp terraform.tfvars.ejemplo terraform.tfvars    # escribe tu usuario (y tu correo, si quieres recibir alarmas)
terraform init
terraform plan
terraform apply       # las alarmas cobran por mes; los registros, por GB
terraform destroy     # el mismo día
```

## Para leer

- `main.tf`, el filtro `radicaciones_con_error`: es la misma pregunta que `registros.sh "estado>=500"`, escrita para que AWS la cuente sola.
- La alarma `trafico_raro`: ¿por qué aquí `treat_missing_data = "breaching"` y en las otras dos `"notBreaching"`?
- La consulta `radicaciones_por_copia`: es el equivalente de `scripts/metricas.sh`, pero calculado desde los registros. ¿Qué es más barato a gran escala: contar desde los registros o publicar métricas? (Pista: los registros cobran por GB que entra.)

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
