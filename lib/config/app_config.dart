/// 앱 환경 설정 관리 클래스
/// 
/// Flavor 기반으로 환경을 자동 감지합니다.
/// Android: productFlavor (qa/real) 기반
/// iOS: Build Configuration 기반
/// 
/// 사용법:
///   - 빌드: flutter run --flavor=qa -t lib/main_qa.dart
///   - 코드에서: AppConfig.apiBaseUrl
class AppConfig {
  /// Flavor 감지 (Android/iOS 빌드 시 자동 설정)
  /// Android: --flavor=qa 또는 --flavor=real
  /// iOS: Build Configuration (QA/REAL)
  static const String _flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'real', // 기본값은 real (Production)
  );
  
  /// 현재 환경 (qa 또는 real)
  /// flavor 기반으로 자동 결정
  static String get environment {
    if (_flavor == 'qa') return 'qa';
    return 'real'; // real = production
  }
  
  /// API 베이스 URL
  /// 환경에 따라 자동 설정
  static String get apiBaseUrl {
    if (isQa) {
      return 'https://52.79.203.61'; // QA 서버
    }
    return 'https://api.itlab.io.kr'; // Production 서버
  }
  
  /// QA 환경 여부
  static bool get isQa => environment == 'qa';
  
  /// Production (Real) 환경 여부
  static bool get isReal => environment == 'real';
  
  /// 프로덕션 환경 여부 (real과 동일)
  static bool get isProd => isReal;
  
  /// 앱 이름 (환경별로 다를 수 있음)
  static String get appName {
    if (isQa) return '사잇 QA';
    return '사잇';
  }
  
  /// 디버그 모드 여부
  static bool get isDebugMode => !isProd;
  
  /// 로그 출력 여부 (QA 환경에서만)
  static bool get shouldLog => isQa;
  
  /// Firebase 프로젝트 ID (환경별)
  static String get firebaseProjectId {
    if (isQa) {
      // TODO: QA Firebase 프로젝트 ID로 변경 필요
      return 'saet-58e24-qa';
    }
    return 'saet-58e24'; // Production Firebase
  }
}

