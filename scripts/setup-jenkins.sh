#!/bin/bash

# Jenkins 초기 설정 스크립트
set -e

ENVIRONMENT=${1:-dev}
AWS_REGION="ap-northeast-1"
CLUSTER_NAME="eks-${ENVIRONMENT}-cluster"

echo "🔧 Setting up Jenkins for EKS cluster: $CLUSTER_NAME"

# kubectl 설정 확인
aws eks update-kubeconfig --region $AWS_REGION --name $CLUSTER_NAME

# Jenkins Pod 이름 가져오기
JENKINS_POD=$(kubectl get pods -n jenkins -l app=jenkins -o jsonpath='{.items[0].metadata.name}')

if [ -z "$JENKINS_POD" ]; then
    echo "❌ Jenkins pod not found. Please deploy Jenkins first."
    exit 1
fi

echo "📋 Jenkins Pod: $JENKINS_POD"

# Jenkins 초기 패스워드 가져오기
echo "🔐 Getting Jenkins initial admin password..."
JENKINS_PASSWORD=$(kubectl exec -n jenkins $JENKINS_POD -- cat /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null || echo "")

if [ -n "$JENKINS_PASSWORD" ]; then
    echo "✅ Jenkins initial admin password: $JENKINS_PASSWORD"
else
    echo "⏳ Jenkins is still starting up. Please wait and try again."
    exit 1
fi

# Jenkins URL 가져오기
JENKINS_URL=$(kubectl get ingress jenkins-ingress -n jenkins -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")

if [ -n "$JENKINS_URL" ]; then
    echo "🌐 Jenkins URL: http://$JENKINS_URL"
else
    echo "⏳ Jenkins ALB is still being created."
    # Service URL로 대체
    kubectl port-forward -n jenkins svc/jenkins-service 8080:80 &
    PORT_FORWARD_PID=$!
    echo "🔗 Temporary access via port-forward: http://localhost:8080"
    echo "💡 Stop port-forward with: kill $PORT_FORWARD_PID"
fi

# AWS 계정 ID 가져오기
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo ""
echo "📋 Jenkins Setup Information:"
echo "================================"
echo "Jenkins URL: http://$JENKINS_URL (or http://localhost:8080 via port-forward)"
echo "Initial Admin Password: $JENKINS_PASSWORD"
echo "AWS Account ID: $AWS_ACCOUNT_ID"
echo "ECR Repository: $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/jjikgeo-frontend"
echo ""
echo "🔧 Manual Setup Steps:"
echo "1. Access Jenkins web UI"
echo "2. Enter the initial admin password"
echo "3. Install suggested plugins + additional plugins:"
echo "   - Docker Pipeline"
echo "   - Kubernetes"
echo "   - AWS Steps"
echo "   - Pipeline: AWS Steps"
echo "   - HTML Publisher"
echo "4. Create admin user"
echo "5. Configure Jenkins:"

# Jenkins 설정 파일 생성
cat > /tmp/jenkins-setup.md << EOF
# Jenkins Configuration Steps

## 1. Global Tool Configuration
- Go to Manage Jenkins > Global Tool Configuration
- Configure Docker (if not auto-detected)
- Configure kubectl (if not auto-detected)

## 2. Manage Credentials
Add the following credentials:

### AWS Credentials (ID: aws-credentials)
- Kind: AWS Credentials
- Access Key ID: [Your AWS Access Key]
- Secret Access Key: [Your AWS Secret Key]

### AWS Account ID (ID: aws-account-id)
- Kind: Secret text
- Secret: $AWS_ACCOUNT_ID

### GitHub Token (ID: github-token) - if using private repo
- Kind: Secret text
- Secret: [Your GitHub Personal Access Token]

## 3. Create Pipeline Job
1. New Item > Pipeline
2. Name: jjikgeo-frontend-pipeline
3. Pipeline Definition: Pipeline script from SCM
4. SCM: Git
5. Repository URL: https://github.com/awsfinal/front.git
6. Script Path: Jenkinsfile

## 4. Configure Webhooks (Optional)
- In GitHub repository settings
- Add webhook: http://$JENKINS_URL/github-webhook/
- Content type: application/json
- Events: Push, Pull requests

## 5. Environment Variables
Add these in Jenkins system configuration:
- AWS_REGION: $AWS_REGION
- CLUSTER_NAME: $CLUSTER_NAME
- ECR_REPOSITORY: jjikgeo-frontend
EOF

echo "📄 Detailed setup guide saved to: /tmp/jenkins-setup.md"
cat /tmp/jenkins-setup.md

echo ""
echo "🚀 Next Steps:"
echo "1. Complete Jenkins web setup using the information above"
echo "2. Configure credentials and pipeline"
echo "3. Run your first build!"
echo ""
echo "💡 Useful Commands:"
echo "kubectl logs -n jenkins $JENKINS_POD -f  # View Jenkins logs"
echo "kubectl get pods -n jenkins              # Check Jenkins pod status"
echo "kubectl get ingress -n jenkins           # Check Jenkins ingress"
