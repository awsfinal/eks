#!/bin/bash

# Jenkins 관리 스크립트
set -e

ENVIRONMENT=${1:-dev}
ACTION=${2:-status}

# Jenkins 정보 가져오기
JENKINS_IP=$(terraform output -raw jenkins_public_ip 2>/dev/null || echo "")

if [ -z "$JENKINS_IP" ]; then
    echo "❌ Jenkins not deployed or terraform output not available"
    exit 1
fi

case "$ACTION" in
    "status")
        echo "📊 Checking Jenkins status..."
        ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_IP 'sudo systemctl status jenkins'
        ;;
    
    "logs")
        echo "📋 Showing Jenkins logs..."
        ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_IP 'sudo journalctl -u jenkins -f'
        ;;
    
    "install-log")
        echo "📋 Showing installation log..."
        ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_IP 'tail -f /var/log/jenkins-install.log'
        ;;
    
    "restart")
        echo "🔄 Restarting Jenkins..."
        ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_IP 'sudo systemctl restart jenkins'
        echo "✅ Jenkins restarted"
        ;;
    
    "stop")
        echo "🛑 Stopping Jenkins..."
        ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_IP 'sudo systemctl stop jenkins'
        echo "✅ Jenkins stopped"
        ;;
    
    "start")
        echo "🚀 Starting Jenkins..."
        ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_IP 'sudo systemctl start jenkins'
        echo "✅ Jenkins started"
        ;;
    
    "backup")
        echo "💾 Creating Jenkins backup..."
        BACKUP_DATE=$(date +%Y%m%d_%H%M%S)
        ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_IP "sudo tar -czf /tmp/jenkins_backup_$BACKUP_DATE.tar.gz -C /jenkins-data ."
        scp -i ~/.ssh/jenkins-key ec2-user@$JENKINS_IP:/tmp/jenkins_backup_$BACKUP_DATE.tar.gz ./jenkins_backup_$BACKUP_DATE.tar.gz
        echo "✅ Backup saved as jenkins_backup_$BACKUP_DATE.tar.gz"
        ;;
    
    "info")
        echo "📋 Jenkins Information:"
        echo "======================"
        JENKINS_URL=$(terraform output -raw jenkins_url)
        echo "URL: $JENKINS_URL"
        echo "IP: $JENKINS_IP"
        echo "SSH: ssh -i ~/.ssh/jenkins-key ec2-user@$JENKINS_IP"
        echo ""
        echo "🔐 Admin Password:"
        grep jenkins_admin_password environments/$ENVIRONMENT/terraform.tfvars | cut -d'"' -f2
        ;;
    
    "ssh")
        echo "🔗 Connecting to Jenkins server..."
        ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_IP
        ;;
    
    "update")
        echo "🔄 Updating Jenkins and system packages..."
        ssh -i ~/.ssh/jenkins-key -o StrictHostKeyChecking=no ec2-user@$JENKINS_IP '
            sudo yum update -y
            sudo systemctl restart jenkins
        '
        echo "✅ Update completed"
        ;;
    
    *)
        echo "Usage: $0 <environment> <action>"
        echo ""
        echo "Actions:"
        echo "  status      - Check Jenkins service status"
        echo "  logs        - Show Jenkins logs (real-time)"
        echo "  install-log - Show installation log"
        echo "  restart     - Restart Jenkins service"
        echo "  stop        - Stop Jenkins service"
        echo "  start       - Start Jenkins service"
        echo "  backup      - Create Jenkins backup"
        echo "  info        - Show Jenkins connection info"
        echo "  ssh         - SSH into Jenkins server"
        echo "  update      - Update system packages and restart Jenkins"
        echo ""
        echo "Examples:"
        echo "  $0 dev status"
        echo "  $0 dev logs"
        echo "  $0 dev backup"
        exit 1
        ;;
esac
