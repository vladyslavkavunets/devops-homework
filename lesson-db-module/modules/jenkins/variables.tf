variable "namespace" {
  description = "Namespace for Jenkins"
  type        = string
  default     = "jenkins"
}

variable "chart_version" {
  description = "Version of the Jenkins Helm chart"
  type        = string
  default     = "5.16.1"
}

variable "service_type" {
  description = "Type of the Kubernetes service"
  type        = string
  default     = "LoadBalancer"
}

variable "service_port" {
  description = "Port of the Jenkins service"
  type        = number
  default     = 8080
}

variable "github_username" {
  description = "GitHub user that pushes to the GitOps repository"
  type        = string
}

variable "github_token" {
  description = "GitHub token with write access to the GitOps repository"
  type        = string
  sensitive   = true
}

variable "app_repo_url" {
  description = "Repository with the application and the Jenkinsfile"
  type        = string
  default     = "https://github.com/vladyslavkavunets/devops-homework.git"
}

variable "app_repo_branch" {
  description = "Branch with the application"
  type        = string
  default     = "lesson-db-module"
}

variable "jenkinsfile_path" {
  description = "Path to the Jenkinsfile in the application repository"
  type        = string
  default     = "lesson-db-module/Jenkinsfile"
}

variable "gitops_repo" {
  description = "GitOps repository on github.com, as owner/name"
  type        = string
  default     = "vladyslavkavunets/devops-homework-gitops"
}

variable "image_push_repository" {
  description = "Image repository address used by Kaniko"
  type        = string
}

variable "image_pull_repository" {
  description = "Image repository address used by the cluster"
  type        = string
}

variable "kaniko_extra_args" {
  description = "Additional Kaniko arguments"
  type        = string
  default     = ""
}

variable "agent_role_arn" {
  description = "IAM role for the Jenkins agent service account"
  type        = string
  default     = ""
}
