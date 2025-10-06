variable "db_host" {
  description = "Hostname of the PostgreSQL server"
  type        = string
}

variable "db_port" {
  description = "Port of the PostgreSQL server"
  type        = number
  default     = 5432
}

variable "db_name" {
  description = "Database name for the analytics warehouse"
  type        = string
}

variable "db_user" {
  description = "Database user with schema/table management rights"
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Password for the management user"
  type        = string
  sensitive   = true
}

variable "db_sslmode" {
  description = "SSL mode for the PostgreSQL connection"
  type        = string
  default     = "require"
}
