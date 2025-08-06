#!/bin/bash

# Jenkins 배포 스크립트
set -e

ENVIRONMENT=${1:-dev}
AWS_REGION="ap-northeast-1"
CLUSTER_NAME="eks-${ENVIRONMENT}-cluster"

echo "🚀 Deploying Jenkins to EKS cluster: $CLUSTER_NAME"

# kubectl 설정 업데이트
echo "⚙️ Updating kubectl configuration..."
aws eks update-kubeconfig --region $AWS_REGION --name $CLUSTER_NAME

# Jenkins 배포
echo "🔧 Deploying Jenkins..."
kubectl apply -f ../k8s/jenkins-deployment.yaml

# 배포 상태 확인
echo "⏳ Waiting for Jenkins deployment to be ready..."
kubectl rollout status deployment/jenkins -n jenkins --timeout=600s

# Jenkins 서비스 확인
echo "📋 Checking Jenkins service..."
kubectl get svc jenkins-service -n jenkins

# Jenkins 접속 정보
echo "🌐 Getting Jenkins access information..."
JENKINS_URL=$(kubectl get ingress jenkins-ingress -n jenkins -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "ALB creating...")

if [ "$JENKINS_URL" != "ALB creating..." ] && [ -n "$JENKINS_URL" ]; then
    echo "✅ Jenkins deployed successfully!"
    echo "🌐 Access Jenkins at: http://$JENKINS_URL"
else
    echo "⏳ ALB is still being created. Check again in a few minutes:"
    echo "kubectl get ingress jenkins-ingress -n jenkins"
fi

# Jenkins 초기 패스워드 확인
echo ""
echo "🔐 Getting Jenkins initial admin password..."
echo "Wait for the pod to be ready, then run:"
echo "kubectl exec -n jenkins \$(kubectl get pods -n jenkins -l app=jenkins -o jsonpath='{.items[0].metadata.name}') -- cat /var/jenkins_home/secrets/initialAdminPassword"

# Pod 상태 확인
echo ""
echo "📋 Jenkins Pod Status:"
kubectl get pods -n jenkins -l app=jenkins

echo ""
echo "💡 Next steps:"
echo "1. Wait for Jenkins pod to be ready"
echo "2. Get the initial admin password using the command above"
echo "3. Access Jenkins web UI and complete setup"
echo "4. Install required plugins: Docker, Kubernetes, AWS, Git"
echo "5. Configure Jenkins pipeline for your frontend application"
