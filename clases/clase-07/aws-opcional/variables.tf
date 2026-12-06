variable "region" {
  description = "Región de AWS"
  type        = string
  default     = "us-east-1"
}

variable "zonas" {
  description = "Dos zonas de disponibilidad de la región (el balanceador necesita al menos dos)"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
  validation {
    condition     = length(var.zonas) == 2
    error_message = "Escribe exactamente dos zonas de disponibilidad."
  }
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

variable "limite_peticiones_por_ip" {
  description = "Peticiones permitidas a una misma IP en una ventana de 5 minutos antes de bloquearla"
  type        = number
  default     = 1000
}
