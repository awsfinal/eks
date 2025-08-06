#!/bin/bash

# EKS 클러스터 생성 스크립트
set -e

ENVIRONMENT=${1:-dev}
AWS_REGION="ap-northeast-1"
CLUSTER_NAME="eks-${ENVIRONMENT}-cluster"

echo "🚀 Creating EKS cluster: $CLUSTER_NAME"

# Terraform 출력값 가져오기
VPC_ID=$(terraform output -raw vpc_id)
PRIVATE_SUBNET_IDS=$(terraform output -json private_subnet_ids | jq -r '.[]' | tr '\n' ',' | sed 's/,$//')
PUBLIC_SUBNET_IDS=$(terraform output -json public_subnet_ids | jq -r '.[]' | tr '\n' ',' | sed 's/,$//')
EKS_CLUSTER_ROLE_ARN=$(terraform output -raw eks_cluster_role_arn)
EKS_NODE_GROUP_ROLE_ARN=$(terraform output -raw eks_node_group_role_arn)
EKS_CLUSTER_SG_ID=$(terraform output -raw eks_cluster_security_group_id)
EKS_NODES_SG_ID=$(terraform output -raw eks_nodes_security_group_id)

echo "📋 Cluster Configuration:"
echo "VPC ID: $VPC_ID"
echo "Private Subnets: $PRIVATE_SUBNET_IDS"
echo "Public Subnets: $PUBLIC_SUBNET_IDS"

# eksctl 설정 파일 생성
cat > /tmp/eksctl-config.yaml << EOF
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig

metadata:
  name: $CLUSTER_NAME
  region: $AWS_REGION
  version: "1.28"

vpc:
  id: $VPC_ID
  subnets:
    private:
$(echo $PRIVATE_SUBNET_IDS | tr ',' '\n' | while read subnet; do
  AZ=$(aws ec2 describe-subnets --subnet-ids $subnet --query 'Subnets[0].AvailabilityZone' --output text)
  echo "      $AZ: { id: $subnet }"
done)
    public:
$(echo $PUBLIC_SUBNET_IDS | tr ',' '\n' | while read subnet; do
  AZ=$(aws ec2 describe-subnets --subnet-ids $subnet --query 'Subnets[0].AvailabilityZone' --output text)
  echo "      $AZ: { id: $subnet }"
done)

iam:
  serviceRoleARN: $EKS_CLUSTER_ROLE_ARN

nodeGroups:
  - name: worker-nodes
    instanceType: t3.medium
    desiredCapacity: 3
    minSize: 1
    maxSize: 5
    privateNetworking: true
    iam:
      instanceRoleARN: $EKS_NODE_GROUP_ROLE_ARN
    securityGroups:
      attachIDs: [$EKS_NODES_SG_ID]
    subnets:
$(echo $PRIVATE_SUBNET_IDS | tr ',' '\n' | while read subnet; do
  echo "      - $subnet"
done)
    tags:
      Environment: $ENVIRONMENT
      Project: eks-test

addons:
  - name: vpc-cni
    version: latest
  - name: coredns
    version: latest
  - name: kube-proxy
    version: latest
  - name: aws-ebs-csi-driver
    version: latest
    serviceAccountRoleARN: $(terraform output -raw ebs_csi_driver_role_arn)

cloudWatch:
  clusterLogging:
    enable: ["api", "audit", "authenticator", "controllerManager", "scheduler"]
EOF

echo "📄 Generated eksctl config:"
cat /tmp/eksctl-config.yaml

echo ""
echo "🏗️ Creating EKS cluster (this will take 15-20 minutes)..."
eksctl create cluster --config-file=/tmp/eksctl-config.yaml

echo ""
echo "⚙️ Updating kubectl configuration..."
aws eks update-kubeconfig --region $AWS_REGION --name $CLUSTER_NAME

echo ""
echo "🔍 Verifying cluster..."
kubectl cluster-info
kubectl get nodes

echo ""
echo "✅ EKS cluster created successfully!"
echo "Cluster Name: $CLUSTER_NAME"
echo "Region: $AWS_REGION"

# 정리
rm -f /tmp/eksctl-config.yaml
