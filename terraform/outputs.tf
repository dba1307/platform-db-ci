output "container_name" {
  description = "Name of the running Postgres container"
  value       = docker_container.postgres_db.name
}

output "connection_string" {
  description = "Local psql connection command"
  value       = "psql -h localhost -p ${var.external_port} -U postgres -d ${var.db_name}"
}
