# Production Environment Configuration
cluster_name       = "eks-prod-cluster"
kubernetes_version = "1.28"
region            = "ap-northeast-1"

# VPC Configuration
vpc_cidr               = "10.2.0.0/16"
availability_zones     = ["ap-northeast-1a", "ap-northeast-1c", "ap-northeast-1d"]
public_subnet_cidrs    = ["10.2.1.0/24", "10.2.2.0/24", "10.2.3.0/24"]
private_subnet_cidrs   = ["10.2.10.0/24", "10.2.20.0/24", "10.2.30.0/24"]
single_nat_gateway     = false  # High availability: multiple NAT Gateways

# Node Group Configuration
node_instance_types = ["t3.large"]
desired_capacity   = 3
max_capacity      = 10
min_capacity      = 2

# Feature Flags
enable_ebs_csi_driver     = true
enable_alb_security_group = true

# RDS Configuration
postgres_version       = "15.4"
postgres_major_version = "15"
rds_instance_class     = "db.r6g.large"
database_name          = "proddb"
db_username           = "postgres"

# RDS Storage
rds_allocated_storage     = 100
rds_max_allocated_storage = 1000
rds_storage_type         = "gp3"
rds_storage_encrypted    = true

# RDS Backup & Maintenance
rds_backup_retention_period = 30
rds_backup_window          = "03:00-04:00"
rds_maintenance_window     = "sun:04:00-sun:05:00"
rds_final_snapshot_enabled = true
rds_deletion_protection    = true

# RDS Monitoring
rds_monitoring_interval               = 60
rds_performance_insights_enabled     = true
rds_performance_insights_retention_period = 31

# RDS Security & Updates
rds_manage_master_user_password = true
rds_auto_minor_version_upgrade = false

# RDS Read Replica
rds_create_read_replica     = true
rds_replica_instance_class = "db.r6g.large"

# RDS Parameters (optimized for production)
rds_db_parameters = [
  {
    name  = "shared_preload_libraries"
    value = "pg_stat_statements"
  },
  {
    name  = "log_statement"
    value = "none"
  },
  {
    name  = "log_min_duration_statement"
    value = "1000"
  },
  {
    name  = "max_connections"
    value = "200"
  },
  {
    name  = "shared_buffers"
    value = "{DBInstanceClassMemory/4}"
  }
]

# Tags
tags = {
  Environment = "prod"
  Project     = "eks-test"
  Owner       = "terraform"
  CostCenter  = "production"
  Backup      = "required"
}
