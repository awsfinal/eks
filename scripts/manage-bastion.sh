#!/bin/bash

# Bastion Host 관리 스크립트
set -e

ENVIRONMENT=${1:-dev}
ACTION=${2:-info}

# Bastion Host 정보 가져오기
BASTION_IP=$(terraform output -raw bastion_public_ip 2>/dev/null || echo "")
JENKINS_PRIVATE_IP=$(terraform output -raw jenkins_instance_private_ip 2>/dev/null || echo "")

if [ -z "$BASTION_IP" ]; then
    echo "❌ Bastion Host not deployed or terraform output not available"
    exit 1
fi

case "$ACTION" in
    "info")
        echo "📋 Bastion Host Information:"
        echo "============================"
        JENKINS_ALB_URL=$(terraform output -raw jenkins_alb_url)
        BASTION_SSH=$(terraform output -raw bastion_ssh_command)
        JENKINS_TUNNEL=$(terraform output -raw jenkins_tunnel_command)
        
        echo "🏰 Bastion Host:"
        echo "  Public IP: $BASTION_IP"
        echo "  SSH: $BASTION_SSH"
        echo ""
        echo "🔧 Jenkins Access:"
        echo "  ALB URL: $JENKINS_ALB_URL"
        echo "  SSH Tunnel: $JENKINS_TUNNEL"
        echo "  Private IP: $JENKINS_PRIVATE_IP"
        echo ""
        echo "🔐 Admin Password:"
        grep jenkins_admin_password environments/$ENVIRONMENT/terraform.tfvars | cut -d'"' -f2
        ;;
    
    "ssh")
        echo "🔗 Connecting to Bastion Host..."
        ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP
        ;;
    
    "tunnel")
        echo "🌐 Creating SSH tunnel for Jenkins access..."
        echo "Access Jenkins at: http://localhost:8080"
        echo "Press Ctrl+C to close tunnel"
        ssh -L 8080:$JENKINS_PRIVATE_IP:8080 -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP
        ;;
    
    "jenkins-ssh")
        echo "🔗 Connecting to Jenkins through Bastion..."
        ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP \
            "ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_PRIVATE_IP"
        ;;
    
    "jenkins-logs")
        echo "📋 Showing Jenkins logs through Bastion..."
        ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP \
            "ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_PRIVATE_IP 'sudo journalctl -u jenkins -f'"
        ;;
    
    "jenkins-status")
        echo "📊 Checking Jenkins status through Bastion..."
        ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP \
            "ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_PRIVATE_IP 'sudo systemctl status jenkins'"
        ;;
    
    "update-proxy")
        echo "⚙️ Updating Jenkins proxy configuration..."
        ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP \
            "sudo /usr/local/bin/update-jenkins-proxy.sh $JENKINS_PRIVATE_IP"
        echo "✅ Proxy configuration updated"
        ;;
    
    "proxy-status")
        echo "📊 Checking Nginx proxy status..."
        ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP \
            "sudo systemctl status nginx && sudo nginx -t"
        ;;
    
    "copy-key")
        echo "🔑 Copying Jenkins SSH key to Bastion Host..."
        scp -i ~/.ssh/bastion-key ~/.ssh/jenkins-key ec2-user@$BASTION_IP:~/.ssh/
        ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP \
            "chmod 600 ~/.ssh/jenkins-key"
        echo "✅ Jenkins SSH key copied to Bastion Host"
        ;;
    
    "test-connection")
        echo "🔍 Testing connection to Jenkins through Bastion..."
        ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP \
            "curl -s -o /dev/null -w '%{http_code}' http://$JENKINS_PRIVATE_IP:8080/login || echo 'Connection failed'"
        ;;
    
    "backup")
        echo "💾 Creating Jenkins backup through Bastion..."
        BACKUP_DATE=$(date +%Y%m%d_%H%M%S)
        ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP \
            "ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_PRIVATE_IP 'sudo tar -czf /tmp/jenkins_backup_$BACKUP_DATE.tar.gz -C /jenkins-data .'"
        
        # Copy backup to bastion
        ssh -i ~/.ssh/bastion-key -o StrictHostKeyChecking=no ec2-user@$BASTION_IP \
            "scp -i ~/.ssh/jenkins-key ec2-user@$JENKINS_PRIVATE_IP:/tmp/jenkins_backup_$BACKUP_DATE.tar.gz /tmp/"
        
        # Download backup to local
        scp -i ~/.ssh/bastion-key ec2-user@$BASTION_IP:/tmp/jenkins_backup_$BACKUP_DATE.tar.gz ./
        echo "✅ Backup saved as jenkins_backup_$BACKUP_DATE.tar.gz"
        ;;
    
    *)
        echo "Usage: $0 <environment> <action>"
        echo ""
        echo "Actions:"
        echo "  info           - Show connection information"
        echo "  ssh            - SSH into Bastion Host"
        echo "  tunnel         - Create SSH tunnel for Jenkins access"
        echo "  jenkins-ssh    - SSH into Jenkins through Bastion"
        echo "  jenkins-logs   - Show Jenkins logs"
        echo "  jenkins-status - Check Jenkins service status"
        echo "  update-proxy   - Update Jenkins proxy configuration"
        echo "  proxy-status   - Check Nginx proxy status"
        echo "  copy-key       - Copy Jenkins SSH key to Bastion"
        echo "  test-connection - Test connection to Jenkins"
        echo "  backup         - Create Jenkins backup"
        echo ""
        echo "Examples:"
        echo "  $0 dev info"
        echo "  $0 dev tunnel"
        echo "  $0 dev jenkins-ssh"
        exit 1
        ;;
esac
