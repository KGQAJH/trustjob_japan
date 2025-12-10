/// TrustJob 앱 환경 설정
///
/// 빌드 시 --dart-define으로 환경변수를 전달합니다.
/// 예: flutter build apk --dart-define=API_BASE_URL=http://52.79.203.61:3000
///
/// QA 환경에서는 main_qa.dart에서 AppConfigOverride.setOverride()로 직접 설정합니다.

/// 환경 설정 오버라이드 클래스
class AppConfigOverride {
  static String? _apiBaseUrl;
  static String? _environment;

  static void setOverride({String? apiBaseUrl, String? environment}) {
    _apiBaseUrl = apiBaseUrl;
    _environment = environment;
  }

  static String? get apiBaseUrl => _apiBaseUrl;
  static String? get environment => _environment;
}

class AppConfig {
  // 환경 구분 (오버라이드 우선)
  static String get environment =>
      AppConfigOverride.environment ??
      const String.fromEnvironment(
        'ENVIRONMENT',
        defaultValue: 'production',
      );

  // API 서버 주소 (오버라이드 우선)
  static String get apiBaseUrl =>
      AppConfigOverride.apiBaseUrl ??
      const String.fromEnvironment(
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
