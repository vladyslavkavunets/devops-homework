variable "name" {
  description = "Name prefix for the database and related resources"
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,40}$", var.name))
    error_message = "The name must start with a letter and contain only lowercase letters, digits and hyphens."
  }
}

variable "use_aurora" {
  description = "Create an Aurora cluster instead of a single RDS instance"
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database engine: postgres or mysql"
  type        = string
  default     = "postgres"

  validation {
    condition     = contains(["postgres", "mysql"], var.engine)
    error_message = "The engine must be postgres or mysql."
  }
}

variable "engine_version" {
  description = "Database engine version"
  type        = string
  default     = "17"
}

variable "instance_class" {
  description = "Instance class of the database"
  type        = string
  default     = "db.t3.medium"
}

variable "multi_az" {
  description = "Run a standby in another availability zone, for Aurora add a replica"
  type        = bool
  default     = false
}

variable "aurora_replica_count" {
  description = "Number of Aurora read replicas"
  type        = number
  default     = 0

  validation {
    condition     = var.aurora_replica_count >= 0 && var.aurora_replica_count <= 15
    error_message = "Aurora supports from 0 to 15 replicas."
  }
}

variable "vpc_id" {
  description = "ID of the VPC for the security group"
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs for the DB subnet group, in at least two availability zones"
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "At least two subnets are required."
  }
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to connect to the database"
  type        = list(string)
  default     = []
}

variable "allowed_security_group_ids" {
  description = "Security group IDs allowed to connect to the database"
  type        = list(string)
  default     = []
}

variable "port" {
  description = "Database port, the engine default is used when null"
  type        = number
  default     = null
}

variable "db_name" {
  description = "Name of the initial database"
  type        = string
  default     = "app"
}

variable "master_username" {
  description = "Master user name"
  type        = string
  default     = "dbadmin"
}

variable "master_password" {
  description = "Master password, AWS Secrets Manager generates it when null"
  type        = string
  default     = null
  sensitive   = true
}

variable "parameters" {
  description = "Parameter group values that extend or override the defaults"
  type        = map(string)
  default     = {}
}

variable "parameter_group_family" {
  description = "Parameter group family, derived from the engine and version when null"
  type        = string
  default     = null
}

variable "allocated_storage" {
  description = "Initial storage of the RDS instance in GiB"
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Storage autoscaling limit of the RDS instance in GiB"
  type        = number
  default     = 100
}

variable "backup_retention_period" {
  description = "Number of days to keep backups"
  type        = number
  default     = 7
}

variable "deletion_protection" {
  description = "Protect the database from deletion"
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot when the database is deleted"
  type        = bool
  default     = true
}

variable "apply_immediately" {
  description = "Apply changes immediately instead of the maintenance window"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Additional tags for all resources"
  type        = map(string)
  default     = {}
}
