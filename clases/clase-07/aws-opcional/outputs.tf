output "direccion_publica" {
  description = "El nombre DNS del balanceador: la única dirección pública de la arquitectura"
  value       = "http://${aws_lb.publico.dns_name}"
}

output "subredes_privadas" {
  description = "Donde irían la app (ECS Fargate) y la base de datos (RDS): sin entrada desde internet"
  value       = aws_subnet.privada[*].id
}

output "grupos_de_seguridad" {
  description = "Úsalos al crear la app y la base de datos"
  value = {
    app        = aws_security_group.app.id
    base_datos = aws_security_group.base_datos.id
  }
}
