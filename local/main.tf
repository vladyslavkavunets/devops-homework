terraform {
  required_version = ">= 1.6.0"

  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }

    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.38"
    }
  }
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "docker-desktop"
}

provider "helm" {
  kubernetes = {
    config_path    = "~/.kube/config"
    config_context = "docker-desktop"
  }
}

variable "github_username" {
  description = "GitHub user that pushes to the GitOps repository"
  type        = string
  default     = "vladyslavkavunets"
}

variable "github_token" {
  description = "GitHub token with write access to the GitOps repository"
  type        = string
  sensitive   = true
}

module "jenkins" {
  source                = "../modules/jenkins"
  service_port          = 8080
  github_username       = var.github_username
  github_token          = var.github_token
  image_push_repository = "host.docker.internal:5002/django-app"
  image_pull_repository = "localhost:5002/django-app"
  kaniko_extra_args     = "--insecure"
}

module "argo_cd" {
  source             = "../modules/argo_cd"
  service_http_port  = 8081
  service_https_port = 8443
}

output "jenkins_admin_password" {
  description = "Password of the Jenkins admin user"
  value       = module.jenkins.admin_password
  sensitive   = true
}

output "argo_cd_admin_password" {
  description = "Initial password of the Argo CD admin user"
  value       = module.argo_cd.admin_password
  sensitive   = true
}

variable "install_metrics_server" {
  description = "Set to false if metrics-server is already installed"
  type        = bool
  default     = true
}

module "monitoring" {
  source                 = "../modules/monitoring"
  install_metrics_server = var.install_metrics_server
  metrics_server_args    = ["--kubelet-insecure-tls"]
  persistence_enabled    = false
  host_root_mount        = false
}

output "grafana_admin_password" {
  description = "Password of the Grafana admin user"
  value       = module.monitoring.grafana_admin_password
  sensitive   = true
}
