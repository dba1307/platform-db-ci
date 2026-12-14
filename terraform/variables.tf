variable "db_name" {
  description = "Name of the initial PostgreSQL database"
  type        = string
  default     = "platform_app"
}

variable "db_password" {
  description = "PostgreSQL superuser password"
  type        = string
  sensitive   = true # Hides the password in terminal logs!
}

variable "external_port" {
  description = "Host port mapped to PostgreSQL"
  type        = number
  default     = 5433
}
