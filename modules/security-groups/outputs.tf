output "eks_cluster_security_group_id" {
  description = "Security group ID for EKS cluster"
  value       = aws_security_group.eks_cluster.id
}

output "eks_nodes_security_group_id" {
  description = "Security group ID for EKS nodes"
  value       = aws_security_group.eks_nodes.id
}

output "alb_security_group_id" {
  description = "Security group ID for ALB"
  value       = var.enable_alb_security_group ? aws_security_group.alb[0].id : null
}

output "eks_cluster_security_group_arn" {
  description = "Security group ARN for EKS cluster"
  value       = aws_security_group.eks_cluster.arn
}

output "eks_nodes_security_group_arn" {
  description = "Security group ARN for EKS nodes"
  value       = aws_security_group.eks_nodes.arn
}
