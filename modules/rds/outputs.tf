output "db_instance_id" {
  description = "RDS instance ID"
  value       = local.db_instance.id
}

output "db_instance_arn" {
  description = "RDS instance ARN"
  value       = local.db_instance.arn
}

output "db_instance_endpoint" {
  description = "RDS instance endpoint"
  value       = local.db_instance.endpoint
}

output "db_instance_address" {
  description = "RDS instance address"
  value       = local.db_instance.address
}

output "db_instance_port" {
  description = "RDS instance port"
  value       = local.db_instance.port
}

output "db_instance_name" {
  description = "Database name"
  value       = local.db_instance.db_name
}

output "db_instance_username" {
  description = "Database master username"
  value       = local.db_instance.username
  sensitive   = true
}

output "db_instance_engine" {
  description = "Database engine"
  value       = local.db_instance.engine
}

output "db_instance_engine_version" {
  description = "Database engine version"
  value       = local.db_instance.engine_version
}

output "db_instance_class" {
  description = "Database instance class"
  value       = local.db_instance.instance_class
}

output "db_instance_status" {
  description = "Database instance status"
  value       = local.db_instance.status
}

output "db_subnet_group_id" {
  description = "Database subnet group ID"
  value       = aws_db_subnet_group.main.id
}

output "db_subnet_group_arn" {
  description = "Database subnet group ARN"
  value       = aws_db_subnet_group.main.arn
}

output "db_parameter_group_id" {
  description = "Database parameter group ID"
  value       = aws_db_parameter_group.main.id
}

output "db_parameter_group_arn" {
  description = "Database parameter group ARN"
  value       = aws_db_parameter_group.main.arn
}

output "db_security_group_id" {
  description = "Database security group ID"
  value       = aws_security_group.rds.id
}

output "db_security_group_arn" {
  description = "Database security group ARN"
  value       = aws_security_group.rds.arn
}

# Secret Manager outputs (only if not using AWS managed password)
output "db_password_secret_arn" {
  description = "ARN of the secret containing database password"
  value       = var.manage_master_user_password ? null : aws_secretsmanager_secret.db_password[0].arn
}

output "db_password_secret_name" {
  description = "Name of the secret containing database password"
  value       = var.manage_master_user_password ? null : aws_secretsmanager_secret.db_password[0].name
}

# Read replica outputs (only if replica is created)
output "db_replica_id" {
  description = "RDS read replica instance ID"
  value       = var.create_read_replica ? aws_db_instance.read_replica[0].id : null
}

output "db_replica_endpoint" {
  description = "RDS read replica endpoint"
  value       = var.create_read_replica ? aws_db_instance.read_replica[0].endpoint : null
}

output "db_replica_address" {
  description = "RDS read replica address"
  value       = var.create_read_replica ? aws_db_instance.read_replica[0].address : null
}

# Connection information
output "connection_string" {
  description = "PostgreSQL connection string (without password)"
  value       = "postgresql://${local.db_instance.username}@${local.db_instance.endpoint}/${local.db_instance.db_name}"
  sensitive   = true
}

output "jdbc_connection_string" {
  description = "JDBC connection string (without password)"
  value       = "jdbc:postgresql://${local.db_instance.endpoint}:${local.db_instance.port}/${local.db_instance.db_name}"
}

# Monitoring outputs
output "monitoring_role_arn" {
  description = "ARN of the IAM role for RDS monitoring"
  value       = var.monitoring_interval > 0 ? aws_iam_role.rds_monitoring[0].arn : null
}
