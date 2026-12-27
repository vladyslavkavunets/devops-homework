variable "namespace" {
  description = "Namespace for Prometheus and Grafana"
  type        = string
  default     = "monitoring"
}

variable "prometheus_chart_version" {
  description = "Version of the Prometheus Helm chart"
  type        = string
  default     = "31.3.1"
}

variable "grafana_chart_version" {
  description = "Version of the Grafana Helm chart"
  type        = string
  default     = "15.7.0"
}

variable "metrics_server_chart_version" {
  description = "Version of the metrics-server Helm chart"
  type        = string
  default     = "3.14.0"
}

variable "install_metrics_server" {
  description = "Install metrics-server required by the HPA"
  type        = bool
  default     = true
}

variable "metrics_server_args" {
  description = "Additional metrics-server arguments"
  type        = list(string)
  default     = []
}

variable "persistence_enabled" {
  description = "Keep monitoring data on persistent volumes"
  type        = bool
  default     = true
}

variable "host_root_mount" {
  description = "Mount the node root filesystem into node-exporter"
  type        = bool
  default     = true
}
