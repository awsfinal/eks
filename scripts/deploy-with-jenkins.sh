#!/bin/bash

# Jenkins + Frontend 통합 배포 스크립트
set -e

ENVIRONMENT=${1:-dev}
AWS_REGION="ap-northeast-1"
CLUSTER_NAME="eks-${ENVIRONMENT}-cluster"

echo "🚀 Deploying complete CI/CD pipeline with Jenkins"
echo "Environment: $ENVIRONMENT"
echo "Cluster: $CLUSTER_NAME"

# 1. EKS 클러스터 확인
echo "🔍 Checking EKS cluster..."
aws eks describe-cluster --name $CLUSTER_NAME --region $AWS_REGION > /dev/null 2>&1 || {
    echo "❌ EKS cluster not found. Please deploy infrastructure first:"
    echo "./scripts/deploy.sh $ENVIRONMENT"
    exit 1
}

# kubectl 설정
aws eks update-kubeconfig --region $AWS_REGION --name $CLUSTER_NAME

# 2. ECR 리포지토리 생성
echo "📦 Creating ECR repository..."
aws ecr describe-repositories --repository-names jjikgeo-frontend --region $AWS_REGION 2>/dev/null || \
aws ecr create-repository --repository-name jjikgeo-frontend --region $AWS_REGION

# 3. Jenkins 배포
echo "🔧 Deploying Jenkins..."
kubectl apply -f ../k8s/jenkins-plugins.yaml
kubectl apply -f ../k8s/jenkins-deployment.yaml

# 4. Jenkins 준비 대기
echo "⏳ Waiting for Jenkins to be ready..."
kubectl rollout status deployment/jenkins -n jenkins --timeout=600s

# 5. AWS Load Balancer Controller 확인/설치
echo "🔍 Checking AWS Load Balancer Controller..."
kubectl get deployment -n kube-system aws-load-balancer-controller 2>/dev/null || {
    echo "📥 Installing AWS Load Balancer Controller..."
    
    # OIDC 공급자 연결
    eksctl utils associate-iam-oidc-provider --region=$AWS_REGION --cluster=$CLUSTER_NAME --approve
    
    # IAM 정책 생성
    curl -o iam_policy.json https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.5.4/docs/install/iam_policy.json
    aws iam create-policy \
        --policy-name AWSLoadBalancerControllerIAMPolicy \
        --policy-document file://iam_policy.json 2>/dev/null || echo "Policy already exists"
    
    # Service Account 생성
    AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    eksctl create iamserviceaccount \
        --cluster=$CLUSTER_NAME \
        --namespace=kube-system \
        --name=aws-load-balancer-controller \
        --role-name AmazonEKSLoadBalancerControllerRole \
        --attach-policy-arn=arn:aws:iam::$AWS_ACCOUNT_ID:policy/AWSLoadBalancerControllerIAMPolicy \
        --approve \
        --region=$AWS_REGION
    
    # Helm 설치
    helm repo add eks https://aws.github.io/eks-charts
    helm repo update
    helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
        -n kube-system \
        --set clusterName=$CLUSTER_NAME \
        --set serviceAccount.create=false \
        --set serviceAccount.name=aws-load-balancer-controller
    
    rm -f iam_policy.json
}

# 6. Jenkins 설정 정보 출력
echo "🔧 Getting Jenkins setup information..."
sleep 30  # Jenkins 초기화 대기

JENKINS_POD=$(kubectl get pods -n jenkins -l app=jenkins -o jsonpath='{.items[0].metadata.name}')
JENKINS_PASSWORD=$(kubectl exec -n jenkins $JENKINS_POD -- cat /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null || echo "Still initializing...")
JENKINS_URL=$(kubectl get ingress jenkins-ingress -n jenkins -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "ALB creating...")
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo ""
echo "🎉 Deployment completed!"
echo "========================"
echo ""
echo "📋 Jenkins Information:"
echo "URL: http://$JENKINS_URL"
echo "Initial Password: $JENKINS_PASSWORD"
echo "Pod: $JENKINS_POD"
echo ""
echo "📋 AWS Information:"
echo "Account ID: $AWS_ACCOUNT_ID"
echo "ECR Repository: $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/jjikgeo-frontend"
echo "Region: $AWS_REGION"
echo ""
echo "🔧 Next Steps:"
echo "1. Access Jenkins web UI: http://$JENKINS_URL"
echo "2. Complete initial setup with password: $JENKINS_PASSWORD"
echo "3. Install recommended plugins + Docker, Kubernetes, AWS plugins"
echo "4. Configure AWS credentials in Jenkins"
echo "5. Create pipeline job pointing to your GitHub repository"
echo "6. Add Jenkinsfile to your repository"
echo ""
echo "💡 Useful Commands:"
echo "kubectl logs -n jenkins $JENKINS_POD -f    # View Jenkins logs"
echo "kubectl get pods -n jenkins                # Check Jenkins status"
echo "kubectl port-forward -n jenkins svc/jenkins-service 8080:80  # Local access"
echo ""
echo "📄 For detailed setup instructions, run:"
echo "./scripts/setup-jenkins.sh $ENVIRONMENT"
