# Clase 8 · Opcional en AWS: observar Villa Nube con CloudWatch
# Es lo mismo que el laboratorio local, ahora con piezas administradas de AWS:
#
#   laboratorio local                         AWS
#   docker compose logs                   →   grupo de registros de CloudWatch Logs
#   scripts/registros.sh estado>=500      →   filtro de métrica: convierte líneas JSON en números
#   Prometheus                            →   métricas de CloudWatch
#   prometheus/alertas.yml                →   alarmas de CloudWatch
#   «quién recibe la alerta»              →   tema de SNS (correo, chat, el sistema de guardias)
#   scripts/seguir-peticion.sh            →   consulta guardada de Logs Insights
#
# Aquí NO hay servidores ni contenedores: solo el lugar donde llegarían los registros y las alarmas.
# Costo: los registros cobran por GB que entra y por GB guardado; cada alarma cobra por mes.
# Sin cuenta: bash sin-cuenta/plan-sin-cuenta.sh tu-usuario  (calcula el plan sin crear nada).

terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Proyecto    = "villa-nube"
      Entorno     = var.entorno
      Responsable = var.responsable
      Curso       = "estudia-nube-intermedio"
      Clase       = "8"
    }
  }
}

locals {
  nombre    = "villa-nube-${var.entorno}"
  namespace = "VillaNube/${var.entorno}"
  # Las mismas líneas JSON que escribe la API en el laboratorio
  radicar = "$.evento = \"peticion\" && $.metodo = \"POST\" && $.ruta = \"/solicitudes\""
}

# ─── Registros ─────────────────────────────────────────────────────────────────
# Aquí llegarían las líneas JSON de las copias de la API (por ejemplo, desde ECS con el driver awslogs).
resource "aws_cloudwatch_log_group" "api" {
  name              = "/${local.nombre}/api-tramites"
  retention_in_days = var.dias_de_registros # después se borran solos: menos costo, menos datos guardados
}

# ─── De registros a métricas ──────────────────────────────────────────────────
# Señal 1: cuántas radicaciones hubo
resource "aws_cloudwatch_log_metric_filter" "radicaciones" {
  name           = "${local.nombre}-radicaciones"
  log_group_name = aws_cloudwatch_log_group.api.name
  pattern        = "{ ${local.radicar} }"
  metric_transformation {
    namespace     = local.namespace
    name          = "Radicaciones"
    value         = "1"
    default_value = "0"
  }
}

# Señal 2: cuántas terminaron en error del servidor (5xx)
resource "aws_cloudwatch_log_metric_filter" "radicaciones_con_error" {
  name           = "${local.nombre}-radicaciones-con-error"
  log_group_name = aws_cloudwatch_log_group.api.name
  pattern        = "{ ${local.radicar} && $.estado >= 500 }"
  metric_transformation {
    namespace     = local.namespace
    name          = "RadicacionesConError"
    value         = "1"
    default_value = "0"
  }
}

# Señal 3: cuánto tardó cada radicación (el número sale del campo duracion_ms de la línea)
resource "aws_cloudwatch_log_metric_filter" "duracion_radicar" {
  name           = "${local.nombre}-duracion-radicar"
  log_group_name = aws_cloudwatch_log_group.api.name
  pattern        = "{ ${local.radicar} }"
  metric_transformation {
    namespace = local.namespace
    name      = "DuracionRadicarMs"
    value     = "$.duracion_ms"
    unit      = "Milliseconds"
  }
}

# ─── Quién se entera ───────────────────────────────────────────────────────────
resource "aws_sns_topic" "alertas" {
  name = "${local.nombre}-alertas"
}

resource "aws_sns_topic_subscription" "correo" {
  count     = var.correo_alertas == "" ? 0 : 1
  topic_arn = aws_sns_topic.alertas.arn
  protocol  = "email"
  endpoint  = var.correo_alertas
}

# ─── Alarmas: las mismas tres preguntas del laboratorio ───────────────────────
# Alerta 1 · RadicarConErrores: más del 5 % de errores en 2 de los últimos 3 minutos
resource "aws_cloudwatch_metric_alarm" "radicar_con_errores" {
  alarm_name          = "${local.nombre}-radicar-con-errores"
  alarm_description   = "Más del 5 % de las radicaciones fallan (5xx). Runbook: runbooks/RB-01-radicar-falla-o-lenta.md"
  comparison_operator = "GreaterThanThreshold"
  threshold           = 5
  evaluation_periods  = 3
  datapoints_to_alarm = 2                # «M de N»: 2 minutos malos de 3, no un solo pico
  treat_missing_data  = "notBreaching"   # sin peticiones no hay errores… ¿o sí? (lo discutimos en clase)
  alarm_actions       = [aws_sns_topic.alertas.arn]
  ok_actions          = [aws_sns_topic.alertas.arn]

  metric_query {
    id          = "porcentaje"
    expression  = "100 * errores / MAX([total, 1])"
    label       = "% de radicaciones con error"
    return_data = true
  }
  metric_query {
    id = "errores"
    metric {
      namespace   = local.namespace
      metric_name = "RadicacionesConError"
      period      = 60
      stat        = "Sum"
    }
  }
  metric_query {
    id = "total"
    metric {
      namespace   = local.namespace
      metric_name = "Radicaciones"
      period      = 60
      stat        = "Sum"
    }
  }
}

# Alerta 2 · RadicarLenta: el percentil 95 pasa de 1 segundo
resource "aws_cloudwatch_metric_alarm" "radicar_lenta" {
  alarm_name          = "${local.nombre}-radicar-lenta"
  alarm_description   = "El 5 % más lento de las radicaciones tarda más de 1 s. Runbook: runbooks/RB-01-radicar-falla-o-lenta.md"
  namespace           = local.namespace
  metric_name         = "DuracionRadicarMs"
  extended_statistic  = "p95"
  period              = 60
  evaluation_periods  = 3
  datapoints_to_alarm = 2
  comparison_operator = "GreaterThanThreshold"
  threshold           = 1000
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alertas.arn]
}

# Alerta 3 · TraficoRaro: detección de anomalías. No hay umbral fijo: CloudWatch aprende el patrón
# normal (más radicaciones a las 10 a. m. que a las 3 a. m.) y avisa si el tráfico se sale de la banda.
# Necesita unas dos semanas de datos para aprender. Útil para «nadie está radicando» (¿se cayó algo antes?).
resource "aws_cloudwatch_metric_alarm" "trafico_raro" {
  alarm_name          = "${local.nombre}-trafico-raro"
  alarm_description   = "Las radicaciones se salen de su patrón normal. Revisar antes de actuar: ¿hay una campaña, un festivo, un ataque?"
  comparison_operator = "LessThanLowerOrGreaterThanUpperThreshold"
  evaluation_periods  = 5
  datapoints_to_alarm = 4
  threshold_metric_id = "banda"
  treat_missing_data  = "breaching" # aquí SIN datos sí es mala señal: nadie radica
  alarm_actions       = [aws_sns_topic.alertas.arn]

  metric_query {
    id          = "banda"
    expression  = "ANOMALY_DETECTION_BAND(radicaciones, 2)"
    label       = "Rango esperado"
    return_data = true
  }
  metric_query {
    id          = "radicaciones"
    return_data = true
    metric {
      namespace   = local.namespace
      metric_name = "Radicaciones"
      period      = 300
      stat        = "Sum"
    }
  }
}

# ─── Consultas guardadas de Logs Insights (el equivalente a nuestros scripts) ─
resource "aws_cloudwatch_query_definition" "seguir_peticion" {
  name            = "${local.nombre}/seguir-una-peticion"
  log_group_names = [aws_cloudwatch_log_group.api.name]
  query_string    = <<-EOT
    fields @timestamp, instancia, evento, estado, duracion_ms, id_solicitud
    | filter request_id = "PEGA-AQUI-EL-REQUEST-ID"
    | sort @timestamp asc
  EOT
}

resource "aws_cloudwatch_query_definition" "radicaciones_por_copia" {
  name            = "${local.nombre}/radicaciones-por-copia"
  log_group_names = [aws_cloudwatch_log_group.api.name]
  query_string    = <<-EOT
    filter evento = "peticion" and metodo = "POST" and ruta = "/solicitudes"
    | stats count(*) as radicaciones, sum(estado >= 500) as errores, pct(duracion_ms, 95) as p95_ms by instancia
    | sort p95_ms desc
  EOT
}
