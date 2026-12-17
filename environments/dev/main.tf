module "networking" {
  source = "../../modules/networking"

  environment             = var.environment
  vpc_cidr                = var.vpc_cidr
  public_subnet_cidrs     = var.public_subnet_cidrs
  private_subnet_cidrs    = var.private_subnet_cidrs
  availability_zones      = var.availability_zones
  enable_flow_logs        = var.enable_flow_logs
  flow_log_retention_days = var.flow_log_retention_days
  tags                    = var.common_tags
}

module "ec2" {
  source      = "../../modules/ec2"
  environment = var.environment
  vpc_id      = module.networking.vpc_id
  tags        = var.common_tags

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
  source      = "../../modules/s3"
  environment = var.environment
  tags        = var.common_tags
  buckets     = var.s3_buckets
}

module "rds" {
  for_each = var.rds_clusters
  source   = "../../modules/rds"

  environment         = var.environment
  name                = each.key
  subnet_ids          = module.networking.private_subnet_ids
  vpc_id              = module.networking.vpc_id
  allowed_cidr_blocks = [var.vpc_cidr]
  tags                = var.common_tags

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
  deletion_protection          = each.value.deletion_protection
  parameter_group_family       = each.value.parameter_group_family
  monitoring_interval          = each.value.monitoring_interval
  performance_insights_enabled = each.value.performance_insights_enabled
  cluster_parameters           = each.value.cluster_parameters
  instance_parameters          = each.value.instance_parameters
}
