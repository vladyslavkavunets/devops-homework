output "s3_bucket_url" {
  description = "URL of the S3 bucket with Terraform state"
  value       = module.s3_backend.s3_bucket_url
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table for state locking"
  value       = module.s3_backend.dynamodb_table_name
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

output "nat_gateway_id" {
  description = "ID of the NAT Gateway"
  value       = module.vpc.nat_gateway_id
}

output "ecr_repository_url" {
  description = "URL of the ECR repository"
  value       = module.ecr.repository_url
}

output "eks_cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "API endpoint of the EKS cluster"
  value       = module.eks.cluster_endpoint
}

output "eks_node_group_name" {
  description = "Name of the EKS node group"
  value       = module.eks.node_group_name
}

output "jenkins_url_command" {
  description = "Command that prints the Jenkins address"
  value       = module.jenkins.url_command
}

output "jenkins_admin_password" {
  description = "Password of the Jenkins admin user"
  value       = module.jenkins.admin_password
  sensitive   = true
}

output "argo_cd_url_command" {
  description = "Command that prints the Argo CD address"
  value       = module.argo_cd.url_command
}

output "argo_cd_admin_password" {
  description = "Initial password of the Argo CD admin user"
  value       = module.argo_cd.admin_password
  sensitive   = true
}

output "db_engine" {
  description = "Engine of the created database"
  value       = module.rds.engine
}

output "db_endpoint" {
  description = "Address of the database"
  value       = module.rds.endpoint
}

output "db_reader_endpoint" {
  description = "Address of the database for reading"
  value       = module.rds.reader_endpoint
}

output "db_port" {
  description = "Port of the database"
  value       = module.rds.port
}

output "db_secret_arn" {
  description = "ARN of the secret with the master password"
  value       = module.rds.master_user_secret_arn
}

output "grafana_url_command" {
  description = "Command that opens Grafana"
  value       = module.monitoring.grafana_url_command
}

output "grafana_admin_password" {
  description = "Password of the Grafana admin user"
  value       = module.monitoring.grafana_admin_password
  sensitive   = true
}
