aws_region     = "us-east-1"
aws_profile    = "prod-profile"
aws_account_id = "000000000000" # replace with the 12 digit id from aws sts get-caller-identity --profile prod-profile
environment    = "prod"
project_name   = "advance-auto-parts"

vpc_cidr                = "10.2.0.0/16"
public_subnet_cidrs     = ["10.2.1.0/24", "10.2.2.0/24", "10.2.3.0/24"]
private_subnet_cidrs    = ["10.2.10.0/24", "10.2.11.0/24", "10.2.12.0/24"]
availability_zones      = ["us-east-1a", "us-east-1b", "us-east-1c"]
single_nat_gateway      = false
enable_flow_logs        = true
flow_log_retention_days = 90
use_cmk                 = true
enable_ssm_endpoints    = true

detailed_monitoring    = true
enable_session_logging = true
enable_backup          = true
backup_copy_region     = "us-west-2"

autoscaling = {
  enabled          = true
  min_size         = 2
  max_size         = 4
  desired_capacity = 2
}

ec2_instances = {
  app = {
    instance_type = "t4g.medium"
    ami_id        = ""
    volume_size   = 50
    subnet_index  = 0
  }
}

s3_buckets = {
  data = {
    bucket_name        = "advance-auto-parts-prod-data"
    versioning_enabled = true
    force_destroy      = false
  }
}

rds_clusters = {
  app = {
    cluster_identifier           = "advance-auto-parts-prod-postgres"
    engine_version               = "15.4"
    database_name                = "appdb"
    master_username              = "dbadmin"
    instance_class               = "db.r7g.large"
    instance_count               = 2
    backup_retention_period      = 30
    preferred_backup_window      = "03:00-04:00"
    preferred_maintenance_window = "sun:04:00-sun:05:00"
    skip_final_snapshot          = false
    final_snapshot_suffix        = "1"
    deletion_protection          = true
    parameter_group_family       = "aurora-postgresql15"
    monitoring_interval          = 60
    performance_insights_enabled = true
    cluster_parameters = [
      { name = "rds.force_ssl", value = "1", apply_method = "pending-reboot" }
    ]
    instance_parameters = [
      { name = "log_min_duration_statement", value = "1000", apply_method = "immediate" }
    ]
  }
}

common_tags = {
  Owner       = "ProdTeam"
  CostCenter  = "Production"
  Criticality = "High"
}
