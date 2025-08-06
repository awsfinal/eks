#!/bin/bash

set -e

# Default environment
ENVIRONMENT=${1:-dev}

echo "🗑️  Starting EKS cleanup process for $ENVIRONMENT environment..."

# Validate environment
if [[ ! -d "environments/$ENVIRONMENT" ]]; then
    echo "❌ Environment '$ENVIRONMENT' not found!"
    echo "Available environments: dev, staging, prod"
    exit 1
fi

# Get cluster name from terraform output or use default
CLUSTER_NAME=$(terraform output -raw cluster_name 2>/dev/null || echo "eks-$ENVIRONMENT-cluster")
REGION=$(terraform output -raw region 2>/dev/null || echo "ap-northeast-1")

# Step 1: Delete EKS cluster
echo "🎯 Deleting EKS cluster..."
if eksctl get cluster --name $CLUSTER_NAME --region $REGION >/dev/null 2>&1; then
    eksctl delete cluster --name $CLUSTER_NAME --region $REGION --wait
    echo "EKS cluster deleted successfully!"
else
    echo "EKS cluster not found or already deleted."
fi

# Step 2: Clean up Terraform infrastructure
echo "📦 Destroying Terraform infrastructure for $ENVIRONMENT..."
terraform destroy -var-file="environments/$ENVIRONMENT/terraform.tfvars" -auto-approve

# Step 3: Clean up generated files
echo "🧹 Cleaning up generated files..."
rm -f eksctl-config-$ENVIRONMENT.yaml nodegroup-config-$ENVIRONMENT.yaml

echo "✅ Cleanup completed successfully for $ENVIRONMENT environment!"
