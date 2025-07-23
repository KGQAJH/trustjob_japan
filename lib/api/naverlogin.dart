// lib/api/naverlogin.dart

import 'package:flutter/material.dart';
import 'package:flutter_naver_login/flutter_naver_login.dart';
import 'package:flutter_naver_login/interface/types/naver_login_result.dart';
import 'package:flutter_naver_login/interface/types/naver_token.dart';
import 'package:flutter_naver_login/interface/types/naver_account_result.dart';
import 'package:flutter_naver_login/interface/types/naver_login_status.dart';
import 'package:trustjob/match_card_all_list.dart';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform, kIsWeb;

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class NaverLoginService {
  /// 네이버 로그인
  Future<String?> loginWithNaver(BuildContext context) async {
    /* ───────── 지원 플랫폼 확인 ───────── */
    final bool _isMobile = (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);
    if (kIsWeb || !_isMobile) {
      _showSnackBar(context, '네이버 로그인은 모바일(Android/iOS)에서만 지원됩니다.');
      return null;
    }
    try {
      final NaverLoginResult loginResult = await FlutterNaverLogin.logIn();
      debugPrint('[NAVER] loginResult.status=${loginResult.status}, '
          'errorMessage=${loginResult.errorMessage}');

      if (loginResult.status == NaverLoginStatus.loggedIn) {
        final NaverToken token =
            await FlutterNaverLogin.getCurrentAccessToken();
        final NaverAccountResult? acc =
            await FlutterNaverLogin.getCurrentAccount();

        final String naverId = acc?.id ?? '';
        final String name = acc?.name ?? '';
        final String mobile = acc?.mobile ?? '';

        debugPrint('[NAVER] id=$naverId, name=$name, mobile=$mobile');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('네이버 로그인 성공: $name')),
        );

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
                'snsId': naverId,
                'naverId': naverId,
                'name': name,
                'mobile': mobile,
              },
            );
            return token.accessToken;
          } else {
            final prefs = await SharedPreferences.getInstance();
            final String userId = data['user']['userId']?.toString() ?? '-1';
            final bool hasEducation = data['user']['hasEducation'] ?? false;
            final bool hasCareer = data['user']['hasCareer'] ?? false;

            await prefs.setString('userId', userId);
            await prefs.setString('currentUserType', 'user'); // 🔹추가

            if (!hasEducation || !hasCareer) {
              Navigator.pushReplacementNamed(context, '/career_user_input_0');
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => MatchCardAllList(
                    title: '내 모든 매칭 리스트',
                    userId: userId,
                    currentUserType: 'user',
                  ),
                ),
              );
            }
          }
          return token.accessToken;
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

  /// 로그아웃
  Future<void> logoutFromNaver(BuildContext context) async {
    try {
      final NaverLoginResult result = await FlutterNaverLogin.logOut();
      if (result.status == NaverLoginStatus.loggedOut) {
        debugPrint('네이버 로그아웃 완료');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('네이버 로그아웃 성공')),
        );
      }
    } catch (error) {
      debugPrint('네이버 로그아웃 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('네이버 로그아웃 실패: $error')),
      );
    }
  }

  /// 현재 로그인된 계정 정보
  Future<NaverAccountResult?> getCurrentAccount() async {
    try {
      final NaverAccountResult? acc =
          await FlutterNaverLogin.getCurrentAccount();
      if (acc != null) {
        debugPrint(
            '[NAVER][getCurrentAccount] id=${acc.id}, name=${acc.name}, mobile=${acc.mobile}');
      }
      return acc;
    } catch (_) {
      return null;
    }
  }

  void _showSnackBar(BuildContext ctx, String msg) =>
      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
}
