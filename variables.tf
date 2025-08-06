variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "my-eks-cluster"
}

variable "kubernetes_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.28"
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-1"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
  default     = ["ap-northeast-1a", "ap-northeast-1c"]
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.20.0/24"]
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway for all private subnets (cost optimization)"
  type        = bool
  default     = true
}

variable "node_instance_types" {
  description = "EC2 instance types for EKS nodes"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "desired_capacity" {
  description = "Desired number of nodes"
  type        = number
  default     = 2
}

variable "max_capacity" {
  description = "Maximum number of nodes"
  type        = number
  default     = 4
}

variable "min_capacity" {
  description = "Minimum number of nodes"
  type        = number
  default     = 1
}

variable "enable_ebs_csi_driver" {
  description = "Enable EBS CSI driver IAM role"
  type        = bool
  default     = true
}

variable "enable_alb_security_group" {
  description = "Enable ALB security group"
  type        = bool
  default     = false
}

# Bastion Host Configuration
variable "bastion_enabled" {
  description = "Whether to deploy Bastion Host"
  type        = bool
  default     = true
}

variable "bastion_instance_type" {
  description = "EC2 instance type for Bastion Host"
  type        = string
  default     = "t3.micro"
}

variable "bastion_allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access Bastion Host"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "bastion_create_key_pair" {
  description = "Whether to create a new key pair for Bastion Host"
  type        = bool
  default     = true
}

variable "bastion_public_key" {
  description = "Public key for Bastion Host SSH access"
  type        = string
  default     = ""
}

variable "bastion_existing_key_name" {
  description = "Name of existing key pair for Bastion Host"
  type        = string
  default     = ""
}

variable "bastion_create_eip" {
  description = "Whether to create Elastic IP for Bastion Host"
  type        = bool
  default     = true
}

variable "bastion_create_jenkins_alb" {
  description = "Whether to create ALB for Jenkins proxy"
  type        = bool
  default     = false
}

# Jenkins Configuration
variable "jenkins_enabled" {
  description = "Whether to deploy Jenkins server"
  type        = bool
  default     = true
}

variable "jenkins_instance_type" {
  description = "EC2 instance type for Jenkins"
  type        = string
  default     = "t3.medium"
}

variable "jenkins_admin_password" {
  description = "Initial admin password for Jenkins"
  type        = string
  sensitive   = true
  default     = "admin123!"
}

variable "jenkins_allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access Jenkins"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "jenkins_create_key_pair" {
  description = "Whether to create a new key pair for Jenkins"
  type        = bool
  default     = true
}

variable "jenkins_public_key" {
  description = "Public key for Jenkins SSH access"
  type        = string
  default     = ""
}

variable "jenkins_existing_key_name" {
  description = "Name of existing key pair for Jenkins"
  type        = string
  default     = ""
}

variable "jenkins_create_eip" {
  description = "Whether to create Elastic IP for Jenkins"
  type        = bool
  default     = true
}

# RDS Configuration Variables
variable "postgres_version" {
  description = "PostgreSQL version"
  type        = string
  default     = "15.4"
}

variable "postgres_major_version" {
  description = "PostgreSQL major version for parameter group"
  type        = string
  default     = "15"
}

variable "rds_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "database_name" {
  description = "Name of the database to create"
  type        = string
  default     = "postgres"
}

variable "db_username" {
  description = "Master username for the database"
  type        = string
  default     = "postgres"
}

variable "rds_allocated_storage" {
  description = "Initial allocated storage in GB"
  type        = number
  default     = 20
}

variable "rds_max_allocated_storage" {
  description = "Maximum allocated storage for autoscaling in GB"
  type        = number
  default     = 100
}

variable "rds_storage_type" {
  description = "Storage type (gp2, gp3, io1, io2)"
  type        = string
  default     = "gp3"
}

variable "rds_storage_encrypted" {
  description = "Enable storage encryption"
  type        = bool
  default     = true
}

variable "rds_backup_retention_period" {
  description = "Backup retention period in days"
  type        = number
  default     = 7
}

variable "rds_backup_window" {
  description = "Backup window (UTC)"
  type        = string
  default     = "03:00-04:00"
}

variable "rds_maintenance_window" {
  description = "Maintenance window (UTC)"
  type        = string
  default     = "sun:04:00-sun:05:00"
}

variable "rds_final_snapshot_enabled" {
  description = "Create final snapshot when deleting"
  type        = bool
  default     = true
}

variable "rds_deletion_protection" {
  description = "Enable deletion protection"
  type        = bool
  default     = false
}

variable "rds_monitoring_interval" {
  description = "Enhanced monitoring interval in seconds (0, 1, 5, 10, 15, 30, 60)"
  type        = number
  default     = 0
}

variable "rds_performance_insights_enabled" {
  description = "Enable Performance Insights"
  type        = bool
  default     = false
}

variable "rds_performance_insights_retention_period" {
  description = "Performance Insights retention period in days"
  type        = number
  default     = 7
}

variable "rds_manage_master_user_password" {
  description = "Use AWS managed master user password"
  type        = bool
  default     = false
}

variable "rds_auto_minor_version_upgrade" {
  description = "Enable automatic minor version upgrades"
  type        = bool
  default     = true
}

variable "rds_create_read_replica" {
  description = "Create a read replica"
  type        = bool
  default     = false
}

variable "rds_replica_instance_class" {
  description = "Instance class for read replica (if different from main)"
  type        = string
  default     = ""
}

variable "rds_db_parameters" {
  description = "List of database parameters to apply"
  type = list(object({
    name  = string
    value = string
  }))
  default = [
    {
      name  = "shared_preload_libraries"
      value = "pg_stat_statements"
    },
    {
      name  = "log_statement"
      value = "all"
    },
    {
      name  = "log_min_duration_statement"
      value = "1000"
    }
  ]
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default = {
    Environment = "dev"
    Project     = "eks-test"
  }
}
