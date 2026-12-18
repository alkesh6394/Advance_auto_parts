aws_region     = "us-east-1"
aws_profile    = "qa-profile"
aws_account_id = "000000000000" # replace with the 12 digit id from aws sts get-caller-identity --profile qa-profile
environment    = "qa"
project_name   = "advance-auto-parts"

vpc_cidr                = "10.1.0.0/16"
public_subnet_cidrs     = ["10.1.1.0/24"]
private_subnet_cidrs    = ["10.1.10.0/24", "10.1.11.0/24", "10.1.12.0/24"]
availability_zones      = ["us-east-1a", "us-east-1b", "us-east-1c"]
single_nat_gateway      = true
enable_flow_logs        = true
flow_log_retention_days = 30
use_cmk                 = false
enable_ssm_endpoints    = false

detailed_monitoring    = false
enable_session_logging = false
enable_backup          = false
backup_copy_region     = "us-west-2"

autoscaling = {
  enabled          = false
  min_size         = 1
  max_size         = 1
  desired_capacity = 1
}

ec2_instances = {
  app = {
    instance_type = "t4g.small"
    ami_id        = ""
    volume_size   = 30
    subnet_index  = 0
  }
}

s3_buckets = {
  data = {
    bucket_name        = "advance-auto-parts-qa-data"
    versioning_enabled = true
    force_destroy      = false
  }
}

rds_clusters = {
  app = {
    cluster_identifier           = "advance-auto-parts-qa-postgres"
    engine_version               = "15.4"
    database_name                = "appdb"
    master_username              = "dbadmin"
    instance_class               = "db.t4g.medium"
    instance_count               = 1
    backup_retention_period      = 14
    preferred_backup_window      = "03:00-04:00"
    preferred_maintenance_window = "sun:04:00-sun:05:00"
    skip_final_snapshot          = false
    final_snapshot_suffix        = "1"
    deletion_protection          = false
    parameter_group_family       = "aurora-postgresql15"
    monitoring_interval          = 0
    performance_insights_enabled = false
    cluster_parameters = [
      { name = "rds.force_ssl", value = "1", apply_method = "pending-reboot" }
    ]
    instance_parameters = [
      { name = "log_min_duration_statement", value = "1000", apply_method = "immediate" }
    ]
  }
}

common_tags = {
  Owner      = "QATeam"
  CostCenter = "QualityAssurance"
}
