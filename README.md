# EKS Terraform 모듈화 프로젝트

이 프로젝트는 모듈화된 접근 방식으로 EKS 클러스터와 PostgreSQL RDS를 배포합니다:
- **Terraform 모듈**: 재사용 가능한 VPC, IAM, Security Groups, RDS 모듈
- **환경별 설정**: dev, staging, prod 환경 지원
- **eksctl**: EKS 클러스터 생성
- **Helm**: 추가 구성 및 애드온
- **PostgreSQL RDS**: 완전 관리형 데이터베이스
- **프론트엔드 배포**: React 애플리케이션 컨테이너화 및 EKS 배포

## 📁 프로젝트 구조

```
├── modules/                    # Terraform 모듈
│   ├── vpc/                   # VPC 모듈
│   ├── iam/                   # IAM 모듈
│   ├── security-groups/       # Security Groups 모듈
│   ├── rds/                   # RDS PostgreSQL 모듈
│   ├── bastion/               # Bastion Host 모듈
│   └── jenkins/               # Jenkins 모듈
├── environments/              # 환경별 설정
│   ├── dev/terraform.tfvars   # 개발 환경
│   ├── staging/terraform.tfvars # 스테이징 환경
│   └── prod/terraform.tfvars  # 프로덕션 환경
├── scripts/                   # 배포 및 관리 스크립트
│   ├── deploy.sh             # 배포 스크립트
│   ├── destroy.sh            # 삭제 스크립트
│   └── rds-control.sh        # RDS 중지/시작 스크립트
├── docs/                      # 문서
│   └── USAGE.md              # 사용법 가이드
├── helm-charts/               # Helm 차트
│   └── eks-cluster/
├── k8s-manifests/             # Kubernetes 매니페스트
│   ├── frontend-deployment.yaml    # 프론트엔드 배포
│   ├── frontend-loadbalancer.yaml  # LoadBalancer 서비스
│   ├── frontend-nodeport.yaml      # NodePort 서비스
│   ├── jenkins-deployment.yaml     # Jenkins 배포
│   └── jenkins-plugins.yaml        # Jenkins 플러그인
├── front/                     # React 프론트엔드 소스
├── main.tf                    # 메인 Terraform 파일
├── variables.tf               # 변수 정의
├── outputs.tf                 # 출력값
├── versions.tf                # 프로바이더 설정
└── README.md
```

## 🚀 사전 요구사항

다음 도구들이 설치되어 있어야 합니다:
- AWS CLI (구성 완료)
- Terraform
- eksctl
- kubectl
- Helm
- Docker
- jq

## 📋 배포 방법

### 1. 환경별 자동 배포

```bash
# 개발 환경 배포 (EKS + RDS)
./scripts/deploy.sh dev

# 스테이징 환경 배포
./scripts/deploy.sh staging

# 프로덕션 환경 배포
./scripts/deploy.sh prod
```

### 2. 프론트엔드 애플리케이션 배포

```bash
# Docker 이미지 빌드 및 ECR 푸시
cd front
docker build -t jjikgeo-frontend:latest .
aws ecr get-login-password --region ap-northeast-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.ap-northeast-1.amazonaws.com
docker tag jjikgeo-frontend:latest <account-id>.dkr.ecr.ap-northeast-1.amazonaws.com/jjikgeo-frontend:latest
docker push <account-id>.dkr.ecr.ap-northeast-1.amazonaws.com/jjikgeo-frontend:latest

# Kubernetes에 배포
kubectl apply -f k8s-manifests/frontend-deployment.yaml
kubectl apply -f k8s-manifests/frontend-loadbalancer.yaml
```

### 3. 단계별 수동 배포

#### 3.1 인프라 배포 (VPC, IAM, Security Groups, RDS)
```bash
# 개발 환경
terraform init
terraform plan -var-file="environments/dev/terraform.tfvars"
terraform apply -var-file="environments/dev/terraform.tfvars"
```

#### 3.2 EKS 클러스터 생성
```bash
# Terraform 출력값 확인
terraform output

# eksctl로 클러스터 생성 (deploy.sh 스크립트 참조)
```

#### 3.3 kubectl 설정
```bash
aws eks update-kubeconfig --region ap-northeast-1 --name <cluster-name>
```

## 🗑️ 정리

### 환경별 전체 삭제
```bash
# 개발 환경 삭제 (EKS + RDS)
./scripts/destroy.sh dev

# 스테이징 환경 삭제
./scripts/destroy.sh staging

# 프로덕션 환경 삭제
./scripts/destroy.sh prod
```

### 수동 삭제
```bash
# EKS 클러스터 삭제
eksctl delete cluster --name <cluster-name> --region ap-northeast-1

# 인프라 삭제 (RDS 포함)
terraform destroy -var-file="environments/<env>/terraform.tfvars"
```

## 🔧 현재 배포된 리소스

### EKS 클러스터
- **클러스터명**: eks-dev-cluster
- **워커 노드**: 3개 (t3.medium)
- **네트워킹**: VPC with public/private subnets
- **애드온**: AWS Load Balancer Controller, EBS CSI Driver

### 프론트엔드 애플리케이션
- **이미지**: ECR에 저장된 React 애플리케이션
- **배포**: Kubernetes Deployment (2 replicas)
- **서비스**: LoadBalancer, NodePort, ClusterIP
- **접근**: ALB를 통한 외부 접근 (설정 중)

### 데이터베이스
- **RDS PostgreSQL**: 완전 관리형
- **백업**: 자동 백업 활성화
- **모니터링**: CloudWatch 메트릭

## 🔐 보안 고려사항

### EKS 보안
- Private 서브넷에 워커 노드 배치
- 적절한 보안 그룹 규칙 적용
- IAM 역할 최소 권한 원칙 적용

### RDS 보안
- Private 서브넷에 RDS 인스턴스 배치
- EKS 노드에서만 접근 가능한 보안 그룹
- 저장 시 암호화 활성화
- AWS Secrets Manager를 통한 패스워드 관리

## 📊 모니터링 및 로깅

### EKS 모니터링
- CloudWatch 로깅 활성화
- EKS 애드온 자동 설치
- Helm을 통한 추가 모니터링 도구 배포 가능

### RDS 모니터링
- Enhanced Monitoring (환경별 설정)
- Performance Insights (staging/prod)
- CloudWatch 메트릭 자동 수집
- 자동 백업 및 스냅샷

## 🚀 애플리케이션 접근

현재 프론트엔드 애플리케이션에 접근하는 방법:

1. **포트 포워딩**: `kubectl port-forward service/jjikgeo-frontend-service 8080:80`
2. **NodePort**: 워커 노드 IP + 포트 30080
3. **LoadBalancer**: NLB 생성 후 외부 IP로 접근 (설정 중)

## 🔄 업데이트 및 유지보수

### 애플리케이션 업데이트
```bash
# 새 이미지 빌드 및 푸시
docker build -t jjikgeo-frontend:v2 .
docker tag jjikgeo-frontend:v2 <account-id>.dkr.ecr.ap-northeast-1.amazonaws.com/jjikgeo-frontend:v2
docker push <account-id>.dkr.ecr.ap-northeast-1.amazonaws.com/jjikgeo-frontend:v2

# Kubernetes 배포 업데이트
kubectl set image deployment/jjikgeo-frontend frontend=<account-id>.dkr.ecr.ap-northeast-1.amazonaws.com/jjikgeo-frontend:v2
```

### 인프라 업데이트
```bash
# Terraform 변경사항 적용
terraform plan -var-file="environments/dev/terraform.tfvars"
terraform apply -var-file="environments/dev/terraform.tfvars"
```
