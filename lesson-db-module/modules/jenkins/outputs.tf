output "url_command" {
  description = "Command that prints the Jenkins address"
  value       = "kubectl get svc jenkins -n ${var.namespace}"
}

output "admin_password" {
  description = "Password of the Jenkins admin user"
  value       = data.kubernetes_secret_v1.jenkins.data["jenkins-admin-password"]
  sensitive   = true
}
