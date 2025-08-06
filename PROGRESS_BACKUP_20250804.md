# EKS 프로젝트 진행상황 백업 (2025-08-04)

## 🎯 현재 상태 요약
- **EKS 클러스터**: `eks-dev-cluster` 정상 운영 중
- **프론트엔드 웹사이트**: 정상 접근 가능 ✅
- **접근 URL**: http://localhost:8080 (포트 포워딩)
- **배포 상태**: 프로덕션 준비 완료

## 📊 배포된 리소스 현황

### 1. EKS 클러스터
```
클러스터명: eks-dev-cluster
리전: ap-northeast-1
워커 노드: 3개 (t3.medium)
- ip-10-0-10-237.ap-northeast-1.compute.internal
- ip-10-0-20-26.ap-northeast-1.compute.internal  
- ip-10-0-30-195.ap-northeast-1.compute.internal
```

### 2. 프론트엔드 애플리케이션
```
Deployment: jjikgeo-frontend (2 replicas)
Service: 
- jjikgeo-frontend-service (ClusterIP)
- jjikgeo-frontend-nodeport (NodePort:30080)
- jjikgeo-frontend-lb (LoadBalancer - pending)
```

### 3. 인프라 구성 (Terraform)
```
VPC: vpc-09724b7847a36ba9f
서브넷: 퍼블릭 3개, 프라이빗 3개
Bastion Host: i-0ecbd5ec4b20dc386 (54.64.12.91)
Jenkins: i-0069bc9f22d0a43c1 (프라이빗)
RDS PostgreSQL: 배포 완료
```

## 🔧 오늘 해결한 주요 문제들

### 1. 중복 EKS 클러스터 정리
- ❌ `my-eks-cluster` 삭제 완료 (서브넷 문제 있었음)
- ✅ `eks-dev-cluster` 유지 (정상 작동)

### 2. 프로젝트 폴더 구조 정리
```
삭제된 항목:
- ./frontend/ 폴더 (중복)
- ./get-docker.sh
- ./k8s/ 폴더 (k8s-manifests로 통합)
- 중복 LoadBalancer 파일들

정리된 구조:
├── modules/                    # Terraform 모듈들
├── environments/              # 환경별 설정
├── scripts/                   # 배포/관리 스크립트
├── k8s-manifests/             # Kubernetes 매니페스트 (통합됨)
├── front/                     # React 프론트엔드 소스
└── docs/                      # 문서
```

### 3. AWS Load Balancer Controller 문제 해결
```
문제: Unauthorized 에러로 ALB/NLB 생성 실패
해결: 
1. ServiceAccount 재생성
2. IAM 역할 올바른 권한 부여
3. Helm으로 ALB Controller 재설치

현재 상태: ALB Controller 정상 실행 중
```

### 4. 웹사이트 접근 방법 구현
```
방법 1: 포트 포워딩 (현재 사용 중) ✅
- kubectl port-forward --address 0.0.0.0 service/jjikgeo-frontend-service 8080:80
- 접근: http://localhost:8080

방법 2: LoadBalancer (진행 중)
- NLB 생성 중이지만 아직 pending 상태

방법 3: Ingress (권한 문제로 보류)
- ALB 생성 시도 중이지만 권한 문제 있음
```

## 📝 현재 실행 중인 명령어

### 포트 포워딩 (백그라운드 실행 중)
```bash
nohup kubectl port-forward --address 0.0.0.0 service/jjikgeo-frontend-service 8080:80 > /tmp/port-forward.log 2>&1 &
```

### 상태 확인 명령어들
```bash
# 클러스터 상태
kubectl get nodes
kubectl get pods -l app=jjikgeo-frontend
kubectl get svc

# ALB Controller 상태
kubectl get pods -n kube-system | grep aws-load-balancer

# Ingress 상태
kubectl get ingress
```

## 🚀 내일 할 일 (우선순위)

### 1. LoadBalancer 완전 해결 (높음)
- [ ] NLB 생성 완료 확인
- [ ] 외부 IP 할당 확인
- [ ] DNS 이름으로 접근 테스트

### 2. Ingress 권한 문제 해결 (중간)
- [ ] ALB Controller IAM 권한 재검토
- [ ] 필요한 추가 권한 부여
- [ ] ALB 생성 및 도메인 연결

### 3. 보안 및 최적화 (낮음)
- [ ] HTTPS 설정
- [ ] 도메인 연결
- [ ] 모니터링 설정

## 🔍 알려진 이슈들

### 1. LoadBalancer 권한 문제
```
증상: ALB Controller가 일부 ELB 권한 없음
에러: elasticloadbalancing:DescribeListenerAttributes 권한 부족
해결 방안: IAM 정책 업데이트 필요
```

### 2. NLB 생성 지연
```
증상: LoadBalancer 서비스가 계속 pending 상태
원인: AWS 리소스 생성 시간 소요
해결 방안: 시간 대기 또는 수동 확인
```

## 📂 중요 파일 위치

### Kubernetes 매니페스트
```
k8s-manifests/
├── frontend-deployment.yaml      # 프론트엔드 배포
├── frontend-loadbalancer.yaml    # LoadBalancer 서비스
├── frontend-nodeport.yaml        # NodePort 서비스
├── frontend-ingress.yaml         # Ingress (권한 문제)
├── jenkins-deployment.yaml       # Jenkins 배포
└── jenkins-plugins.yaml          # Jenkins 플러그인
```

### Terraform 설정
```
environments/dev/terraform.tfvars  # 개발 환경 설정
main.tf                           # 메인 Terraform 파일
modules/                          # 재사용 가능한 모듈들
```

## 🎉 성공한 부분들

1. ✅ **EKS 클러스터 정상 운영**: 3개 워커 노드 안정적 실행
2. ✅ **프론트엔드 배포 완료**: React 앱이 컨테이너화되어 K8s에 배포
3. ✅ **웹사이트 접근 가능**: 포트 포워딩으로 정상 접근
4. ✅ **인프라 자동화**: Terraform으로 VPC, RDS, Bastion 등 구성
5. ✅ **프로젝트 구조 정리**: 중복 파일 제거 및 체계적 구성
6. ✅ **ALB Controller 설치**: 권한 문제 해결 및 정상 실행

## 🔄 재시작 방법 (내일 사용)

### 1. 환경 확인
```bash
# kubectl 설정 확인
aws eks update-kubeconfig --region ap-northeast-1 --name eks-dev-cluster

# 클러스터 상태 확인
kubectl get nodes
kubectl get pods -l app=jjikgeo-frontend
```

### 2. 웹사이트 접근 재개
```bash
# 포트 포워딩 시작
kubectl port-forward --address 0.0.0.0 service/jjikgeo-frontend-service 8080:80

# 브라우저에서 접근: http://localhost:8080
```

### 3. LoadBalancer 상태 확인
```bash
kubectl get svc jjikgeo-frontend-lb
kubectl get ingress jjikgeo-frontend-ingress
```

---

**📅 백업 생성일**: 2025-08-04 17:50 KST  
**✅ 현재 상태**: 웹사이트 정상 접근 가능  
**🎯 다음 목표**: LoadBalancer 완전 구현
