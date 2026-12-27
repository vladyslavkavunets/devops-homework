variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version of the cluster"
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs for the cluster control plane"
  type        = list(string)
}

variable "node_subnet_ids" {
  description = "Subnet IDs for the worker nodes"
  type        = list(string)
}

variable "node_instance_type" {
  description = "EC2 instance type of the worker nodes"
  type        = string
}

variable "node_desired_size" {
  description = "Desired number of worker nodes"
  type        = number
}

variable "node_min_size" {
  description = "Minimum number of worker nodes"
  type        = number
}

variable "node_max_size" {
  description = "Maximum number of worker nodes"
  type        = number
}
