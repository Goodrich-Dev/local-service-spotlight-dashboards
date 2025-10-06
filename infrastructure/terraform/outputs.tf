output "analytics_readonly_role" {
  description = "Role granted SELECT privileges on analytics tables"
  value       = postgresql_role.analytics_readonly.name
}
