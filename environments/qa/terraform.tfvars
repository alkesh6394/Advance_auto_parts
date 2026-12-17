aws_region   = "us-east-1"
aws_profile  = "qa-profile"
environment  = "qa"
project_name = "advance-auto-parts"

vpc_cidr                = "10.1.0.0/16"
public_subnet_cidrs     = ["10.1.1.0/24"]
private_subnet_cidrs    = ["10.1.10.0/24", "10.1.11.0/24", "10.1.12.0/24"]
availability_zones      = ["us-east-1a", "us-east-1b", "us-east-1c"]
enable_flow_logs        = true
flow_log_retention_days = 30

ec2_instance_type = "t3.small"
ec2_ami_id        = ""
ec2_volume_size   = 30

s3_bucket_name        = "advance-auto-parts-qa-data"
s3_versioning_enabled = true
s3_force_destroy      = false

rds_cluster_identifier           = "advance-auto-parts-qa-postgres"
rds_engine_version               = "15.4"
rds_database_name                = "appdb"
rds_master_username              = "dbadmin"
rds_instance_class               = "db.t3.medium"
rds_instance_count               = 2
rds_backup_retention_period      = 14
rds_preferred_backup_window      = "03:00-04:00"
rds_preferred_maintenance_window = "sun:04:00-sun:05:00"
rds_skip_final_snapshot          = false
rds_deletion_protection          = false
rds_parameter_group_family       = "aurora-postgresql15"
rds_monitoring_interval          = 60
rds_performance_insights_enabled = true

rds_cluster_parameters = [
  { name = "rds.force_ssl", value = "1", apply_method = "pending-reboot" }
]

rds_instance_parameters = [
  { name = "log_min_duration_statement", value = "1000", apply_method = "immediate" }
]

common_tags = {
  Owner      = "QATeam"
  CostCenter = "QualityAssurance"
}
