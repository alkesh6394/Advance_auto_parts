aws_region   = "us-east-1"
aws_profile  = "dev-profile"
environment  = "dev"
project_name = "advance-auto-parts"

vpc_cidr                = "10.0.0.0/16"
public_subnet_cidrs     = ["10.0.1.0/24"]
private_subnet_cidrs    = ["10.0.10.0/24", "10.0.11.0/24", "10.0.12.0/24"]
availability_zones      = ["us-east-1a", "us-east-1b", "us-east-1c"]
enable_flow_logs        = true
flow_log_retention_days = 14

# Add another key (worker, logs, reports, ...) to create another one.
ec2_instances = {
  app = {
    instance_type = "t3.micro"
    ami_id        = ""
    volume_size   = 20
    subnet_index  = 0
  }
}

s3_buckets = {
  data = {
    bucket_name        = "advance-auto-parts-dev-data"
    versioning_enabled = true
    force_destroy      = true
  }
}

rds_clusters = {
  app = {
    cluster_identifier           = "advance-auto-parts-dev-postgres"
    engine_version               = "15.4"
    database_name                = "appdb"
    master_username              = "dbadmin"
    instance_class               = "db.t3.medium"
    instance_count               = 1
    backup_retention_period      = 7
    preferred_backup_window      = "03:00-04:00"
    preferred_maintenance_window = "sun:04:00-sun:05:00"
    skip_final_snapshot          = true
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
  Owner      = "DevTeam"
  CostCenter = "Development"
}
