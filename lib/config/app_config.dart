/// TrustJob 앱 환경 설정
///
/// 빌드 시 --dart-define으로 환경변수를 전달합니다.
/// 예: flutter build apk --dart-define=API_BASE_URL=http://52.79.203.61:3000
class AppConfig {
  // 환경 구분
  static const String environment = String.fromEnvironment(
    'ENVIRONMENT',
    defaultValue: 'production',
  );

  // API 서버 주소
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.itlab.io.kr',
  );

  // QA 환경 여부
  static bool get isQA => environment == 'qa';

  // 프로덕션 환경 여부
  static bool get isProduction => environment == 'production';

  // 개발 환경 여부
  static bool get isDevelopment => environment == 'development';

  // 디버그 로깅 활성화 여부
  static bool get enableDebugLogs => !isProduction;

  // 로깅 활성화 여부 (shouldLog 별칭)
  static bool get shouldLog => enableDebugLogs;
}
