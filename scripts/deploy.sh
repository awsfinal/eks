#!/bin/bash

set -e

# Default environment
ENVIRONMENT=${1:-dev}

echo "🚀 Starting EKS deployment process for $ENVIRONMENT environment..."

# Validate environment
if [[ ! -d "environments/$ENVIRONMENT" ]]; then
    echo "❌ Environment '$ENVIRONMENT' not found!"
    echo "Available environments: dev, staging, prod"
    exit 1
fi

# Step 1: Deploy infrastructure with Terraform
echo "📦 Deploying infrastructure with Terraform for $ENVIRONMENT..."
terraform init
terraform plan -var-file="environments/$ENVIRONMENT/terraform.tfvars"
terraform apply -var-file="environments/$ENVIRONMENT/terraform.tfvars" -auto-approve

# Step 2: Get Terraform outputs
echo "📋 Getting Terraform outputs..."
VPC_ID=$(terraform output -raw vpc_id)
PRIVATE_SUBNET_IDS=$(terraform output -json private_subnet_ids | jq -r '.[]' | tr '\n' ',' | sed 's/,$//')
PUBLIC_SUBNET_IDS=$(terraform output -json public_subnet_ids | jq -r '.[]' | tr '\n' ',' | sed 's/,$//')
CLUSTER_ROLE_ARN=$(terraform output -raw eks_cluster_role_arn)
NODE_GROUP_ROLE_ARN=$(terraform output -raw eks_node_group_role_arn)
CLUSTER_SG_ID=$(terraform output -raw eks_cluster_security_group_id)
NODES_SG_ID=$(terraform output -raw eks_nodes_security_group_id)
REGION=$(terraform output -raw region)
CLUSTER_NAME=$(terraform output -raw cluster_name)

echo "Infrastructure deployed successfully!"
echo "VPC ID: $VPC_ID"
echo "Private Subnets: $PRIVATE_SUBNET_IDS"
echo "Cluster Role ARN: $CLUSTER_ROLE_ARN"

# Step 3: Create EKS cluster using eksctl
echo "🎯 Creating EKS cluster with eksctl..."

# Create eksctl config file with explicit subnet specification
cat > eksctl-config-$ENVIRONMENT.yaml << EOF
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig

metadata:
  name: $CLUSTER_NAME
  region: $REGION
  version: "1.28"

vpc:
  id: $VPC_ID
  subnets:
    private:
$(echo $PRIVATE_SUBNET_IDS | tr ',' '\n' | while read subnet; do
    az=$(aws ec2 describe-subnets --subnet-ids $subnet --region $REGION --query 'Subnets[0].AvailabilityZone' --output text)
    echo "      $az: { id: $subnet }"
done)
    public:
$(echo $PUBLIC_SUBNET_IDS | tr ',' '\n' | while read subnet; do
    az=$(aws ec2 describe-subnets --subnet-ids $subnet --region $REGION --query 'Subnets[0].AvailabilityZone' --output text)
    echo "      $az: { id: $subnet }"
done)

addons:
  - name: vpc-cni
  - name: coredns  
  - name: kube-proxy
  - name: aws-ebs-csi-driver

cloudWatch:
  clusterLogging:
    enableTypes: ["api", "audit", "authenticator", "controllerManager", "scheduler"]
EOF

# Create the cluster (control plane only)
eksctl create cluster -f eksctl-config-$ENVIRONMENT.yaml --without-nodegroup

# Step 4: Create nodegroup separately
echo "🔧 Creating node group..."
cat > nodegroup-config-$ENVIRONMENT.yaml << EOF
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig

metadata:
  name: $CLUSTER_NAME
  region: $REGION

nodeGroups:
  - name: main-nodes
    instanceType: $(terraform output -json node_instance_types | jq -r '.[0]')
    minSize: $(terraform output -raw min_capacity)
    maxSize: $(terraform output -raw max_capacity)
    desiredCapacity: $(terraform output -raw desired_capacity)
    volumeSize: 20
    ssh:
      allow: false
    privateNetworking: true
    subnets:
$(echo $PRIVATE_SUBNET_IDS | tr ',' '\n' | while read subnet; do echo "      - $subnet"; done)
EOF

eksctl create nodegroup -f nodegroup-config-$ENVIRONMENT.yaml

# Step 5: Update kubeconfig
echo "⚙️  Updating kubeconfig..."
aws eks update-kubeconfig --region $REGION --name $CLUSTER_NAME

# Step 6: Deploy Helm chart for additional configurations
echo "📊 Deploying additional configurations with Helm..."
helm upgrade --install eks-addons ./helm-charts/eks-cluster \
  --set cluster.name=$CLUSTER_NAME \
  --set cluster.region=$REGION \
  --set cluster.vpc.id=$VPC_ID \
  --set cluster.vpc.clusterSecurityGroupId=$CLUSTER_SG_ID \
  --set cluster.vpc.nodesSecurityGroupId=$NODES_SG_ID \
  --set cluster.iam.clusterRoleArn=$CLUSTER_ROLE_ARN \
  --set cluster.iam.nodeGroupRoleArn=$NODE_GROUP_ROLE_ARN \
  --create-namespace \
  --namespace kube-system

echo "✅ EKS deployment completed successfully for $ENVIRONMENT environment!"
echo "🔧 To interact with your cluster, use: kubectl get nodes"
echo "🌐 Cluster name: $CLUSTER_NAME"

# Clean up temporary files
rm -f eksctl-config-$ENVIRONMENT.yaml nodegroup-config-$ENVIRONMENT.yaml
