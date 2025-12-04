# QA 서버 정보

## 서버 정보

### API 서버
- **IP 주소**: `52.79.203.61`
- **API URL**: `https://52.79.203.61`
- **참고**: HTTPS 인증서가 없는 경우 `http://52.79.203.61` 사용 가능

### 데이터베이스
- **RDS 엔드포인트**: `trustjob-test-db.cv6y2yi2eg5b.ap-northeast-2.rds.amazonaws.com`
- **리전**: `ap-northeast-2` (서울)
- **데이터베이스명**: `trustjob-test-db` (추정)

## 브랜치 정보

- **QA 브랜치**: `qa`
- **기본 브랜치**: `main` (Production)

## 빌드 및 실행

### QA 환경 빌드
```bash
# Android
flutter build apk --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61

# iOS
flutter build ios --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61
```

### QA 환경 실행
```bash
flutter run --release --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://52.79.203.61
```

## 주의사항

1. **HTTPS 인증서**: IP 주소로 직접 접근하는 경우 SSL 인증서 오류가 발생할 수 있습니다. 
   - 개발/테스트 환경에서는 `http://` 사용 고려
   - 또는 도메인을 설정하여 SSL 인증서 적용 권장

2. **방화벽**: QA 서버의 방화벽 설정 확인 필요

3. **데이터베이스 접근**: RDS는 보안 그룹 설정에 따라 접근이 제한될 수 있습니다.

