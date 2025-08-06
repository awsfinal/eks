# Jenkins CI/CD 파이프라인 가이드

## 🚀 빠른 시작

### 1. 전체 환경 배포
```bash
# 인프라 + Jenkins + CI/CD 파이프라인 한번에 배포
./scripts/deploy-with-jenkins.sh dev
```

### 2. Jenkins 개별 배포
```bash
# Jenkins만 배포
./scripts/deploy-jenkins.sh dev

# Jenkins 설정 정보 확인
./scripts/setup-jenkins.sh dev
```

## 📋 상세 설정 가이드

### Step 1: Jenkins 초기 설정

1. **Jenkins 웹 UI 접속**
   ```bash
   # ALB 주소 확인
   kubectl get ingress jenkins-ingress -n jenkins
   
   # 또는 포트 포워딩으로 로컬 접속
   kubectl port-forward -n jenkins svc/jenkins-service 8080:80
   ```

2. **초기 패스워드 입력**
   ```bash
   # 초기 패스워드 확인
   kubectl exec -n jenkins $(kubectl get pods -n jenkins -l app=jenkins -o jsonpath='{.items[0].metadata.name}') -- cat /var/jenkins_home/secrets/initialAdminPassword
   ```

3. **플러그인 설치**
   - Install suggested plugins 선택
   - 추가 플러그인 설치:
     - Docker Pipeline
     - Kubernetes
     - AWS Steps
     - Pipeline: AWS Steps
     - HTML Publisher
     - Blue Ocean (선택사항)

### Step 2: Jenkins 자격증명 설정

1. **Manage Jenkins > Manage Credentials > Global**

2. **AWS Credentials 추가**
   - Kind: AWS Credentials
   - ID: `aws-credentials`
   - Access Key ID: [Your AWS Access Key]
   - Secret Access Key: [Your AWS Secret Key]

3. **AWS Account ID 추가**
   - Kind: Secret text
   - ID: `aws-account-id`
   - Secret: [Your AWS Account ID]

4. **GitHub Token 추가** (Private Repository인 경우)
   - Kind: Secret text
   - ID: `github-token`
   - Secret: [Your GitHub Personal Access Token]

### Step 3: 파이프라인 Job 생성

1. **New Item > Pipeline**
2. **Job 이름**: `jjikgeo-frontend-pipeline`
3. **Pipeline 설정**:
   - Definition: Pipeline script from SCM
   - SCM: Git
   - Repository URL: `https://github.com/awsfinal/front.git`
   - Credentials: (필요시 GitHub token)
   - Branch: `*/main`
   - Script Path: `Jenkinsfile`

### Step 4: Jenkinsfile을 Repository에 추가

```bash
# Frontend repository에 Jenkinsfile 복사
cp frontend/Jenkinsfile /path/to/your/frontend/repo/
cd /path/to/your/frontend/repo/
git add Jenkinsfile
git commit -m "Add Jenkins CI/CD pipeline"
git push origin main
```

## 🔄 CI/CD 파이프라인 흐름

### 파이프라인 단계

1. **Checkout**: 소스코드 체크아웃
2. **Install Dependencies**: npm 의존성 설치
3. **Run Tests**: 단위 테스트 실행 및 커버리지 리포트
4. **Build Application**: React 앱 빌드
5. **Build Docker Image**: Docker 이미지 생성
6. **Push to ECR**: AWS ECR에 이미지 푸시
7. **Deploy to Kubernetes**: EKS 클러스터에 배포
8. **Integration Tests**: 배포된 앱 통합 테스트

### 트리거 조건

- **자동 트리거**: `main` 브랜치에 push 시
- **수동 트리거**: Jenkins 웹 UI에서 "Build Now"
- **Webhook**: GitHub webhook 설정 시 자동 트리거

## 🔧 고급 설정

### 1. Multi-branch Pipeline

```groovy
// Jenkinsfile에서 브랜치별 배포 환경 설정
def getEnvironment(branchName) {
    switch(branchName) {
        case 'main':
            return 'prod'
        case 'develop':
            return 'staging'
        default:
            return 'dev'
    }
}

environment {
    DEPLOY_ENV = getEnvironment(env.BRANCH_NAME)
    CLUSTER_NAME = "eks-${DEPLOY_ENV}-cluster"
}
```

### 2. Slack 알림 설정

```groovy
post {
    success {
        slackSend(
            color: 'good',
            message: "✅ Frontend deployment successful - Build #${BUILD_NUMBER}\nBranch: ${BRANCH_NAME}\nCommit: ${GIT_COMMIT_SHORT}"
        )
    }
    failure {
        slackSend(
            color: 'danger',
            message: "❌ Frontend deployment failed - Build #${BUILD_NUMBER}\nBranch: ${BRANCH_NAME}\nCommit: ${GIT_COMMIT_SHORT}"
        )
    }
}
```

### 3. 환경별 배포 승인

```groovy
stage('Deploy to Production') {
    when {
        branch 'main'
    }
    steps {
        script {
            def userInput = input(
                id: 'userInput',
                message: 'Deploy to Production?',
                parameters: [
                    choice(choices: ['Deploy', 'Abort'], description: 'Choose action', name: 'action')
                ]
            )
            if (userInput == 'Deploy') {
                // 프로덕션 배포 로직
            }
        }
    }
}
```

## 📊 모니터링 및 로그

### Jenkins 로그 확인
```bash
# Jenkins 컨테이너 로그
kubectl logs -n jenkins -l app=jenkins -f

# 특정 빌드 로그는 Jenkins 웹 UI에서 확인
```

### 배포된 애플리케이션 확인
```bash
# Pod 상태 확인
kubectl get pods -l app=jjikgeo-frontend

# 서비스 확인
kubectl get svc jjikgeo-frontend-service

# Ingress 확인 (ALB 주소)
kubectl get ingress jjikgeo-frontend-ingress

# 애플리케이션 로그
kubectl logs -l app=jjikgeo-frontend -f
```

## 🔒 보안 고려사항

### 1. Jenkins 보안
- 정기적인 플러그인 업데이트
- 강력한 관리자 패스워드 설정
- RBAC 권한 최소화
- SSL/TLS 인증서 적용

### 2. AWS 자격증명 보안
- IAM 역할 기반 인증 사용 권장
- 최소 권한 원칙 적용
- 정기적인 액세스 키 로테이션

### 3. Container 보안
- 베이스 이미지 정기 업데이트
- 취약점 스캔 도구 통합
- 비루트 사용자로 컨테이너 실행

## 🚨 트러블슈팅

### 1. Jenkins Pod 시작 실패
```bash
# Pod 상태 확인
kubectl describe pod -n jenkins -l app=jenkins

# 이벤트 확인
kubectl get events -n jenkins --sort-by=.metadata.creationTimestamp

# 스토리지 문제 확인
kubectl get pvc -n jenkins
```

### 2. Docker 빌드 실패
```bash
# Docker 소켓 권한 확인
kubectl exec -n jenkins <jenkins-pod> -- ls -la /var/run/docker.sock

# Docker 데몬 상태 확인
kubectl exec -n jenkins <jenkins-pod> -- docker version
```

### 3. ECR 푸시 실패
```bash
# AWS 자격증명 확인
kubectl exec -n jenkins <jenkins-pod> -- aws sts get-caller-identity

# ECR 로그인 테스트
kubectl exec -n jenkins <jenkins-pod> -- aws ecr get-login-password --region ap-northeast-1
```

### 4. Kubernetes 배포 실패
```bash
# kubectl 설정 확인
kubectl config current-context

# 클러스터 연결 확인
kubectl cluster-info

# 권한 확인
kubectl auth can-i create deployments
```

## 💡 최적화 팁

1. **빌드 시간 단축**
   - Docker 레이어 캐싱 활용
   - npm 캐시 활용
   - 병렬 빌드 설정

2. **리소스 최적화**
   - Jenkins agent 리소스 제한 설정
   - 빌드 후 정리 작업 자동화

3. **모니터링 강화**
   - 빌드 메트릭 수집
   - 알림 채널 다양화
   - 대시보드 구성

이제 Jenkins를 사용한 완전한 CI/CD 파이프라인이 준비되었습니다! 🚀
