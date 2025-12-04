/// 앱 환경 설정 관리 클래스
/// 
/// 환경 변수를 통해 API 엔드포인트와 환경 정보를 관리합니다.
/// 사용법:
///   - 빌드 시: --dart-define=ENVIRONMENT=qa --dart-define=API_BASE_URL=https://qa-api.itlab.io.kr
///   - 코드에서: AppConfig.apiBaseUrl
class AppConfig {
  /// API 베이스 URL
  /// 기본값: https://api.itlab.io.kr (프로덕션)
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.itlab.io.kr',
  );
  
  /// 현재 환경 (dev, qa, prod)
  /// 기본값: prod
  static const String environment = String.fromEnvironment(
    'ENVIRONMENT',
    defaultValue: 'prod',
  );
  
  /// QA 환경 여부
  static bool get isQa => environment == 'qa';
  
  /// 프로덕션 환경 여부
  static bool get isProd => environment == 'prod';
  
  /// 개발 환경 여부
  static bool get isDev => environment == 'dev';
  
  /// 앱 이름 (환경별로 다를 수 있음)
  static String get appName {
    if (isQa) return '사잇 QA';
    if (isDev) return '사잇 Dev';
    return '사잇';
  }
  
  /// 디버그 모드 여부
  static bool get isDebugMode => !isProd;
  
  /// 로그 출력 여부 (QA/Dev 환경에서만)
  static bool get shouldLog => isQa || isDev;
}

