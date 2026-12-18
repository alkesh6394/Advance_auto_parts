module "networking" {
  source = "../../modules/networking"

  environment             = var.environment
  vpc_cidr                = var.vpc_cidr
  public_subnet_cidrs     = var.public_subnet_cidrs
  private_subnet_cidrs    = var.private_subnet_cidrs
  availability_zones      = var.availability_zones
  single_nat_gateway      = var.single_nat_gateway
  enable_flow_logs        = var.enable_flow_logs
  flow_log_retention_days = var.flow_log_retention_days
  use_cmk                 = var.use_cmk
  enable_ssm_endpoints    = var.enable_ssm_endpoints
}

module "ec2" {
  source = "../../modules/ec2"

  environment            = var.environment
  vpc_id                 = module.networking.vpc_id
  vpc_cidr               = var.vpc_cidr
  private_subnet_ids     = module.networking.private_subnet_ids
  detailed_monitoring    = var.detailed_monitoring
  enable_session_logging = var.enable_session_logging
  log_retention_days     = var.session_log_retention_days
  kms_key_arn            = coalesce(module.networking.kms_key_arn, "")
  bucket_arns            = [for arn in module.s3.bucket_arns : arn]
  autoscaling            = var.autoscaling

  instances = {
    for name, cfg in var.ec2_instances : name => {
      name          = name
      instance_type = cfg.instance_type
      ami_id        = cfg.ami_id
      volume_size   = cfg.volume_size
      subnet_id     = module.networking.private_subnet_ids[cfg.subnet_index]
    }
  }
}

module "s3" {
  source = "../../modules/s3"

  kms_key_arn = coalesce(module.networking.kms_key_arn, "")
  buckets = {
    for name, cfg in var.s3_buckets : name => {
      bucket_name        = cfg.bucket_name
      versioning_enabled = cfg.versioning_enabled
      force_destroy      = cfg.force_destroy
    }
  }
}

module "rds" {
  source   = "../../modules/rds"
  for_each = var.rds_clusters

  providers = {
    aws                    = aws
    aws.backup_destination = aws.backup_destination
  }

  environment               = var.environment
  name                      = each.key
  subnet_ids                = module.networking.private_subnet_ids
  vpc_id                    = module.networking.vpc_id
  allowed_security_group_id = module.ec2.security_group_id
  log_retention_days        = var.rds_log_retention_days
  kms_key_arn               = coalesce(module.networking.kms_key_arn, "")
  enable_backup             = var.enable_backup
  backup_copy_region        = var.backup_copy_region

  cluster_identifier           = each.value.cluster_identifier
  engine_version               = each.value.engine_version
  database_name                = each.value.database_name
  master_username              = each.value.master_username
  instance_class               = each.value.instance_class
  instance_count               = each.value.instance_count
  backup_retention_period      = each.value.backup_retention_period
  preferred_backup_window      = each.value.preferred_backup_window
  preferred_maintenance_window = each.value.preferred_maintenance_window
  skip_final_snapshot          = each.value.skip_final_snapshot
  final_snapshot_suffix        = each.value.final_snapshot_suffix
  deletion_protection          = each.value.deletion_protection
  parameter_group_family       = each.value.parameter_group_family
  monitoring_interval          = each.value.monitoring_interval
  performance_insights_enabled = each.value.performance_insights_enabled
  cluster_parameters           = each.value.cluster_parameters
  instance_parameters          = each.value.instance_parameters
}
