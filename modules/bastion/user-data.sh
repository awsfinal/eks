#!/bin/bash

# Bastion Host Setup Script
set -e

# Variables
CLUSTER_NAME="${cluster_name}"
AWS_REGION="${aws_region}"

# Update system
yum update -y

# Install required packages
yum install -y wget curl git unzip nginx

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

# Configure AWS CLI
aws configure set region $AWS_REGION
aws configure set output json

# Setup Nginx as reverse proxy for Jenkins
cat > /etc/nginx/nginx.conf << 'EOF'
user nginx;
worker_processes auto;
error_log /var/log/nginx/error.log;
pid /run/nginx.pid;

events {
    worker_connections 1024;
}

http {
    log_format  main  '$remote_addr - $remote_user [$time_local] "$request" '
                      '$status $body_bytes_sent "$http_referer" '
                      '"$http_user_agent" "$http_x_forwarded_for"';

    access_log  /var/log/nginx/access.log  main;

    sendfile            on;
    tcp_nopush          on;
    tcp_nodelay         on;
    keepalive_timeout   65;
    types_hash_max_size 2048;

    include             /etc/nginx/mime.types;
    default_type        application/octet-stream;

    # Jenkins Proxy Configuration
    upstream jenkins {
        server JENKINS_PRIVATE_IP:8080;
    }

    server {
        listen       8080 default_server;
        listen       [::]:8080 default_server;
        server_name  _;

        # Jenkins reverse proxy
        location / {
            proxy_pass http://jenkins;
            proxy_set_header Host $host:$server_port;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_redirect http://jenkins $scheme://$host:$server_port;
            
            # WebSocket support for Jenkins
            proxy_http_version 1.1;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            
            # Increase timeouts
            proxy_connect_timeout       300;
            proxy_send_timeout          300;
            proxy_read_timeout          300;
            send_timeout                300;
        }
    }

    # Default server for port 80
    server {
        listen       80 default_server;
        listen       [::]:80 default_server;
        server_name  _;
        root         /usr/share/nginx/html;

        location / {
            return 301 http://$host:8080$request_uri;
        }

        error_page   404              /404.html;
        location = /404.html {
        }

        error_page   500 502 503 504  /50x.html;
        location = /50x.html {
        }
    }
}
EOF

# Create startup script to update Jenkins IP
cat > /usr/local/bin/update-jenkins-proxy.sh << 'EOF'
#!/bin/bash

# Get Jenkins private IP from AWS CLI or parameter
JENKINS_IP=$1

if [ -z "$JENKINS_IP" ]; then
    echo "Usage: $0 <jenkins-private-ip>"
    exit 1
fi

# Update nginx configuration
sed -i "s/JENKINS_PRIVATE_IP/$JENKINS_IP/g" /etc/nginx/nginx.conf

# Test and reload nginx
nginx -t && systemctl reload nginx

echo "Jenkins proxy updated to: $JENKINS_IP"
EOF

chmod +x /usr/local/bin/update-jenkins-proxy.sh

# Enable and start nginx
systemctl enable nginx
systemctl start nginx

# Create welcome page
cat > /usr/share/nginx/html/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Bastion Host - Jenkins Proxy</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        .container { max-width: 800px; margin: 0 auto; }
        .header { background: #f4f4f4; padding: 20px; border-radius: 5px; }
        .info { margin: 20px 0; padding: 15px; background: #e8f4f8; border-radius: 5px; }
        .command { background: #f0f0f0; padding: 10px; font-family: monospace; border-radius: 3px; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🏰 Bastion Host</h1>
            <p>Secure gateway to Jenkins and EKS cluster</p>
        </div>
        
        <div class="info">
            <h2>📋 Access Information</h2>
            <p><strong>Jenkins:</strong> <a href=":8080">Port 8080</a> (Proxy to private Jenkins)</p>
            <p><strong>SSH:</strong> Use your private key to connect</p>
        </div>
        
        <div class="info">
            <h2>🔧 Setup Instructions</h2>
            <p>1. Configure Jenkins private IP:</p>
            <div class="command">sudo /usr/local/bin/update-jenkins-proxy.sh &lt;jenkins-private-ip&gt;</div>
            
            <p>2. SSH tunnel for secure access:</p>
            <div class="command">ssh -L 8080:localhost:8080 -i ~/.ssh/bastion-key ec2-user@&lt;bastion-ip&gt;</div>
        </div>
    </div>
</body>
</html>
EOF

# Create status file
echo "Bastion host setup completed at $(date)" > /tmp/bastion-setup-complete

# Log completion
echo "Bastion host setup completed successfully!" >> /var/log/bastion-setup.log
