output "grupo_de_registros" {
  description = "Donde llegarían las líneas JSON de la API"
  value       = aws_cloudwatch_log_group.api.name
}

output "alarmas" {
  description = "Las alarmas creadas"
  value = [
    aws_cloudwatch_metric_alarm.radicar_con_errores.alarm_name,
    aws_cloudwatch_metric_alarm.radicar_lenta.alarm_name,
    aws_cloudwatch_metric_alarm.trafico_raro.alarm_name,
  ]
}

output "tema_de_alertas" {
  description = "A dónde se envían las alarmas (suscribe tu correo, un chat o tu sistema de guardias)"
  value       = aws_sns_topic.alertas.arn
}
