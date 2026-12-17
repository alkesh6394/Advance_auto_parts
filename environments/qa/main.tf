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
  source        = "../../modules/ec2"
  environment   = var.environment
  instance_type = var.ec2_instance_type
  ami_id        = var.ec2_ami_id
  subnet_id     = module.networking.private_subnet_ids[0]
  vpc_id        = module.networking.vpc_id
  volume_size   = var.ec2_volume_size
  tags          = var.common_tags
}

module "s3" {
  source             = "../../modules/s3"
  environment        = var.environment
  bucket_name        = var.s3_bucket_name
  versioning_enabled = var.s3_versioning_enabled
  force_destroy      = var.s3_force_destroy
  tags               = var.common_tags
}

module "rds" {
  source                       = "../../modules/rds"
  environment                  = var.environment
  cluster_identifier           = var.rds_cluster_identifier
  engine_version               = var.rds_engine_version
  database_name                = var.rds_database_name
  master_username              = var.rds_master_username
  instance_class               = var.rds_instance_class
  instance_count               = var.rds_instance_count
  subnet_ids                   = module.networking.private_subnet_ids
  vpc_id                       = module.networking.vpc_id
  allowed_cidr_blocks          = [var.vpc_cidr]
  backup_retention_period      = var.rds_backup_retention_period
  preferred_backup_window      = var.rds_preferred_backup_window
  preferred_maintenance_window = var.rds_preferred_maintenance_window
  skip_final_snapshot          = var.rds_skip_final_snapshot
  deletion_protection          = var.rds_deletion_protection
  parameter_group_family       = var.rds_parameter_group_family
  monitoring_interval          = var.rds_monitoring_interval
  performance_insights_enabled = var.rds_performance_insights_enabled
  cluster_parameters           = var.rds_cluster_parameters
  instance_parameters          = var.rds_instance_parameters
  tags                         = var.common_tags
}
