// lib/api/naverlogin.dart
import 'package:flutter/material.dart';
import 'package:flutter_naver_login/flutter_naver_login.dart';

/// 네이버 로그인 전용 서비스 (flutter_naver_login 2.0.x 대응)
class NaverLoginService {
  /// ─────────────────────────────────────────────
  /// 네이버 로그인
  ///   성공 시 accessToken(문자열) 반환
  ///   실패·취소 시 null 반환
  /// ─────────────────────────────────────────────
  Future<String?> loginWithNaver(BuildContext context) async {
    try {
      // ① 네이버 로그인 SDK 호출
      final NaverLoginResult loginResult = await FlutterNaverLogin.logIn();

      if (loginResult.status == NaverLoginStatus.loggedIn) {
        // ② 현재 토큰 가져오기 (getter)
        final NaverAccessToken token =
            await FlutterNaverLogin.currentAccessToken;

        return token.accessToken; // 토큰 문자열
      } else {
        _showSnackBar(context, '네이버 로그인 실패: ${loginResult.errorMessage}');
        return null;
      }
    } catch (e) {
      _showSnackBar(context, '네이버 로그인 예외: $e');
      return null;
    }
  }

  /// ─────────────────────────────────────────────
  /// 네이버 로그아웃
  /// ─────────────────────────────────────────────
  Future<void> logoutFromNaver(BuildContext context) async {
    try {
      await FlutterNaverLogin.logOut();
      _showSnackBar(context, '네이버 로그아웃 성공');
    } catch (e) {
      _showSnackBar(context, '네이버 로그아웃 예외: $e');
    }
  }

  /// ─────────────────────────────────────────────
  /// (옵션) 현재 로그인된 네이버 계정 정보 가져오기
  /// ─────────────────────────────────────────────
  Future<NaverAccountResult?> getCurrentAccount() async {
    try {
      return await FlutterNaverLogin.currentAccount();
    } catch (_) {
      return null; // 로그인 안 됨·토큰 만료 등
    }
  }

  /* ─────────────────────────────────────────────
   * 공용 스낵바 헬퍼
   * ──────────────────────────────────────────── */
  void _showSnackBar(BuildContext ctx, String msg) =>
      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
}
