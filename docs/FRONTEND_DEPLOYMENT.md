# Frontend 배포 가이드

## 🚀 빠른 배포

### 1. Docker 이미지 빌드 및 ECR 푸시
```bash
# Docker가 설치된 환경에서
./scripts/build-and-push.sh
```

### 2. EKS 클러스터 생성 (아직 안했다면)
```bash
# 인프라 배포
./scripts/deploy.sh dev

# EKS 클러스터 생성
eksctl create cluster --config-file=eksctl-config.yaml
```

### 3. Frontend 애플리케이션 배포
```bash
# 개발 환경에 배포
./scripts/deploy-frontend.sh dev

# 스테이징 환경에 배포
./scripts/deploy-frontend.sh staging

# 프로덕션 환경에 배포
./scripts/deploy-frontend.sh prod
```

## 📋 상세 단계

### Step 1: Docker 환경 준비

Docker가 설치되어 있지 않다면:

**Windows (WSL2):**
```bash
# Docker Desktop 설치 또는
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
```

**또는 GitHub Actions 사용:**
- Repository에 `.github/workflows/build-and-deploy.yml` 생성
- GitHub Secrets에 AWS 자격증명 추가

### Step 2: ECR 리포지토리 생성 및 이미지 푸시

```bash
# 1. ECR 리포지토리 생성
aws ecr create-repository --repository-name jjikgeo-frontend --region ap-northeast-1

# 2. Docker 이미지 빌드
cd frontend
docker build -t jjikgeo-frontend:latest .

# 3. ECR 로그인
aws ecr get-login-password --region ap-northeast-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.ap-northeast-1.amazonaws.com

# 4. 이미지 태깅 및 푸시
docker tag jjikgeo-frontend:latest <account-id>.dkr.ecr.ap-northeast-1.amazonaws.com/jjikgeo-frontend:latest
docker push <account-id>.dkr.ecr.ap-northeast-1.amazonaws.com/jjikgeo-frontend:latest
```

### Step 3: EKS 클러스터 생성

```bash
# eksctl 설정 파일 생성 (필요시)
cat > eksctl-config.yaml << EOF
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig

metadata:
  name: eks-dev-cluster
  region: ap-northeast-1

vpc:
  id: $(terraform output -raw vpc_id)
  subnets:
    private:
      ap-northeast-1a: { id: $(terraform output -raw private_subnet_ids | jq -r '.[0]') }
      ap-northeast-1c: { id: $(terraform output -raw private_subnet_ids | jq -r '.[1]') }
      ap-northeast-1d: { id: $(terraform output -raw private_subnet_ids | jq -r '.[2]') }
    public:
      ap-northeast-1a: { id: $(terraform output -raw public_subnet_ids | jq -r '.[0]') }
      ap-northeast-1c: { id: $(terraform output -raw public_subnet_ids | jq -r '.[1]') }
      ap-northeast-1d: { id: $(terraform output -raw public_subnet_ids | jq -r '.[2]') }

iam:
  serviceRoleARN: $(terraform output -raw eks_cluster_role_arn)

nodeGroups:
  - name: worker-nodes
    instanceType: t3.medium
    desiredCapacity: 3
    minSize: 1
    maxSize: 5
    privateNetworking: true
    iam:
      instanceRoleARN: $(terraform output -raw eks_node_group_role_arn)
    securityGroups:
      attachIDs: [$(terraform output -raw eks_nodes_security_group_id)]
EOF

# 클러스터 생성
eksctl create cluster --config-file=eksctl-config.yaml
```

### Step 4: 애플리케이션 배포

```bash
# kubectl 설정
aws eks update-kubeconfig --region ap-northeast-1 --name eks-dev-cluster

# 배포 실행
./scripts/deploy-frontend.sh dev
```

## 🔍 배포 확인

```bash
# Pod 상태 확인
kubectl get pods -l app=jjikgeo-frontend

# 서비스 확인
kubectl get svc jjikgeo-frontend-service

# Ingress 확인 (ALB 주소)
kubectl get ingress jjikgeo-frontend-ingress

# 로그 확인
kubectl logs -l app=jjikgeo-frontend
```

## 🌐 접속

배포가 완료되면 ALB 주소를 통해 접속할 수 있습니다:

```bash
# ALB 주소 확인
kubectl get ingress jjikgeo-frontend-ingress -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

## 🔧 트러블슈팅

### 1. Docker 빌드 실패
```bash
# 로그 확인
docker build -t jjikgeo-frontend:latest . --no-cache

# 의존성 문제 해결
cd frontend
npm install
npm audit fix
```

### 2. ECR 푸시 실패
```bash
# AWS 자격증명 확인
aws sts get-caller-identity

# ECR 로그인 재시도
aws ecr get-login-password --region ap-northeast-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.ap-northeast-1.amazonaws.com
```

### 3. Pod 시작 실패
```bash
# Pod 상세 정보 확인
kubectl describe pod <pod-name>

# 로그 확인
kubectl logs <pod-name>

# 이벤트 확인
kubectl get events --sort-by=.metadata.creationTimestamp
```

### 4. ALB 생성 실패
```bash
# AWS Load Balancer Controller 상태 확인
kubectl get deployment -n kube-system aws-load-balancer-controller

# 로그 확인
kubectl logs -n kube-system deployment/aws-load-balancer-controller
```

## 💡 최적화 팁

1. **이미지 크기 최적화**: 멀티스테이지 빌드 사용
2. **리소스 제한**: CPU/Memory 제한 설정
3. **Health Check**: Liveness/Readiness Probe 설정
4. **고가용성**: 3개 AZ에 Pod 분산 배치
5. **모니터링**: CloudWatch 로그 및 메트릭 설정
