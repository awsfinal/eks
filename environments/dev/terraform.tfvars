# Development Environment Configuration
cluster_name       = "eks-dev-cluster"
kubernetes_version = "1.28"
region            = "ap-northeast-1"

# VPC Configuration
vpc_cidr               = "10.0.0.0/16"
availability_zones     = ["ap-northeast-1a", "ap-northeast-1c", "ap-northeast-1d"]
public_subnet_cidrs    = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
private_subnet_cidrs   = ["10.0.10.0/24", "10.0.20.0/24", "10.0.30.0/24"]
single_nat_gateway     = true  # Cost optimization: single NAT Gateway

# Node Group Configuration
node_instance_types = ["t3.small"]
desired_capacity   = 1
max_capacity      = 2
min_capacity      = 1

# Feature Flags
enable_ebs_csi_driver     = true
enable_alb_security_group = false

# Bastion Host Configuration
bastion_enabled             = true
bastion_instance_type       = "t3.micro"
bastion_allowed_cidr_blocks = ["0.0.0.0/0"]  # Restrict this to your IP in production
bastion_create_key_pair     = true
bastion_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDNEEzwMKHMhTH8Yr0ZrgwNFkBBp8yBcTRI6qNuHVjPloTjvexDXmy2ANIpmJjfu7lcYPe7Mjq/U102VoGwCCUUmC9Gqp7wo2lFvpI5OzZfws0+xmKO6pDTT0z2Wdu9PJo9w4MK+kDnY5bo3gNzTuKDUZyGe2nXqFSIMBQC6gyWm+UCJdcSzY58PrSqzmoJXScny3HAzKBgyLa1kPuatMVm3CMge/MEp6sccOMi5nYpu45Qmt2IxKXCkup65j56R9TFj1eYeNwLPjO4vBdpM4NaFsEPLTn4OKnUicrwdmLwM1ZhQu4Btl5yr93R2sUMtE15u+WHoa8nLPJuAnBHlgwsdNk8eZTEtmVqhVM0BHfw4lJ/BCJGvdQhirdBmYykQ+Gv9p8j6uWGS7SLzMmYyvPf/Ur6kTWVTRrx22ajevaG9W4UlTRr4X2XuKTLmhEwLHzogfbyY1J7e1SjCVPNZsdzh+yFU/5s6acm8tb4fgU53mpcvFBAm8QqUb9Nq7PNMdU0Y0BgFOIAHWX6kCu4rW8Rgzfcx/NlpDv0kM05algXfWJOjhcYchQVrlh2801EKS4y432xFLfDkpmWGFqimXkt+AuE1dtjZCKYHHmWV9jMo+tscDUsjfEweLclewsXd+fz/Sak0A3rSIynEYRbNOVaK/yyrqEXteoZGaME1l8ItQ== bastion-key"  # Add your public key here
bastion_create_eip          = true
bastion_create_jenkins_alb  = true  # Enable ALB for webhook access

# Jenkins Configuration
jenkins_enabled            = true
jenkins_instance_type      = "t3.medium"
jenkins_admin_password     = "DevJenkins2024!"
jenkins_allowed_cidr_blocks = ["0.0.0.0/0"]  # Restrict this in production
jenkins_create_key_pair    = true
jenkins_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCfqOKRnXwyHF8oNd7bXF+F0Q+wMilWseRPtAajdi24E063ffu5gWOoCLRbB4idVIwlY1skzUUfi1gO3JWsqr9o15N4jaI54bYoNZQlzzm2m8Y9B2TKQYxzkh+FWDNrqi72+6kzeiIJ+RkXxABCADBISO6QlD3X20GY2QEsT6wdt3UjIdGVdlLfXbARcCGmleIbXBNnWgQxaAXo+P8bkp/NRXYiw25CZSpjkCUzOTAuSVRHBI0hAc9Fvx12kYsyOH6BdzGZsEd75qIOZmNOKmPRpMASa8dzMHK1XEJGvGQPguL2i0T8o995Z/9cxIBMeaiV36PHZvBubcpntrRl72PNjx43i3IzGiD3Y5RApTHbOiDDxqHi/Vj+w4bveognY1u2XzQUY5banLWguE5ngF+B+rEuHzBgKsB+C+B2vIea0iYjFpcp5xel4Z3WDYCHbO2j2a7I4yDfTCiYrPfGWFs0hvKYscUBhJI7Ni1bS/76Mqf/W6QiNkirHv3q76zKdZrYtgEeVn+tgVmbEY7U426F6qNnnXuZr2fwSOJqPegRrhvk74231X022iyiOuSm3S5FU6Z4SHopDbBT+oHK8QTFsCso533wZ8NcOvOUoFMU+zO/cQ5OAvDmWnqYxBNCfWRL54iZwnqIBKXaPpM4OGFPq30vBOcFIEHymU8w7P0+tQ== jenkins-key"  # Add your public key here
jenkins_create_eip         = true

# RDS Configuration
postgres_version       = "15.7"
postgres_major_version = "15"
rds_instance_class     = "db.t3.micro"
database_name          = "devdb"
db_username           = "postgres"

# RDS Storage
rds_allocated_storage     = 20
rds_max_allocated_storage = 50
rds_storage_type         = "gp3"
rds_storage_encrypted    = true

# RDS Backup & Maintenance
rds_backup_retention_period = 3
rds_backup_window          = "03:00-04:00"
rds_maintenance_window     = "sun:04:00-sun:05:00"
rds_final_snapshot_enabled = false
rds_deletion_protection    = false

# RDS Monitoring
rds_monitoring_interval               = 0
rds_performance_insights_enabled     = false
rds_performance_insights_retention_period = 7

# RDS Security & Updates
rds_manage_master_user_password = false
rds_auto_minor_version_upgrade = true

# RDS Read Replica
rds_create_read_replica     = false
rds_replica_instance_class = ""

# RDS Parameters (optimized for development)
rds_db_parameters = [
  {
    name  = "shared_preload_libraries"
    value = "pg_stat_statements"
  },
  {
    name  = "log_statement"
    value = "ddl"
  },
  {
    name  = "log_min_duration_statement"
    value = "5000"
  }
]

# Tags
tags = {
  Environment = "dev"
  Project     = "eks-test"
  Owner       = "terraform"
  CostCenter  = "development"
}
