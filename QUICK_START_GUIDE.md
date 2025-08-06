# 🚀 빠른 재시작 가이드

## 내일 작업 재개 시 실행할 명령어들

### 1. 환경 설정 (필수)
```bash
# AWS CLI 및 kubectl 설정 확인
aws eks update-kubeconfig --region ap-northeast-1 --name eks-dev-cluster

# 현재 디렉토리 확인
cd /mnt/c/Users/DSO20/Desktop/eks_test
```

### 2. 상태 확인
```bash
# 클러스터 및 파드 상태 확인
kubectl get nodes
kubectl get pods -l app=jjikgeo-frontend
kubectl get svc

# ALB Controller 상태 확인
kubectl get pods -n kube-system | grep aws-load-balancer
```

### 3. 웹사이트 접근 (즉시 사용 가능)
```bash
# 포트 포워딩 시작 (백그라운드)
nohup kubectl port-forward --address 0.0.0.0 service/jjikgeo-frontend-service 8080:80 > /tmp/port-forward.log 2>&1 &

# 브라우저에서 접근: http://localhost:8080
```

### 4. LoadBalancer 상태 확인
```bash
# LoadBalancer 서비스 상태
kubectl get svc jjikgeo-frontend-lb

# Ingress 상태
kubectl get ingress jjikgeo-frontend-ingress

# AWS LoadBalancer 확인
aws elbv2 describe-load-balancers --region ap-northeast-1
```

## 🔧 문제 해결

### 포트 포워딩이 안 될 때
```bash
# 기존 프로세스 종료
pkill -f "kubectl port-forward"

# 다시 시작
kubectl port-forward --address 0.0.0.0 service/jjikgeo-frontend-service 8080:80
```

### LoadBalancer 권한 문제 해결
```bash
# ALB Controller 로그 확인
kubectl logs -n kube-system -l app.kubernetes.io/name=aws-load-balancer-controller

# ServiceAccount 확인
kubectl get serviceaccount -n kube-system aws-load-balancer-controller -o yaml
```

## 📞 현재 접근 정보
- **웹사이트**: http://localhost:8080
- **클러스터**: eks-dev-cluster
- **Bastion Host**: 54.64.12.91
- **프론트엔드 파드**: 2개 실행 중
