output "jenkins_instance_id" {
  description = "Jenkins EC2 instance ID"
  value       = aws_instance.jenkins.id
}

output "jenkins_instance_private_ip" {
  description = "Jenkins EC2 instance private IP"
  value       = aws_instance.jenkins.private_ip
}

output "jenkins_instance_public_ip" {
  description = "Jenkins EC2 instance public IP"
  value       = aws_instance.jenkins.public_ip
}

output "jenkins_eip" {
  description = "Jenkins Elastic IP (if created)"
  value       = var.create_eip ? aws_eip.jenkins[0].public_ip : null
}

output "jenkins_url" {
  description = "Jenkins web UI URL"
  value       = var.create_eip ? "http://${aws_eip.jenkins[0].public_ip}:8080" : "http://${aws_instance.jenkins.public_ip}:8080"
}

output "jenkins_security_group_id" {
  description = "Jenkins security group ID"
  value       = aws_security_group.jenkins.id
}

output "jenkins_iam_role_arn" {
  description = "Jenkins IAM role ARN"
  value       = aws_iam_role.jenkins.arn
}

output "jenkins_key_pair_name" {
  description = "Jenkins key pair name"
  value       = var.create_key_pair ? aws_key_pair.jenkins[0].key_name : var.existing_key_name
}

output "ssh_command" {
  description = "SSH command to connect to Jenkins instance"
  value       = var.create_eip ? "ssh -i ~/.ssh/${var.create_key_pair ? aws_key_pair.jenkins[0].key_name : var.existing_key_name}.pem ec2-user@${aws_eip.jenkins[0].public_ip}" : "ssh -i ~/.ssh/${var.create_key_pair ? aws_key_pair.jenkins[0].key_name : var.existing_key_name}.pem ec2-user@${aws_instance.jenkins.public_ip}"
}
