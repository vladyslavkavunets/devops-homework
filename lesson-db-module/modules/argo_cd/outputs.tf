output "url_command" {
  description = "Command that prints the Argo CD address"
  value       = "kubectl get svc argocd-server -n ${var.namespace}"
}

output "admin_password" {
  description = "Initial password of the Argo CD admin user"
  value       = data.kubernetes_secret_v1.admin.data["password"]
  sensitive   = true
}
