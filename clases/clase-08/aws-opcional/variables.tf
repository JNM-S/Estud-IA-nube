variable "region" {
  description = "Región de AWS"
  type        = string
  default     = "us-east-1"
}

variable "entorno" {
  description = "desarrollo o pruebas"
  type        = string
  default     = "pruebas"
  validation {
    condition     = contains(["desarrollo", "pruebas"], var.entorno)
    error_message = "El entorno debe ser desarrollo o pruebas."
  }
}

variable "responsable" {
  description = "Tu usuario de GitHub: queda en las etiquetas de todo lo que se crea"
  type        = string
}

variable "dias_de_registros" {
  description = "Cuántos días se guardan los registros. Más días = más costo de almacenamiento"
  type        = number
  default     = 14
}

variable "correo_alertas" {
  description = "Correo que recibe las alarmas (vacío = nadie). AWS envía un correo para confirmar la suscripción"
  type        = string
  default     = ""
}
