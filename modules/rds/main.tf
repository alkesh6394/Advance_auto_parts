locals {
  needs_monitoring = length([for cluster in var.clusters : cluster if cluster.monitoring_interval > 0]) > 0

  cluster_instances = {
    for item in flatten([
      for name, cluster in var.clusters : [
        for index in range(cluster.instance_count) : {
          key          = "${name}-${index + 1}"
          cluster_name = name
          index        = index
        }
      ]
    ]) : item.key => item
  }
}

resource "aws_db_subnet_group" "aurora" {
  count = length(var.clusters) > 0 ? 1 : 0

  name       = "${var.environment}-rds"
  subnet_ids = var.subnet_ids
  tags       = merge(var.tags, { Name = "${var.environment}-rds" })
}

resource "aws_security_group" "aurora" {
  count = length(var.clusters) > 0 ? 1 : 0

  name_prefix = "${var.environment}-rds-"
  description = "Aurora PostgreSQL. Private subnets only."
  vpc_id      = var.vpc_id

  ingress {
    description = "PostgreSQL from the VPC"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "${var.environment}-rds-sg" })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_rds_cluster_parameter_group" "aurora" {
  for_each = var.clusters

  name        = "${var.environment}-${each.key}-aurora-cluster"
  family      = each.value.parameter_group_family
  description = "${var.environment} ${each.key} Aurora PostgreSQL cluster parameters"

  dynamic "parameter" {
    for_each = each.value.cluster_parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  tags = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_db_parameter_group" "aurora" {
  for_each = var.clusters

  name        = "${var.environment}-${each.key}-aurora-instance"
  family      = each.value.parameter_group_family
  description = "${var.environment} ${each.key} Aurora PostgreSQL instance parameters"

  dynamic "parameter" {
    for_each = each.value.instance_parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  tags = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

data "aws_iam_policy_document" "enhanced_monitoring" {
  count = local.needs_monitoring ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["monitoring.rds.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "enhanced_monitoring" {
  count = local.needs_monitoring ? 1 : 0

  name_prefix        = "${var.environment}-rds-mon-"
  assume_role_policy = data.aws_iam_policy_document.enhanced_monitoring[0].json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "enhanced_monitoring" {
  count = local.needs_monitoring ? 1 : 0

  role       = aws_iam_role.enhanced_monitoring[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

resource "aws_rds_cluster" "aurora" {
  for_each = var.clusters

  cluster_identifier              = each.value.cluster_identifier
  engine                          = "aurora-postgresql"
  engine_version                  = each.value.engine_version
  database_name                   = each.value.database_name
  master_username                 = each.value.master_username
  manage_master_user_password     = true
  db_subnet_group_name            = aws_db_subnet_group.aurora[0].name
  db_cluster_parameter_group_name = aws_rds_cluster_parameter_group.aurora[each.key].name
  vpc_security_group_ids          = [aws_security_group.aurora[0].id]
  backup_retention_period         = each.value.backup_retention_period
  preferred_backup_window         = each.value.preferred_backup_window
  preferred_maintenance_window    = each.value.preferred_maintenance_window
  copy_tags_to_snapshot           = true
  skip_final_snapshot             = each.value.skip_final_snapshot
  final_snapshot_identifier       = each.value.skip_final_snapshot ? null : "${each.value.cluster_identifier}-final"
  storage_encrypted               = true
  deletion_protection             = each.value.deletion_protection
  enabled_cloudwatch_logs_exports = ["postgresql"]

  tags = merge(var.tags, { Name = each.value.cluster_identifier })
}

resource "aws_rds_cluster_instance" "aurora" {
  for_each = local.cluster_instances

  identifier                   = "${var.clusters[each.value.cluster_name].cluster_identifier}-${each.value.index + 1}"
  cluster_identifier           = aws_rds_cluster.aurora[each.value.cluster_name].id
  instance_class               = var.clusters[each.value.cluster_name].instance_class
  engine                       = aws_rds_cluster.aurora[each.value.cluster_name].engine
  engine_version               = aws_rds_cluster.aurora[each.value.cluster_name].engine_version
  db_parameter_group_name      = aws_db_parameter_group.aurora[each.value.cluster_name].name
  publicly_accessible          = false
  performance_insights_enabled = var.clusters[each.value.cluster_name].performance_insights_enabled
  monitoring_interval          = var.clusters[each.value.cluster_name].monitoring_interval
  monitoring_role_arn          = var.clusters[each.value.cluster_name].monitoring_interval > 0 ? aws_iam_role.enhanced_monitoring[0].arn : null

  tags = merge(var.tags, { Name = "${var.clusters[each.value.cluster_name].cluster_identifier}-${each.value.index + 1}" })
}
