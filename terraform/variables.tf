variable "subscription_id" {
  description = "ID de tu suscripcion de Azure (az account show --query id -o tsv)"
  type        = string
}

variable "location" {
  description = "Region. brazilsouth funciono en tu suscripcion de estudiante."
  type        = string
  default     = "brazilsouth"
}

variable "sufijo" {
  description = "Numeros para que los nombres sean unicos en Azure (ej: tu CI). Solo minusculas y numeros."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,10}$", var.sufijo))
    error_message = "El sufijo debe tener de 3 a 10 caracteres, solo minusculas y numeros."
  }
}

variable "sql_admin_user" {
  description = "Usuario administrador de Azure SQL"
  type        = string
}

variable "sql_admin_password" {
  description = "Contrasena del administrador de Azure SQL"
  type        = string
  sensitive   = true
}

variable "mi_ip" {
  description = "Opcional: tu IP publica. Si se deja vacia, Terraform la detecta sola."
  type        = string
  default     = ""
}
