output "endpoint" {
  description = "Address for reading and writing"
  value       = var.use_aurora ? one(aws_rds_cluster.main[*].endpoint) : one(aws_db_instance.main[*].address)
}

output "reader_endpoint" {
  description = "Address for reading, equals the main address for RDS"
  value       = var.use_aurora ? one(aws_rds_cluster.main[*].reader_endpoint) : one(aws_db_instance.main[*].address)
}

output "port" {
  description = "Database port"
  value       = local.port
}

output "database_name" {
  description = "Name of the initial database"
  value       = var.db_name
}

output "engine" {
  description = "Engine of the created database"
  value       = local.engine
}

output "security_group_id" {
  description = "ID of the database security group"
  value       = aws_security_group.main.id
}

output "subnet_group_name" {
  description = "Name of the DB subnet group"
  value       = aws_db_subnet_group.main.name
}

output "parameter_group_name" {
  description = "Name of the parameter group"
  value       = var.use_aurora ? one(aws_rds_cluster_parameter_group.main[*].name) : one(aws_db_parameter_group.main[*].name)
}

output "master_user_secret_arn" {
  description = "ARN of the secret with the master password, null when the password is passed explicitly"
  value       = one(var.use_aurora ? flatten([for db in aws_rds_cluster.main : db.master_user_secret[*].secret_arn]) : flatten([for db in aws_db_instance.main : db.master_user_secret[*].secret_arn]))
}
