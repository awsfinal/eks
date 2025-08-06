#!/bin/bash

# Jenkins EC2 Instance Setup Script
set -e

# Variables
JENKINS_HOME="/var/lib/jenkins"
JENKINS_USER="jenkins"
ADMIN_PASSWORD="${jenkins_admin_password}"
CLUSTER_NAME="${cluster_name}"
AWS_REGION="${aws_region}"

# Update system
yum update -y

# Install required packages
yum install -y wget curl git unzip

# Install Java 11 (required for Jenkins)
yum install -y java-11-amazon-corretto-headless

# Install Docker
yum install -y docker
systemctl start docker
systemctl enable docker
usermod -a -G docker ec2-user

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Install AWS CLI v2
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
./aws/install
rm -rf aws awscliv2.zip

# Install kubectl
curl -o kubectl https://s3.us-west-2.amazonaws.com/amazon-eks/1.28.3/2023-11-14/bin/linux/amd64/kubectl
chmod +x ./kubectl
mv ./kubectl /usr/local/bin/kubectl

# Install eksctl
curl --silent --location "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_$(uname -s)_amd64.tar.gz" | tar xz -C /tmp
mv /tmp/eksctl /usr/local/bin

# Install Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Install Terraform
yum install -y yum-utils
yum-config-manager --add-repo https://rpm.releases.hashicorp.com/AmazonLinux/hashicorp.repo
yum -y install terraform

# Setup additional EBS volume for Jenkins data
if [ -b /dev/xvdf ]; then
    # Format and mount the additional volume
    mkfs -t xfs /dev/xvdf
    mkdir -p /jenkins-data
    mount /dev/xvdf /jenkins-data
    
    # Add to fstab for persistent mounting
    echo '/dev/xvdf /jenkins-data xfs defaults,nofail 0 2' >> /etc/fstab
    
    # Set permissions
    chown -R 1000:1000 /jenkins-data
fi

# Add Jenkins repository
wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key

# Install Jenkins
yum install -y jenkins

# Configure Jenkins
systemctl daemon-reload

# Move Jenkins home to additional volume if available
if [ -d /jenkins-data ]; then
    systemctl stop jenkins
    
    # Copy existing Jenkins data if any
    if [ -d $JENKINS_HOME ]; then
        cp -r $JENKINS_HOME/* /jenkins-data/ 2>/dev/null || true
    fi
    
    # Update Jenkins home directory
    sed -i 's|JENKINS_HOME="/var/lib/jenkins"|JENKINS_HOME="/jenkins-data"|g' /etc/sysconfig/jenkins
    
    # Create symlink for compatibility
    rm -rf $JENKINS_HOME
    ln -s /jenkins-data $JENKINS_HOME
    
    JENKINS_HOME="/jenkins-data"
fi

# Set Jenkins to start on boot and start it
systemctl enable jenkins
systemctl start jenkins

# Wait for Jenkins to start
echo "Waiting for Jenkins to start..."
sleep 60

# Add jenkins user to docker group
usermod -a -G docker jenkins

# Configure Jenkins initial setup
mkdir -p $JENKINS_HOME/init.groovy.d

# Create initial admin user setup script
cat > $JENKINS_HOME/init.groovy.d/basic-security.groovy << 'EOF'
#!groovy

import jenkins.model.*
import hudson.security.*
import jenkins.security.s2m.AdminWhitelistRule

def instance = Jenkins.getInstance()

def hudsonRealm = new HudsonPrivateSecurityRealm(false)
hudsonRealm.createAccount("admin", "ADMIN_PASSWORD_PLACEHOLDER")
instance.setSecurityRealm(hudsonRealm)

def strategy = new FullControlOnceLoggedInAuthorizationStrategy()
strategy.setAllowAnonymousRead(false)
instance.setAuthorizationStrategy(strategy)

instance.save()

Jenkins.instance.getInjector().getInstance(AdminWhitelistRule.class).setMasterKillSwitch(false)
EOF

# Replace placeholder with actual password
sed -i "s/ADMIN_PASSWORD_PLACEHOLDER/$ADMIN_PASSWORD/g" $JENKINS_HOME/init.groovy.d/basic-security.groovy

# Install Jenkins plugins
cat > $JENKINS_HOME/plugins.txt << 'EOF'
ant:latest
antisamy-markup-formatter:latest
build-timeout:latest
credentials-binding:latest
timestamper:latest
ws-cleanup:latest
github-branch-source:latest
pipeline-github-lib:latest
pipeline-stage-view:latest
git:latest
github:latest
github-api:latest
docker-workflow:latest
docker-commons:latest
docker-build-step:latest
kubernetes:latest
kubernetes-credentials:latest
aws-credentials:latest
pipeline-aws:latest
htmlpublisher:latest
workflow-aggregator:latest
pipeline-stage-view:latest
blueocean:latest
slack:latest
terraform:latest
EOF

# Create plugin installation script
cat > /tmp/install-plugins.sh << 'SCRIPT_EOF'
#!/bin/bash
JENKINS_HOME="/jenkins-data"
PLUGIN_DIR="$JENKINS_HOME/plugins"
mkdir -p $PLUGIN_DIR

while IFS= read -r plugin_line; do
    if [ ! -z "$plugin_line" ] && [[ ! "$plugin_line" =~ ^#.* ]]; then
        plugin_name=$(echo $plugin_line | cut -d':' -f1)
        echo "Installing plugin: $plugin_name"
        wget -q -O "$PLUGIN_DIR/$plugin_name.hpi" "https://updates.jenkins.io/latest/$plugin_name.hpi" || true
    fi
done < $JENKINS_HOME/plugins.txt

chown -R jenkins:jenkins $PLUGIN_DIR
SCRIPT_EOF

chmod +x /tmp/install-plugins.sh
/tmp/install-plugins.sh

# Configure AWS CLI for jenkins user
sudo -u jenkins aws configure set region $AWS_REGION
sudo -u jenkins aws configure set output json

# Update kubeconfig for EKS access
sudo -u jenkins aws eks update-kubeconfig --region $AWS_REGION --name $CLUSTER_NAME || true

# Set proper ownership
chown -R jenkins:jenkins $JENKINS_HOME

# Restart Jenkins to apply all changes
systemctl restart jenkins

# Configure firewall (if needed)
# firewall-cmd --permanent --add-port=8080/tcp
# firewall-cmd --reload

# Create status file
echo "Jenkins installation completed at $(date)" > /tmp/jenkins-install-complete

# Log installation completion
echo "Jenkins installation completed successfully!" >> /var/log/jenkins-install.log
echo "Jenkins URL: http://$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4):8080" >> /var/log/jenkins-install.log
echo "Admin Password: $ADMIN_PASSWORD" >> /var/log/jenkins-install.log
