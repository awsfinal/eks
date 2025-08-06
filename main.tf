# VPC Module
module "vpc" {
  source = "./modules/vpc"

  cluster_name           = var.cluster_name
  vpc_cidr              = var.vpc_cidr
  availability_zones    = var.availability_zones
  public_subnet_cidrs   = var.public_subnet_cidrs
  private_subnet_cidrs  = var.private_subnet_cidrs
  single_nat_gateway    = var.single_nat_gateway
  tags                  = var.tags
}

# IAM Module
module "iam" {
  source = "./modules/iam"

  cluster_name          = var.cluster_name
  enable_ebs_csi_driver = var.enable_ebs_csi_driver
  tags                  = var.tags
}

# Security Groups Module
module "security_groups" {
  source = "./modules/security-groups"

  cluster_name              = var.cluster_name
  vpc_id                   = module.vpc.vpc_id
  enable_alb_security_group = var.enable_alb_security_group
  tags                     = var.tags

  depends_on = [module.vpc]
}

# Bastion Host Module
module "bastion" {
  source = "./modules/bastion"

  cluster_name          = var.cluster_name
  vpc_id               = module.vpc.vpc_id
  public_subnet_id     = module.vpc.public_subnet_ids[0]
  public_subnet_ids    = module.vpc.public_subnet_ids
  allowed_cidr_blocks  = var.bastion_allowed_cidr_blocks
  instance_type        = var.bastion_instance_type
  aws_region           = var.region
  create_key_pair      = var.bastion_create_key_pair
  public_key           = var.bastion_public_key
  existing_key_name    = var.bastion_existing_key_name
  create_eip           = var.bastion_create_eip
  create_jenkins_alb   = var.bastion_create_jenkins_alb
  tags                 = var.tags
}

# Jenkins Module
module "jenkins" {
  source = "./modules/jenkins"

  cluster_name              = var.cluster_name
  vpc_id                   = module.vpc.vpc_id
  vpc_cidr                 = var.vpc_cidr
  private_subnet_id        = module.vpc.private_subnet_ids[0]  # Deploy in first private subnet
  bastion_security_group_id = module.bastion.bastion_security_group_id
  instance_type            = var.jenkins_instance_type
  jenkins_admin_password   = var.jenkins_admin_password
  aws_region               = var.region
  create_key_pair          = var.jenkins_create_key_pair
  public_key               = var.jenkins_public_key
  existing_key_name        = var.jenkins_existing_key_name
  create_eip               = false  # No EIP for private instance
  tags                     = var.tags
}
module "rds" {
  source = "./modules/rds"

  cluster_name            = var.cluster_name
  vpc_id                 = module.vpc.vpc_id
  private_subnet_ids     = module.vpc.private_subnet_ids
  allowed_security_groups = [module.security_groups.eks_nodes_security_group_id]

  # Database configuration
  postgres_version       = var.postgres_version
  postgres_major_version = var.postgres_major_version
  instance_class         = var.rds_instance_class
  database_name          = var.database_name
  db_username           = var.db_username

  # Storage configuration
  allocated_storage     = var.rds_allocated_storage
  max_allocated_storage = var.rds_max_allocated_storage
  storage_type         = var.rds_storage_type
  storage_encrypted    = var.rds_storage_encrypted

  # Backup configuration
  backup_retention_period = var.rds_backup_retention_period
  backup_window          = var.rds_backup_window
  maintenance_window     = var.rds_maintenance_window
  final_snapshot_enabled = var.rds_final_snapshot_enabled
  deletion_protection    = var.rds_deletion_protection

  # Monitoring configuration
  monitoring_interval               = var.rds_monitoring_interval
  performance_insights_enabled     = var.rds_performance_insights_enabled
  performance_insights_retention_period = var.rds_performance_insights_retention_period

  # Security configuration
  manage_master_user_password = var.rds_manage_master_user_password
  auto_minor_version_upgrade = var.rds_auto_minor_version_upgrade

  # Read replica configuration
  create_read_replica     = var.rds_create_read_replica
  replica_instance_class = var.rds_replica_instance_class

  # Database parameters
  db_parameters = var.rds_db_parameters

  tags = var.tags

  depends_on = [module.vpc, module.security_groups]
}
