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
