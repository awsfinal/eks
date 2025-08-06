#!/bin/bash

# Jenkins EC2 배포 스크립트
set -e

ENVIRONMENT=${1:-dev}
AWS_REGION="ap-northeast-1"

echo "🚀 Deploying Jenkins EC2 server for environment: $ENVIRONMENT"

# SSH 키 생성 (필요한 경우)
if [ ! -f ~/.ssh/jenkins-key ]; then
    echo "🔑 Generating SSH key pair for Jenkins..."
    ssh-keygen -t rsa -b 4096 -f ~/.ssh/jenkins-key -N "" -C "jenkins-key"
    
    # Public key를 terraform.tfvars에 추가
    PUBLIC_KEY=$(cat ~/.ssh/jenkins-key.pub)
    sed -i "s|jenkins_public_key.*=.*\"\"|jenkins_public_key = \"$PUBLIC_KEY\"|g" environments/$ENVIRONMENT/terraform.tfvars
fi

# Terraform 배포
echo "🏗️ Deploying infrastructure with Jenkins..."
terraform init
terraform plan -var-file="environments/$ENVIRONMENT/terraform.tfvars"
terraform apply -var-file="environments/$ENVIRONMENT/terraform.tfvars" -auto-approve

# Jenkins 정보 출력
echo ""
echo "🎉 Jenkins deployment completed!"
echo "================================"

JENKINS_URL=$(terraform output -raw jenkins_url)
JENKINS_IP=$(terraform output -raw jenkins_public_ip)
SSH_COMMAND=$(terraform output -raw jenkins_ssh_command)

echo "🌐 Jenkins URL: $JENKINS_URL"
echo "📍 Public IP: $JENKINS_IP"
echo "🔐 Admin Password: $(grep jenkins_admin_password environments/$ENVIRONMENT/terraform.tfvars | cut -d'"' -f2)"
echo ""
echo "🔗 SSH Access:"
echo "$SSH_COMMAND"
echo ""
echo "⏳ Jenkins is installing... Please wait 5-10 minutes for complete setup."
echo ""
echo "📋 Next Steps:"
echo "1. Wait for Jenkins installation to complete"
echo "2. Access Jenkins web UI: $JENKINS_URL"
echo "3. Login with admin credentials"
echo "4. Configure Jenkins for your CI/CD pipeline"
echo ""
echo "🔍 Check installation status:"
echo "ssh -i ~/.ssh/jenkins-key ec2-user@$JENKINS_IP 'tail -f /var/log/jenkins-install.log'"
echo ""
echo "📊 Monitor Jenkins service:"
echo "ssh -i ~/.ssh/jenkins-key ec2-user@$JENKINS_IP 'sudo systemctl status jenkins'"
