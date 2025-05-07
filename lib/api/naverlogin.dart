import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NaverLoginService {
  static const _platform = MethodChannel('com.need4u.jobting/naver_login');

  /// 네이버 로그인 메서드
  Future<String?> loginWithNaver(BuildContext context) async {
    try {
      // 네이버 클라이언트 정보 설정
      const String clientId = 'YOUR_CLIENT_ID';
      const String clientSecret = 'YOUR_CLIENT_SECRET';
      const String clientName = 'YOUR_APP_NAME';

      // 네이버 로그인 요청
      final String? accessToken =
          await _platform.invokeMethod('loginWithNaver', {
        'clientId': clientId,
        'clientSecret': clientSecret,
        'clientName': clientName,
      });

      if (accessToken != null) {
        // 로그인 성공
        return accessToken;
      } else {
        // 액세스 토큰 없음
        _showSnackBar(context, '네이버 로그인 실패: 액세스 토큰 없음');
        return null;
      }
    } on PlatformException catch (e) {
      // 네이버 로그인 오류 처리
      _showSnackBar(context, '네이버 로그인 오류: ${e.message}');
      return null;
    }
  }

  /// 네이버 로그아웃 메서드
  Future<void> logoutFromNaver(BuildContext context) async {
    try {
      await _platform.invokeMethod('logoutFromNaver');
      _showSnackBar(context, '네이버 로그아웃 성공');
    } on PlatformException catch (e) {
      // 로그아웃 오류 처리
      _showSnackBar(context, '네이버 로그아웃 오류: ${e.message}');
    }
  }

  /// 스낵바 표시 헬퍼 메서드
  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
