#!/bin/bash

# Docker 이미지 빌드 및 ECR 푸시 스크립트
set -e

# 변수 설정
AWS_REGION="ap-northeast-1"
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ECR_REPOSITORY="jjikgeo-frontend"
IMAGE_TAG="latest"
ECR_URI="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPOSITORY}"

echo "🚀 Starting Docker build and push process..."
echo "AWS Account ID: $AWS_ACCOUNT_ID"
echo "ECR Repository: $ECR_URI"

# ECR 리포지토리 생성 (존재하지 않는 경우)
echo "📦 Creating ECR repository if it doesn't exist..."
aws ecr describe-repositories --repository-names $ECR_REPOSITORY --region $AWS_REGION 2>/dev/null || \
aws ecr create-repository --repository-name $ECR_REPOSITORY --region $AWS_REGION

# ECR 로그인
echo "🔐 Logging in to ECR..."
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $ECR_URI

# Docker 이미지 빌드
echo "🐳 Building Docker image..."
cd ../frontend
docker build -t $ECR_REPOSITORY:$IMAGE_TAG .

# 이미지 태깅
echo "🏷️ Tagging image..."
docker tag $ECR_REPOSITORY:$IMAGE_TAG $ECR_URI:$IMAGE_TAG

# ECR에 푸시
echo "📤 Pushing image to ECR..."
docker push $ECR_URI:$IMAGE_TAG

echo "✅ Successfully pushed image to ECR!"
echo "Image URI: $ECR_URI:$IMAGE_TAG"

# 이미지 정보 출력
echo ""
echo "📋 Image Information:"
echo "Repository: $ECR_REPOSITORY"
echo "Tag: $IMAGE_TAG"
echo "Full URI: $ECR_URI:$IMAGE_TAG"
echo ""
echo "🎯 Use this URI in your Kubernetes deployment!"
