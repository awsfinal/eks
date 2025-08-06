output "bastion_instance_id" {
  description = "Bastion EC2 instance ID"
  value       = aws_instance.bastion.id
}

output "bastion_instance_private_ip" {
  description = "Bastion EC2 instance private IP"
  value       = aws_instance.bastion.private_ip
}

output "bastion_instance_public_ip" {
  description = "Bastion EC2 instance public IP"
  value       = aws_instance.bastion.public_ip
}

output "bastion_eip" {
  description = "Bastion Elastic IP (if created)"
  value       = var.create_eip ? aws_eip.bastion[0].public_ip : null
}

output "bastion_security_group_id" {
  description = "Bastion security group ID"
  value       = aws_security_group.bastion.id
}

output "bastion_key_pair_name" {
  description = "Bastion key pair name"
  value       = var.create_key_pair ? aws_key_pair.bastion[0].key_name : var.existing_key_name
}

output "jenkins_alb_dns" {
  description = "Jenkins ALB DNS name (if created)"
  value       = var.create_jenkins_alb ? aws_lb.jenkins_proxy[0].dns_name : null
}

output "jenkins_alb_url" {
  description = "Jenkins ALB URL (if created)"
  value       = var.create_jenkins_alb ? "http://${aws_lb.jenkins_proxy[0].dns_name}" : null
}

output "ssh_command" {
  description = "SSH command to connect to Bastion"
  value       = var.create_eip ? "ssh -i ~/.ssh/${var.create_key_pair ? aws_key_pair.bastion[0].key_name : var.existing_key_name}.pem ec2-user@${aws_eip.bastion[0].public_ip}" : "ssh -i ~/.ssh/${var.create_key_pair ? aws_key_pair.bastion[0].key_name : var.existing_key_name}.pem ec2-user@${aws_instance.bastion.public_ip}"
}

output "jenkins_tunnel_command" {
  description = "SSH tunnel command for Jenkins access"
  value       = var.create_eip ? "ssh -L 8080:localhost:8080 -i ~/.ssh/${var.create_key_pair ? aws_key_pair.bastion[0].key_name : var.existing_key_name}.pem ec2-user@${aws_eip.bastion[0].public_ip}" : "ssh -L 8080:localhost:8080 -i ~/.ssh/${var.create_key_pair ? aws_key_pair.bastion[0].key_name : var.existing_key_name}.pem ec2-user@${aws_instance.bastion.public_ip}"
}
