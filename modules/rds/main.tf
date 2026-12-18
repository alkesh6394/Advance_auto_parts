data "aws_caller_identity" "current" {}

resource "aws_db_subnet_group" "aurora" {
  name       = "${var.environment}-${var.name}-rds"
  subnet_ids = var.subnet_ids
  tags       = { Name = "${var.environment}-${var.name}-rds" }
}

resource "aws_security_group" "aurora" {
  name_prefix = "${var.environment}-${var.name}-rds-"
  description = "Aurora PostgreSQL from the application security group only."
  vpc_id      = var.vpc_id

  ingress {
    description     = "PostgreSQL from the application instances"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [var.allowed_security_group_id]
  }

  tags = { Name = "${var.environment}-${var.name}-rds-sg" }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_rds_cluster_parameter_group" "aurora" {
  name_prefix = "${var.environment}-${var.name}-cluster-"
  family      = var.parameter_group_family
  description = "${var.environment} ${var.name} Aurora PostgreSQL cluster parameters"

  parameter {
    name         = "log_statement"
    value        = "ddl"
    apply_method = "immediate"
  }

  dynamic "parameter" {
    for_each = var.cluster_parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_db_parameter_group" "aurora" {
  name_prefix = "${var.environment}-${var.name}-instance-"
  family      = var.parameter_group_family
  description = "${var.environment} ${var.name} Aurora PostgreSQL instance parameters"

  dynamic "parameter" {
    for_each = var.instance_parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_iam_role" "enhanced_monitoring" {
  count = var.monitoring_interval > 0 ? 1 : 0

  name_prefix = "${var.environment}-${var.name}-rds-mon-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "monitoring.rds.amazonaws.com" }
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
        }
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "enhanced_monitoring" {
  count = var.monitoring_interval > 0 ? 1 : 0

  role       = aws_iam_role.enhanced_monitoring[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

resource "aws_cloudwatch_log_group" "postgresql" {
  #checkov:skip=CKV_AWS_338:Retention is chosen per environment, not forced to one year

  name              = "/aws/rds/cluster/${var.cluster_identifier}/postgresql"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.kms_key_arn != "" ? var.kms_key_arn : null
}

resource "aws_rds_cluster" "aurora" {
  #checkov:skip=CKV_AWS_139:Deletion protection is off in dev on purpose
  #checkov:skip=CKV2_AWS_27:log_statement is set on the cluster parameter group

  cluster_identifier                  = var.cluster_identifier
  engine                              = "aurora-postgresql"
  engine_version                      = var.engine_version
  database_name                       = var.database_name
  master_username                     = var.master_username
  manage_master_user_password         = true
  iam_database_authentication_enabled = true
  db_subnet_group_name                = aws_db_subnet_group.aurora.name
  db_cluster_parameter_group_name     = aws_rds_cluster_parameter_group.aurora.name
  vpc_security_group_ids              = [aws_security_group.aurora.id]
  backup_retention_period             = var.backup_retention_period
  preferred_backup_window             = var.preferred_backup_window
  preferred_maintenance_window        = var.preferred_maintenance_window
  copy_tags_to_snapshot               = true
  skip_final_snapshot                 = var.skip_final_snapshot
  final_snapshot_identifier           = var.skip_final_snapshot ? null : "${var.cluster_identifier}-final-${var.final_snapshot_suffix}"
  storage_encrypted                   = true
  kms_key_id                          = var.kms_key_arn != "" ? var.kms_key_arn : null
  deletion_protection                 = var.deletion_protection
  enabled_cloudwatch_logs_exports     = ["postgresql"]

  tags = { Name = var.cluster_identifier }

  depends_on = [aws_cloudwatch_log_group.postgresql]

  lifecycle {
    ignore_changes = [engine_version]
  }
}

resource "aws_rds_cluster_instance" "aurora" {
  #checkov:skip=CKV_AWS_353:Performance Insights is off in dev and qa on purpose
  #checkov:skip=CKV_AWS_118:Enhanced Monitoring is off in dev and qa on purpose

  count = var.instance_count

  identifier                      = "${var.cluster_identifier}-${count.index + 1}"
  cluster_identifier              = aws_rds_cluster.aurora.id
  instance_class                  = var.instance_class
  engine                          = aws_rds_cluster.aurora.engine
  engine_version                  = aws_rds_cluster.aurora.engine_version
  db_parameter_group_name         = aws_db_parameter_group.aurora.name
  publicly_accessible             = false
  auto_minor_version_upgrade      = true
  ca_cert_identifier              = "rds-ca-rsa2048-g1"
  performance_insights_enabled    = var.performance_insights_enabled
  performance_insights_kms_key_id = var.performance_insights_enabled && var.kms_key_arn != "" ? var.kms_key_arn : null
  monitoring_interval             = var.monitoring_interval
  monitoring_role_arn             = var.monitoring_interval > 0 ? aws_iam_role.enhanced_monitoring[0].arn : null

  tags = { Name = "${var.cluster_identifier}-${count.index + 1}" }

  lifecycle {
    ignore_changes = [engine_version]
  }
}

resource "aws_iam_role" "backup" {
  count = var.enable_backup ? 1 : 0

  name_prefix = "${var.environment}-${var.name}-backup-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "backup.amazonaws.com" }
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
        }
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "backup" {
  count = var.enable_backup ? 1 : 0

  role       = aws_iam_role.backup[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_backup_vault" "aurora" {
  count = var.enable_backup ? 1 : 0

  name        = "${var.environment}-${var.name}-aurora"
  kms_key_arn = var.kms_key_arn != "" ? var.kms_key_arn : null
}

resource "aws_kms_key" "backup_copy" {
  count    = var.enable_backup && var.backup_copy_region != "" ? 1 : 0
  provider = aws.backup_destination

  description             = "${var.environment} ${var.name} backup copy"
  enable_key_rotation     = true
  deletion_window_in_days = 30

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AccountRoot"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
      Action    = "kms:*"
      Resource  = "*"
    }]
  })
}

resource "aws_backup_vault" "aurora_copy" {
  count    = var.enable_backup && var.backup_copy_region != "" ? 1 : 0
  provider = aws.backup_destination

  name        = "${var.environment}-${var.name}-aurora-copy"
  kms_key_arn = aws_kms_key.backup_copy[0].arn
}

resource "aws_backup_plan" "aurora" {
  count = var.enable_backup ? 1 : 0

  name = "${var.environment}-${var.name}-aurora"

  rule {
    rule_name         = "daily"
    target_vault_name = aws_backup_vault.aurora[0].name
    schedule          = "cron(0 5 * * ? *)"

    lifecycle {
      delete_after = var.backup_retention_period
    }

    dynamic "copy_action" {
      for_each = var.backup_copy_region != "" ? [1] : []
      content {
        destination_vault_arn = aws_backup_vault.aurora_copy[0].arn
        lifecycle {
          delete_after = var.backup_retention_period
        }
      }
    }
  }
}

resource "aws_backup_selection" "aurora" {
  count = var.enable_backup ? 1 : 0

  name         = "${var.environment}-${var.name}-aurora"
  iam_role_arn = aws_iam_role.backup[0].arn
  plan_id      = aws_backup_plan.aurora[0].id
  resources    = [aws_rds_cluster.aurora.arn]
}
