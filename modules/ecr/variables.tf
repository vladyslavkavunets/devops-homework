variable "ecr_name" {
  description = "Name of the ECR repository"
  type        = string
}

variable "scan_on_push" {
  description = "Scan images for vulnerabilities on push"
  type        = bool
  default     = true
}

variable "oidc_provider_arn" {
  description = "ARN of the EKS OIDC provider"
  type        = string
}

variable "oidc_issuer" {
  description = "EKS OIDC issuer without the https prefix"
  type        = string
}

variable "push_service_account" {
  description = "Service account allowed to push images, as namespace:name"
  type        = string
}
