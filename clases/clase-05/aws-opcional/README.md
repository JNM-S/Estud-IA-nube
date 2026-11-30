# Opcional · Un bucket S3 para los documentos de Villa Nube

**Crear el bucket requiere una cuenta de AWS** propia o del programa. **Sin cuenta también puedes participar:** haz el [reto opcional](#reto-opcional--plan-de-aws-sin-cuenta) y calcula el plan tú mismo, o lee el plan guardado en [`../ejercicios/planes/aws-crear-bucket.txt`](../ejercicios/planes/aws-crear-bucket.txt).

## Qué crea

Cuatro recursos: un bucket S3 con nombre único, versionado (guarda versiones anteriores de cada archivo), cifrado y bloqueo de acceso público. Vacío y por unas horas, su costo es de centavos o cero. **Destrúyelo al terminar.**

## Antes de empezar

1. **Nunca** escribas tus llaves de AWS en un archivo `.tf`. Configúralas en la terminal con `aws configure` (AWS CLI) o con las variables `AWS_ACCESS_KEY_ID` y `AWS_SECRET_ACCESS_KEY`.
2. Usa un usuario o rol con permisos solo sobre S3, no la cuenta raíz.
3. Activa una alerta de presupuesto en AWS Budgets por un monto bajo.

## Pasos

```bash
cp terraform.tfvars.ejemplo terraform.tfvars   # cambia tu usuario de GitHub
terraform init
terraform plan        # debe decir: Plan: 4 to add, 0 to change, 0 to destroy
terraform apply       # escribe yes
terraform output      # nombre del bucket
terraform destroy     # al terminar, siempre
```

## Reto opcional · Plan de AWS sin cuenta

Terraform puede calcular **qué crearía** en AWS sin conectarse a AWS: le damos llaves falsas y le pedimos que no las compruebe. Sirve para leer y discutir el plan; **no** sirve para `apply`.

```bash
cd clases/clase-05/aws-opcional
bash sin-cuenta/plan-sin-cuenta.sh tu-usuario-de-github pruebas
```

El script:

1. Copia `sin-cuenta/proveedor_sin_cuenta.tf.ejemplo` como `zz_sin_cuenta_override.tf`. Un archivo que termina en `_override.tf` **reemplaza** partes de un bloque ya escrito; aquí reemplaza las llaves del proveedor `aws`.
2. Corre `terraform init` y `terraform plan -refresh=false` (no lee nada en AWS).
3. Guarda el resultado en `plan-sin-cuenta.txt` y **borra el override** al salir, aunque algo falle.

Debes ver `Plan: 4 to add, 0 to change, 0 to destroy`.

**Preguntas del reto** (respóndelas en tu ADR o en el chat de la clase):

- ¿Cuáles son los 4 recursos y qué protege cada uno?
- ¿Qué valores aparecen como `(known after apply)` y por qué Terraform no los conoce todavía?
- Cambia `pruebas` por `desarrollo`: ¿qué cambia en el plan?
- ¿Qué pasaría si intentas `terraform apply` con este override? (Spoiler: AWS rechaza las llaves.)
- El pipeline corre este mismo script en cada cambio (paso *Plan de AWS sin cuenta* del job *Formato y validación*). ¿Qué ventaja tiene revisar el plan de la nube antes de tener cuenta?

> Esto es una simulación. El plan muestra la intención, pero no detecta errores que solo AWS conoce: permisos, nombres ocupados, límites de la cuenta.

## Estado remoto

`backend.tf.ejemplo` muestra cómo se guarda el estado en un bucket compartido con bloqueo (`use_lockfile = true`, disponible desde Terraform 1.10; antes se usaba una tabla de DynamoDB, hoy marcada como obsoleta). Se lee en clase; para usarlo necesitas un bucket de estados creado aparte.

## En el pipeline

El workflow de la Clase 5 **valida** esta carpeta y calcula su plan con llaves falsas: no tiene credenciales y no crea nada. Para aplicar desde GitHub Actions se usa OIDC (GitHub obtiene permisos temporales de AWS sin guardar llaves); lo veremos cuando el proyecto pase a la nube.
