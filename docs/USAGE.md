# 사용법 가이드

## 🚀 빠른 시작

### 1. 인프라 배포
```bash
# 개발 환경 배포
./scripts/deploy.sh dev

# 스테이징 환경 배포
./scripts/deploy.sh staging

# 프로덕션 환경 배포
./scripts/deploy.sh prod
```

### 2. RDS 관리
```bash
# RDS 상태 확인
./scripts/rds-control.sh status

# RDS 중지 (비용 절약)
./scripts/rds-control.sh stop

# RDS 시작
./scripts/rds-control.sh start
```

### 3. 인프라 삭제
```bash
# 개발 환경 삭제
./scripts/destroy.sh dev

# 스테이징 환경 삭제
./scripts/destroy.sh staging

# 프로덕션 환경 삭제
./scripts/destroy.sh prod
```

## 📋 주요 명령어

### Terraform 직접 사용
```bash
# 계획 확인
terraform plan -var-file="environments/dev/terraform.tfvars"

# 배포 실행
terraform apply -var-file="environments/dev/terraform.tfvars"

# 리소스 삭제
terraform destroy -var-file="environments/dev/terraform.tfvars"
```

### 출력값 확인
```bash
# 모든 출력값 확인
terraform output

# 특정 출력값 확인
terraform output rds_instance_endpoint
terraform output vpc_id
```

## 🔧 환경별 설정

각 환경의 설정은 `environments/<env>/terraform.tfvars` 파일에서 관리됩니다:

- `environments/dev/terraform.tfvars` - 개발 환경
- `environments/staging/terraform.tfvars` - 스테이징 환경  
- `environments/prod/terraform.tfvars` - 프로덕션 환경

## 💡 팁

1. **비용 절약**: 개발 환경의 RDS는 사용하지 않을 때 중지하세요
2. **보안**: 민감한 정보는 AWS Secrets Manager에 저장됩니다
3. **모니터링**: CloudWatch에서 리소스 상태를 확인할 수 있습니다
4. **백업**: RDS는 자동 백업이 설정되어 있습니다
