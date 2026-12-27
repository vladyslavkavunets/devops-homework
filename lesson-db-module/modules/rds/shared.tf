locals {
  aurora_engine = {
    postgres = "aurora-postgresql"
    mysql    = "aurora-mysql"
  }

  default_port = {
    postgres = 5432
    mysql    = 3306
  }

  default_parameters = {
    postgres = {
      max_connections = "100"
      log_statement   = "ddl"
      work_mem        = "4096"
    }
    mysql = {
      max_connections = "100"
      slow_query_log  = "1"
      long_query_time = "2"
    }
  }

  version_parts  = split(".", var.engine_version)
  family_version = var.engine == "postgres" ? local.version_parts[0] : join(".", slice(local.version_parts, 0, min(2, length(local.version_parts))))

  engine                 = var.use_aurora ? local.aurora_engine[var.engine] : var.engine
  parameter_group_family = coalesce(var.parameter_group_family, "${local.engine}${local.family_version}")
  parameters             = merge(local.default_parameters[var.engine], var.parameters)
  port                   = coalesce(var.port, local.default_port[var.engine])
  tags                   = merge({ Name = var.name }, var.tags)
}

resource "aws_db_subnet_group" "main" {
  name       = "${var.name}-subnet-group"
  subnet_ids = var.subnet_ids
  tags       = local.tags
}

resource "aws_security_group" "main" {
  name        = "${var.name}-db-sg"
  description = "Access to the ${var.name} database"
  vpc_id      = var.vpc_id
  tags        = local.tags
}

resource "aws_vpc_security_group_ingress_rule" "cidr" {
  count = length(var.allowed_cidr_blocks)

  security_group_id = aws_security_group.main.id
  cidr_ipv4         = var.allowed_cidr_blocks[count.index]
  from_port         = local.port
  to_port           = local.port
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "security_group" {
  count = length(var.allowed_security_group_ids)

  security_group_id            = aws_security_group.main.id
  referenced_security_group_id = var.allowed_security_group_ids[count.index]
  from_port                    = local.port
  to_port                      = local.port
  ip_protocol                  = "tcp"
}
