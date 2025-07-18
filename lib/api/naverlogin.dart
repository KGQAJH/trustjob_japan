// lib/api/naverlogin.dart
import 'package:flutter/material.dart';
import 'package:flutter_naver_login/flutter_naver_login.dart';
import 'package:flutter_naver_login/interface/types/naver_login_result.dart';
import 'package:flutter_naver_login/interface/types/naver_account_result.dart';
import 'package:flutter_naver_login/interface/types/naver_token.dart';
import 'package:flutter_naver_login/interface/types/naver_login_status.dart';
import 'package:flutter_naver_login/flutter_naver_login_platform_interface.dart';
import 'package:flutter_naver_login/interface/types/naver_token.dart';
import 'package:flutter_naver_login/interface/types/naver_account_result.dart';


import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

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
      debugPrint('[NAVER] loginResult.status=${loginResult.status}, '
          'errorMessage=${loginResult.errorMessage}');

      if (loginResult.status == NaverLoginStatus.loggedIn) {
        // ② 토큰 & 프로필
        final NaverToken token = await FlutterNaverLoginPlatform.instance.getCurrentAccessToken();
        final NaverAccountResult acc = await FlutterNaverLoginPlatform.instance.getCurrentAccount();
        final String naverId = acc?.id ?? '';
        final String name = acc?.name ?? '';
        final String mobile = acc?.mobile ?? '';

        debugPrint('[NAVER] id=$naverId, name=$name, mobile=$mobile');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('네이버 로그인 성공: $name')),
        );

        // ③ 서버에 가입 여부 확인
        const String url =
            'http://15.165.253.125:3000/login_naver/check_naver_account';
        final response = await http.post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'naverId': naverId,
            'name': name,
            'mobile': mobile,
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);

          if (data['isRegistered'] == false) {
            Navigator.pushReplacementNamed(
              context,
              '/account_sns_naver',
              arguments: {
                'snsType': 'naver',
                'snsId': naverId, // 기존 키
                'naverId': naverId, // ✅ 백업 키도 함께 전달
                'name': name,
                'mobile': mobile,
              },
            );
            return token.accessToken; // ✅ 신규 가입 분기도 반환
          } else {
            final prefs = await SharedPreferences.getInstance();
            final String userId = data['user']['userId']?.toString() ?? '-1';
            final bool hasEducation = data['user']['hasEducation'] ?? false;
            final bool hasCareer = data['user']['hasCareer'] ?? false;

            await prefs.setString('userId', userId);

            if (!hasEducation || !hasCareer) {
              Navigator.pushReplacementNamed(context, '/career_user_input_0');
            } else {
              // ✅ userId를 직접 전달
              Navigator.pushReplacementNamed(
                context,
                '/match_card_all_list',
                // ✅ userId 뿐 아니라 한번에 필요한 값 모두 전달
                arguments: {
                  'userId': userId,
                  'unblindedIds': [], // 첫 진입 기본값
                },
              );
            }
          }
          return token.accessToken; // ✅ 성공 시 반환
        } else {
          _showSnackBar(context, '서버 오류: ${response.statusCode}');
          return null;
        }
      } else {
        _showSnackBar(context, '네이버 로그인 취소 또는 실패');
        return null;
      }
    } catch (e) {
      debugPrint('네이버 로그인 오류: $e');
      _showSnackBar(context, '네이버 로그인 실패: $e');
      return null;
    }
  }

  /// ─────────────────────────────────────────────
  /// 네이버 로그아웃
  /// ─────────────────────────────────────────────
  Future<void> logoutFromNaver(BuildContext context) async {
    try {
      await FlutterNaverLogin.logOut();
      print('네이버 로그아웃 완료');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('네이버 로그아웃 성공')),
      );
    } catch (error) {
      print('네이버 로그아웃 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('네이버 로그아웃 실패: $error')),
      );
    }
  }

  /// ─────────────────────────────────────────────
  /// (옵션) 현재 로그인된 네이버 계정 정보 가져오기
  /// ─────────────────────────────────────────────
  Future<NaverAccountResult?> getCurrentAccount() async {
    try {
      final acc = await FlutterNaverLoginPlatform.instance.getCurrentAccount(); // ✅ 수정된 라인
      if (acc != null) {
        debugPrint('[NAVER][getCurrentAccount] '
            'id=${acc.id}, nickname=${acc.nickname}, name=${acc.name}, '
            'email=${acc.email}, gender=${acc.gender}, age=${acc.age}, '
            //'birthday=${acc.birthday}, birthyear=${acc.birthyear}, '
            'mobile=${acc.mobile}, profileImage=${acc.profileImage}');
      } else {
        debugPrint('[NAVER][getCurrentAccount] null');
      }
      return acc;
    } catch (_) {
      return null;
    }
  }


/* ─────────────────────────────────────────────
   * 공용 스낵바 헬퍼
   * ──────────────────────────────────────────── */
  void _showSnackBar(BuildContext ctx, String msg) =>
      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
}
