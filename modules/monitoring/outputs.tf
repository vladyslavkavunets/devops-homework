output "grafana_url_command" {
  description = "Command that opens Grafana"
  value       = "kubectl port-forward svc/grafana 3000:80 -n ${var.namespace}"
}

output "grafana_admin_password" {
  description = "Password of the Grafana admin user"
  value       = data.kubernetes_secret_v1.grafana.data["admin-password"]
  sensitive   = true
}
