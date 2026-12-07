# Clase 7 · Opcional en AWS: la red de Villa Nube

El mismo dibujo del laboratorio local, escrito con piezas de AWS en Terraform. **No crea servidores ni base de datos**: solo la red, las reglas de quién habla con quién, el balanceador y el WAF.

| En el laboratorio local | En AWS (este Terraform) |
| --- | --- |
| Red `publica` | 2 subredes públicas con ruta a internet (`aws_subnet.publica`) |
| Redes internas `aplicacion` y `datos` | 2 subredes privadas, sin ruta de entrada (`aws_subnet.privada`) |
| «Este contenedor está en esta red» | Grupos de seguridad que se referencian entre sí |
| Balanceador nginx en capa 7 | Application Load Balancer + regla `/interno/*` → 403 |
| Borde con ModSecurity y OWASP CRS | AWS WAF con reglas administradas (comunes, inyección SQL) y límite por IP |

## Con cuenta de AWS

```bash
cd clases/clase-07/aws-opcional
cp terraform.tfvars.ejemplo terraform.tfvars    # escribe tu usuario
terraform init
terraform plan        # lee el plan: 23 recursos
terraform apply       # el ALB y el WAF cobran por hora
terraform destroy     # el mismo día
```

## Sin cuenta

```bash
cd clases/clase-07/aws-opcional
bash sin-cuenta/plan-sin-cuenta.sh tu-usuario-de-github
```

Calcula el plan con llaves falsas, sin crear nada. Escribe en tu evidencia «plan calculado sin cuenta».

## Para leer

- `main.tf`: busca las palabras **Flujo 1**, **Flujo 2** y **Flujo 3**. Son la tabla de flujos del ejercicio 4 escrita como reglas.
- `dns-failover.tf.ejemplo`: DNS que cambia de región cuando la principal falla, y DNS por latencia. No se aplica: necesita un dominio propio.

> Material de apoyo generado con asistencia de IA y revisado por el profesor del curso.
