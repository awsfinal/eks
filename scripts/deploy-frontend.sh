#!/bin/bash

# Frontend 배포 스크립트
set -e

ENVIRONMENT=${1:-dev}
AWS_REGION="ap-northeast-1"
CLUSTER_NAME="eks-${ENVIRONMENT}-cluster"

echo "🚀 Deploying frontend to EKS cluster: $CLUSTER_NAME"

# AWS Account ID 가져오기
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo "AWS Account ID: $AWS_ACCOUNT_ID"

# kubectl 설정 업데이트
echo "⚙️ Updating kubectl configuration..."
aws eks update-kubeconfig --region $AWS_REGION --name $CLUSTER_NAME

# 클러스터 연결 확인
echo "🔍 Checking cluster connection..."
kubectl cluster-info

# ECR 이미지 URI로 매니페스트 업데이트
echo "📝 Updating deployment manifest with ECR image URI..."
sed "s/<AWS_ACCOUNT_ID>/$AWS_ACCOUNT_ID/g" ../k8s/frontend-deployment.yaml > /tmp/frontend-deployment.yaml

# AWS Load Balancer Controller 설치 확인
echo "🔍 Checking AWS Load Balancer Controller..."
kubectl get deployment -n kube-system aws-load-balancer-controller 2>/dev/null || {
    echo "⚠️ AWS Load Balancer Controller not found. Installing..."
    
    # OIDC 공급자 생성
    eksctl utils associate-iam-oidc-provider --region=$AWS_REGION --cluster=$CLUSTER_NAME --approve
    
    # AWS Load Balancer Controller용 IAM 역할 생성
    curl -o iam_policy.json https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.5.4/docs/install/iam_policy.json
    aws iam create-policy \
        --policy-name AWSLoadBalancerControllerIAMPolicy \
        --policy-document file://iam_policy.json 2>/dev/null || echo "Policy already exists"
    
    # Service Account 생성
    eksctl create iamserviceaccount \
        --cluster=$CLUSTER_NAME \
        --namespace=kube-system \
        --name=aws-load-balancer-controller \
        --role-name AmazonEKSLoadBalancerControllerRole \
        --attach-policy-arn=arn:aws:iam::$AWS_ACCOUNT_ID:policy/AWSLoadBalancerControllerIAMPolicy \
        --approve \
        --region=$AWS_REGION
    
    # Helm으로 AWS Load Balancer Controller 설치
    helm repo add eks https://aws.github.io/eks-charts
    helm repo update
    helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
        -n kube-system \
        --set clusterName=$CLUSTER_NAME \
        --set serviceAccount.create=false \
        --set serviceAccount.name=aws-load-balancer-controller
}

# Frontend 배포
echo "🚀 Deploying frontend application..."
kubectl apply -f /tmp/frontend-deployment.yaml

# 배포 상태 확인
echo "⏳ Waiting for deployment to be ready..."
kubectl rollout status deployment/jjikgeo-frontend --timeout=300s

# 서비스 및 Ingress 상태 확인
echo "📋 Checking service status..."
kubectl get svc jjikgeo-frontend-service

echo "📋 Checking ingress status..."
kubectl get ingress jjikgeo-frontend-ingress

# ALB 주소 가져오기
echo "🌐 Getting ALB address..."
ALB_ADDRESS=$(kubectl get ingress jjikgeo-frontend-ingress -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

if [ -n "$ALB_ADDRESS" ]; then
    echo "✅ Frontend deployed successfully!"
    echo "🌐 Access your application at: http://$ALB_ADDRESS"
else
    echo "⏳ ALB is still being created. Check again in a few minutes:"
    echo "kubectl get ingress jjikgeo-frontend-ingress"
fi

# Pod 상태 확인
echo ""
echo "📋 Pod Status:"
kubectl get pods -l app=jjikgeo-frontend

# 정리
rm -f /tmp/frontend-deployment.yaml iam_policy.json
