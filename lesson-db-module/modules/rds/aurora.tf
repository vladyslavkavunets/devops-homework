locals {
  aurora_replicas = max(var.aurora_replica_count, var.multi_az ? 1 : 0)
}

resource "aws_rds_cluster_parameter_group" "main" {
  count = var.use_aurora ? 1 : 0

  name_prefix = "${var.name}-"
  family      = local.parameter_group_family
  description = "Parameters of the ${var.name} database"
  tags        = local.tags

  dynamic "parameter" {
    for_each = local.parameters

    content {
      name         = parameter.key
      value        = parameter.value
      apply_method = "pending-reboot"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_rds_cluster" "main" {
  count = var.use_aurora ? 1 : 0

  cluster_identifier = var.name
  engine             = local.engine
  engine_version     = var.engine_version

  database_name               = var.db_name
  master_username             = var.master_username
  master_password             = var.master_password
  manage_master_user_password = var.master_password == null ? true : null
  port                        = local.port
  storage_encrypted           = true

  db_subnet_group_name            = aws_db_subnet_group.main.name
  vpc_security_group_ids          = [aws_security_group.main.id]
  db_cluster_parameter_group_name = aws_rds_cluster_parameter_group.main[0].name

  backup_retention_period   = var.backup_retention_period
  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name}-final"
  apply_immediately         = var.apply_immediately

  tags = local.tags
}

resource "aws_rds_cluster_instance" "writer" {
  count = var.use_aurora ? 1 : 0

  identifier           = "${var.name}-writer"
  cluster_identifier   = aws_rds_cluster.main[0].id
  engine               = aws_rds_cluster.main[0].engine
  engine_version       = aws_rds_cluster.main[0].engine_version
  instance_class       = var.instance_class
  db_subnet_group_name = aws_db_subnet_group.main.name
  publicly_accessible  = false
  apply_immediately    = var.apply_immediately

  tags = local.tags
}

resource "aws_rds_cluster_instance" "replica" {
  count = var.use_aurora ? local.aurora_replicas : 0

  identifier           = "${var.name}-replica-${count.index + 1}"
  cluster_identifier   = aws_rds_cluster.main[0].id
  engine               = aws_rds_cluster.main[0].engine
  engine_version       = aws_rds_cluster.main[0].engine_version
  instance_class       = var.instance_class
  db_subnet_group_name = aws_db_subnet_group.main.name
  publicly_accessible  = false
  apply_immediately    = var.apply_immediately

  tags = local.tags

  depends_on = [aws_rds_cluster_instance.writer]
}
