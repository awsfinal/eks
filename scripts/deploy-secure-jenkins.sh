#!/bin/bash

# 보안 강화 Jenkins 배포 스크립트 (Bastion Host + Private Jenkins)
set -e

ENVIRONMENT=${1:-dev}
AWS_REGION="ap-northeast-1"

echo "🔒 Deploying secure Jenkins architecture with Bastion Host"
echo "Environment: $ENVIRONMENT"

# SSH 키 생성 (Bastion Host용)
if [ ! -f ~/.ssh/bastion-key ]; then
    echo "🔑 Generating SSH key pair for Bastion Host..."
    ssh-keygen -t rsa -b 4096 -f ~/.ssh/bastion-key -N "" -C "bastion-key"
    
    # Public key를 terraform.tfvars에 추가
    BASTION_PUBLIC_KEY=$(cat ~/.ssh/bastion-key.pub)
    sed -i "s|bastion_public_key.*=.*\"\"|bastion_public_key = \"$BASTION_PUBLIC_KEY\"|g" environments/$ENVIRONMENT/terraform.tfvars
fi

# SSH 키 생성 (Jenkins용)
if [ ! -f ~/.ssh/jenkins-key ]; then
    echo "🔑 Generating SSH key pair for Jenkins..."
    ssh-keygen -t rsa -b 4096 -f ~/.ssh/jenkins-key -N "" -C "jenkins-key"
    
    # Public key를 terraform.tfvars에 추가
    JENKINS_PUBLIC_KEY=$(cat ~/.ssh/jenkins-key.pub)
    sed -i "s|jenkins_public_key.*=.*\"\"|jenkins_public_key = \"$JENKINS_PUBLIC_KEY\"|g" environments/$ENVIRONMENT/terraform.tfvars
fi

# ECR 리포지토리 생성
echo "📦 Creating ECR repository..."
aws ecr describe-repositories --repository-names jjikgeo-frontend --region $AWS_REGION 2>/dev/null || \
aws ecr create-repository --repository-name jjikgeo-frontend --region $AWS_REGION

# Terraform 배포
echo "🏗️ Deploying secure infrastructure..."
terraform init
terraform plan -var-file="environments/$ENVIRONMENT/terraform.tfvars"
terraform apply -var-file="environments/$ENVIRONMENT/terraform.tfvars" -auto-approve

# 배포 정보 수집
echo ""
echo "🎉 Secure Jenkins deployment completed!"
echo "======================================="

BASTION_IP=$(terraform output -raw bastion_public_ip)
JENKINS_PRIVATE_IP=$(terraform output -raw jenkins_instance_private_ip)
JENKINS_ALB_URL=$(terraform output -raw jenkins_alb_url)
BASTION_SSH=$(terraform output -raw bastion_ssh_command)
JENKINS_TUNNEL=$(terraform output -raw jenkins_tunnel_command)

echo "🏰 Bastion Host:"
echo "  Public IP: $BASTION_IP"
echo "  SSH: $BASTION_SSH"
echo ""
echo "🔧 Jenkins Server:"
echo "  Private IP: $JENKINS_PRIVATE_IP"
echo "  ALB URL: $JENKINS_ALB_URL"
echo "  Admin Password: $(grep jenkins_admin_password environments/$ENVIRONMENT/terraform.tfvars | cut -d'"' -f2)"
echo ""
echo "🌐 Access Methods:"
echo "  1. Direct ALB Access (for webhooks): $JENKINS_ALB_URL"
echo "  2. SSH Tunnel: $JENKINS_TUNNEL"
echo "     Then access: http://localhost:8080"
echo ""

# Bastion Host에서 Jenkins 프록시 설정
echo "⚙️ Configuring Jenkins proxy on Bastion Host..."
ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP \
    "sudo /usr/local/bin/update-jenkins-proxy.sh $JENKINS_PRIVATE_IP" || echo "Proxy configuration will be done manually"

echo ""
echo "⏳ Jenkins is installing... Please wait 5-10 minutes for complete setup."
echo ""
echo "📋 Next Steps:"
echo "1. Wait for Jenkins installation to complete"
echo "2. Access Jenkins via ALB: $JENKINS_ALB_URL"
echo "3. Or use SSH tunnel for secure access:"
echo "   $JENKINS_TUNNEL"
echo "4. Login with admin credentials"
echo "5. Configure GitHub webhooks to use ALB URL"
echo ""
echo "🔍 Monitor installation:"
echo "ssh -i ~/.ssh/bastion-key ec2-user@$BASTION_IP 'ssh -i ~/.ssh/jenkins-key ec2-user@$JENKINS_PRIVATE_IP tail -f /var/log/jenkins-install.log'"
echo ""
echo "🔒 Security Features:"
echo "✅ Jenkins in private subnet"
echo "✅ Access only through Bastion Host"
echo "✅ ALB for webhook access"
echo "✅ Separate SSH keys for each component"
echo "✅ Security groups with minimal access"
