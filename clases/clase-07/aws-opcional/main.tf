# Clase 7 · Opcional en AWS: la red de Villa Nube con fronteras
# Es el mismo dibujo del laboratorio local, ahora con piezas de AWS:
#
#   internet ──► ALB (subredes públicas) ──► app (subredes privadas) ──► base de datos (subredes privadas)
#                 ▲ WAF con reglas administradas
#
#   laboratorio local            AWS
#   red "publica"           →   subredes públicas (tienen ruta a internet)
#   redes internas          →   subredes privadas (sin ruta de entrada desde internet)
#   borde con ModSecurity   →   AWS WAF asociado al balanceador
#   balanceador nginx       →   Application Load Balancer (capa 7)
#   "quién está en qué red" →   grupos de seguridad: quién puede hablar con quién, y por qué puerto
#
# Aquí NO hay servidores, contenedores ni base de datos: solo la red, las reglas y la puerta.
# El ALB y el WAF cobran por hora mientras existan: si haces apply, haz destroy el mismo día.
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
      Clase       = "7"
    }
  }
}

locals {
  nombre = "villa-nube-${var.entorno}"
}

# ─── 1. La red privada virtual (VPC) y sus subredes ──────────────────────────
resource "aws_vpc" "principal" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true # el DNS interno: los recursos se encuentran por nombre
  enable_dns_hostnames = true
  tags                 = { Name = local.nombre }
}

# Públicas: aquí vive SOLO el balanceador. Dos zonas de disponibilidad (el ALB lo exige).
resource "aws_subnet" "publica" {
  count                   = 2
  vpc_id                  = aws_vpc.principal.id
  cidr_block              = cidrsubnet("10.20.0.0/16", 8, count.index) # 10.20.0.0/24 y 10.20.1.0/24
  availability_zone       = var.zonas[count.index]
  map_public_ip_on_launch = false
  tags                    = { Name = "${local.nombre}-publica-${count.index + 1}", Zona = "publica" }
}

# Privadas: aplicación y datos. No tienen ruta desde internet.
resource "aws_subnet" "privada" {
  count             = 2
  vpc_id            = aws_vpc.principal.id
  cidr_block        = cidrsubnet("10.20.0.0/16", 8, count.index + 10) # 10.20.10.0/24 y 10.20.11.0/24
  availability_zone = var.zonas[count.index]
  tags              = { Name = "${local.nombre}-privada-${count.index + 1}", Zona = "privada" }
}

# La puerta de la VPC hacia internet, y la ruta que SOLO usan las subredes públicas
resource "aws_internet_gateway" "principal" {
  vpc_id = aws_vpc.principal.id
  tags   = { Name = local.nombre }
}

resource "aws_route_table" "publica" {
  vpc_id = aws_vpc.principal.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.principal.id
  }
  tags = { Name = "${local.nombre}-publica" }
}

resource "aws_route_table_association" "publica" {
  count          = 2
  subnet_id      = aws_subnet.publica[count.index].id
  route_table_id = aws_route_table.publica.id
}
# Las privadas usan la tabla principal de la VPC: solo conocen la propia VPC.
# Si la app necesitara SALIR a internet (descargar algo, llamar una API externa), haría falta
# un NAT Gateway. Cuesta por hora y por dato: es una decisión de la Mesa del arquitecto.

# ─── 2. Los grupos de seguridad: quién habla con quién ───────────────────────
# Leer como la tabla de flujos: cada regla de entrada responde «¿desde dónde?» y «¿por qué puerta?».
resource "aws_security_group" "balanceador" {
  name        = "${local.nombre}-balanceador"
  description = "Entrada publica: solo HTTP hacia el balanceador"
  vpc_id      = aws_vpc.principal.id
}

resource "aws_vpc_security_group_ingress_rule" "internet_a_balanceador" {
  security_group_id = aws_security_group.balanceador.id
  description       = "Flujo 1: ciudadanos hacia el balanceador"
  cidr_ipv4         = "0.0.0.0/0" # internet: el ÚNICO lugar donde se acepta
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_egress_rule" "balanceador_a_app" {
  security_group_id            = aws_security_group.balanceador.id
  description                  = "Flujo 2: el balanceador solo puede hablar con la app"
  referenced_security_group_id = aws_security_group.app.id
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
}

resource "aws_security_group" "app" {
  name        = "${local.nombre}-app"
  description = "La API solo recibe trafico del balanceador"
  vpc_id      = aws_vpc.principal.id
}

resource "aws_vpc_security_group_ingress_rule" "balanceador_a_app" {
  security_group_id            = aws_security_group.app.id
  description                  = "Flujo 2: solo desde el balanceador (no desde una IP: desde su grupo)"
  referenced_security_group_id = aws_security_group.balanceador.id
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
}

resource "aws_vpc_security_group_egress_rule" "app_a_base_datos" {
  security_group_id            = aws_security_group.app.id
  description                  = "Flujo 3: la app hacia la base de datos"
  referenced_security_group_id = aws_security_group.base_datos.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_security_group" "base_datos" {
  name        = "${local.nombre}-base-datos"
  description = "PostgreSQL solo desde la app"
  vpc_id      = aws_vpc.principal.id
}

resource "aws_vpc_security_group_ingress_rule" "app_a_base_datos" {
  security_group_id            = aws_security_group.base_datos.id
  description                  = "Flujo 3: solo desde la app. Nunca 0.0.0.0/0"
  referenced_security_group_id = aws_security_group.app.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}
# La base de datos no tiene reglas de salida: no necesita iniciar conexiones.

# ─── 3. El balanceador de aplicación (capa 7) ───────────────────────────────
resource "aws_lb" "publico" {
  name                       = "${local.nombre}-alb"
  load_balancer_type         = "application"
  internal                   = false # de cara a internet
  subnets                    = aws_subnet.publica[*].id
  security_groups            = [aws_security_group.balanceador.id]
  drop_invalid_header_fields = true
}

resource "aws_lb_target_group" "api" {
  name        = "${local.nombre}-api"
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip" # contenedores (ECS Fargate) se registran por IP
  vpc_id      = aws_vpc.principal.id

  health_check {
    path                = "/listo" # la readiness de la Clase 6: ¿puedes recibir tráfico?
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 15
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.publico.arn
  port              = 80
  protocol          = "HTTP" # en producción: HTTPS (443) con un certificado de ACM
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.api.arn
  }
}

# Una decisión por ruta, como /interno en el laboratorio: solo posible en capa 7
resource "aws_lb_listener_rule" "interno" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 10
  condition {
    path_pattern { values = ["/interno/*"] }
  }
  action {
    type = "fixed-response"
    fixed_response {
      content_type = "text/plain"
      message_body = "No disponible"
      status_code  = "403"
    }
  }
}

# ─── 4. El cortafuegos de aplicación web (WAF) ──────────────────────────────
resource "aws_wafv2_web_acl" "borde" {
  name  = "${local.nombre}-waf"
  scope = "REGIONAL" # REGIONAL para un ALB; CLOUDFRONT para una CDN

  default_action {
    allow {} # lo que ninguna regla bloquea, pasa
  }

  # Reglas administradas por AWS: el equivalente al OWASP Core Rule Set del laboratorio
  rule {
    name     = "reglas-comunes"
    priority = 1
    override_action {
      none {} # cambia a count {} para el modo "solo anotar" mientras revisas falsas alarmas
    }
    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesCommonRuleSet"
      }
    }
    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "reglas-comunes"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "inyeccion-sql"
    priority = 2
    override_action {
      none {}
    }
    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesSQLiRuleSet"
      }
    }
    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "inyeccion-sql"
      sampled_requests_enabled   = true
    }
  }

  # Una regla propia: limitar cuántas peticiones puede hacer una misma IP
  rule {
    name     = "limite-por-ip"
    priority = 3
    action {
      block {}
    }
    statement {
      rate_based_statement {
        limit              = var.limite_peticiones_por_ip
        aggregate_key_type = "IP"
      }
    }
    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "limite-por-ip"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = local.nombre
    sampled_requests_enabled   = true
  }
}

resource "aws_wafv2_web_acl_association" "borde" {
  resource_arn = aws_lb.publico.arn
  web_acl_arn  = aws_wafv2_web_acl.borde.arn
}
