# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnets" {
  description = "Private subnet details"
  value       = module.vpc.private_subnets
}

output "public_subnets" {
  description = "Public subnet details"
  value       = module.vpc.public_subnets
}

# IAM Outputs
output "eks_cluster_role_arn" {
  description = "ARN of the EKS cluster IAM role"
  value       = module.iam.eks_cluster_role_arn
}

output "eks_node_group_role_arn" {
  description = "ARN of the EKS node group IAM role"
  value       = module.iam.eks_node_group_role_arn
}

output "ebs_csi_driver_role_arn" {
  description = "ARN of the EBS CSI driver IAM role"
  value       = module.iam.ebs_csi_driver_role_arn
}

# Security Group Outputs
output "eks_cluster_security_group_id" {
  description = "Security group ID for EKS cluster"
  value       = module.security_groups.eks_cluster_security_group_id
}

output "eks_nodes_security_group_id" {
  description = "Security group ID for EKS nodes"
  value       = module.security_groups.eks_nodes_security_group_id
}

output "alb_security_group_id" {
  description = "Security group ID for ALB"
  value       = module.security_groups.alb_security_group_id
}

# Bastion Host Outputs
output "bastion_instance_id" {
  description = "Bastion Host EC2 instance ID"
  value       = var.bastion_enabled ? module.bastion.bastion_instance_id : null
}

output "bastion_public_ip" {
  description = "Bastion Host public IP address"
  value       = var.bastion_enabled ? module.bastion.bastion_eip : null
}

output "bastion_ssh_command" {
  description = "SSH command to connect to Bastion Host"
  value       = var.bastion_enabled ? module.bastion.ssh_command : null
}

output "jenkins_tunnel_command" {
  description = "SSH tunnel command for Jenkins access"
  value       = var.bastion_enabled ? module.bastion.jenkins_tunnel_command : null
}

output "jenkins_alb_url" {
  description = "Jenkins ALB URL (if enabled)"
  value       = var.bastion_enabled ? module.bastion.jenkins_alb_url : null
}

# Jenkins Outputs
output "jenkins_instance_id" {
  description = "Jenkins EC2 instance ID"
  value       = var.jenkins_enabled ? module.jenkins.jenkins_instance_id : null
}

output "jenkins_url" {
  description = "Jenkins web UI URL"
  value       = var.jenkins_enabled ? module.jenkins.jenkins_url : null
}

output "jenkins_public_ip" {
  description = "Jenkins public IP address"
  value       = var.jenkins_enabled ? module.jenkins.jenkins_eip : null
}

output "jenkins_private_ip" {
  description = "Jenkins private IP address"
  value       = var.jenkins_enabled ? module.jenkins.jenkins_instance_private_ip : null
}

output "jenkins_ssh_command" {
  description = "SSH command to connect to Jenkins"
  value       = var.jenkins_enabled ? module.jenkins.ssh_command : null
}

# RDS Outputs
output "rds_instance_id" {
  description = "RDS instance ID"
  value       = module.rds.db_instance_id
}

output "rds_instance_arn" {
  description = "RDS instance ARN"
  value       = module.rds.db_instance_arn
}

output "rds_instance_endpoint" {
  description = "RDS instance endpoint"
  value       = module.rds.db_instance_endpoint
}

output "rds_instance_address" {
  description = "RDS instance address"
  value       = module.rds.db_instance_address
}

output "rds_instance_port" {
  description = "RDS instance port"
  value       = module.rds.db_instance_port
}

output "rds_database_name" {
  description = "Database name"
  value       = module.rds.db_instance_name
}

output "rds_database_username" {
  description = "Database master username"
  value       = module.rds.db_instance_username
  sensitive   = true
}

output "rds_security_group_id" {
  description = "Database security group ID"
  value       = module.rds.db_security_group_id
}

output "rds_subnet_group_id" {
  description = "Database subnet group ID"
  value       = module.rds.db_subnet_group_id
}

output "rds_parameter_group_id" {
  description = "Database parameter group ID"
  value       = module.rds.db_parameter_group_id
}

output "rds_password_secret_arn" {
  description = "ARN of the secret containing database password"
  value       = module.rds.db_password_secret_arn
}

output "rds_password_secret_name" {
  description = "Name of the secret containing database password"
  value       = module.rds.db_password_secret_name
}

output "rds_connection_string" {
  description = "PostgreSQL connection string (without password)"
  value       = module.rds.connection_string
  sensitive   = true
}

output "rds_jdbc_connection_string" {
  description = "JDBC connection string (without password)"
  value       = module.rds.jdbc_connection_string
}

# Read Replica Outputs (if enabled)
output "rds_replica_id" {
  description = "RDS read replica instance ID"
  value       = module.rds.db_replica_id
}

output "rds_replica_endpoint" {
  description = "RDS read replica endpoint"
  value       = module.rds.db_replica_endpoint
}

# General Outputs
output "region" {
  description = "AWS region"
  value       = var.region
}

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = var.cluster_name
}
