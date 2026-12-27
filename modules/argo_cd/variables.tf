variable "namespace" {
  description = "Namespace for Argo CD"
  type        = string
  default     = "argocd"
}

variable "chart_version" {
  description = "Version of the Argo CD Helm chart"
  type        = string
  default     = "10.20.14"
}

variable "service_type" {
  description = "Type of the Kubernetes service"
  type        = string
  default     = "LoadBalancer"
}

variable "service_http_port" {
  description = "HTTP port of the Argo CD service"
  type        = number
  default     = 80
}

variable "service_https_port" {
  description = "HTTPS port of the Argo CD service"
  type        = number
  default     = 443
}

variable "app_name" {
  description = "Name of the Argo CD application"
  type        = string
  default     = "django-app"
}

variable "app_namespace" {
  description = "Namespace for the application"
  type        = string
  default     = "django-app"
}

variable "gitops_repo_url" {
  description = "Repository with the Helm chart of the application"
  type        = string
  default     = "https://github.com/vladyslavkavunets/devops-homework-gitops.git"
}

variable "gitops_branch" {
  description = "Branch that Argo CD follows"
  type        = string
  default     = "main"
}

variable "gitops_chart_path" {
  description = "Path to the Helm chart in the repository"
  type        = string
  default     = "charts/django-app"
}
