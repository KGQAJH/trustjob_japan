// lib/api/naverlogin.dart

import 'package:flutter/material.dart';
import 'package:flutter_naver_login/flutter_naver_login.dart';
import 'package:flutter_naver_login/interface/types/naver_login_result.dart';
import 'package:flutter_naver_login/interface/types/naver_token.dart';
import 'package:flutter_naver_login/interface/types/naver_account_result.dart';
import 'package:flutter_naver_login/interface/types/naver_login_status.dart';
import 'package:trustjob/maching_card/user/match_card_all_list.dart';
import 'package:trustjob/input_data/user/0_upload_shape.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import 'package:trustjob/main_container.dart'; // ✅ 데일리 탭 이동을 위해 추가

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show MissingPluginException;

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';

class NaverLoginService {
  bool _busy = false; // ✅ 이중 클릭/중복 호출 방지

  /// 네이버 앱 설치 여부 확인 (외부에서 호출 가능)
  Future<bool> isNaverAppInstalled() async {
    try {
      // Android: 네이버 앱 패키지명 확인
      if (defaultTargetPlatform == TargetPlatform.android) {
        final uri = Uri.parse(
            'intent://naver.com#Intent;scheme=naversearchapp;package=com.nhn.android.search;end');
        return await canLaunchUrl(uri);
      }
      // iOS: URL Scheme 확인
      else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final uri = Uri.parse('naversearchapp://');
        return await canLaunchUrl(uri);
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// 네이버 로그인
  Future<String?> loginWithNaver(BuildContext context,
      {String memberType = 'user'}) async {
    /* ───────── 지원 플랫폼 확인 ───────── */
    final bool _isMobile = (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);
    if (kIsWeb || !_isMobile) {
      _showSnackBar(context, '네이버 로그인은 모바일(Android/iOS)에서만 지원됩니다.');
      return null;
    }
    if (_busy) {
      _showSnackBar(context, '처리 중입니다… 잠시만 기다려주세요.');
      return null;
    }
    _busy = true;

    try {
      final NaverLoginResult loginResult = await FlutterNaverLogin.logIn();

      if (loginResult.status == NaverLoginStatus.loggedIn) {
        final NaverToken token =
            await FlutterNaverLogin.getCurrentAccessToken();
        final NaverAccountResult? acc =
            await FlutterNaverLogin.getCurrentAccount();

        final String naverId = acc?.id ?? '';
        final String name = acc?.name ?? '';
        final String mobile = acc?.mobile ?? '';

        // 네이버 로그인 성공 (개인정보 로그 제거됨)

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('네이버 로그인 성공: $name')),
        );

        final String url =
            '${AppConfig.apiBaseUrl}/login_naver/check_naver_account';
        final response = await http.post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'naverId': naverId,
            'name': name,
            'mobile': mobile,
            'accessToken': token.accessToken, // ✅ Access Token 추가
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);

          if (data['isRegistered'] == false) {
            Navigator.pushReplacementNamed(
              context,
              '/account_tcu',
              arguments: {
                'type': memberType,
                'snsType': 'naver',
                'snsId': naverId,
                'naverId': naverId,
                'name': name,
                'mobile': mobile,
                'memberType': memberType,
                // ✅ 추가 정보 전달
                'email': acc?.email ?? '',
                'gender': acc?.gender ?? '', // 'M' 또는 'F'
                'birthday': acc?.birthday ?? '', // MM-DD 형식
                'birthYear': acc?.birthYear ?? '', // YYYY 형식 (출생연도)
              },
            );
            return token.accessToken;
          } else {
            // ✅ 이미 가입된 경우 - 계정 타입에 따라 분기 처리
            final prefs = await SharedPreferences.getInstance();
            final String accountType = data['accountType'] ?? 'user';

            if (accountType == 'corp') {
              // ✅ 기업 회원으로 가입된 경우
              final corpData = data['corp'] ?? {};
              final String corpId = corpData['corpId']?.toString() ?? '-1';
              final bool needsProof = data['needsProof'] ?? false;

              await prefs.setString('corpId', corpId);
              await prefs.setString('currentUserType', 'corp');
              await prefs.setBool('isLoggedIn', true);

              // 기업 회원 메인 화면으로 이동 (needsProof 여부와 상관없이)
              // proof_ok가 0이어도 로그인 후 프로필 입력 유도
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const MainContainer(
                    currentUserType: 'corp',
                    initialIndex: 0, // 데일리 탭
                  ),
                ),
              );
            } else {
              // ✅ 개인 회원으로 가입된 경우
              final userData = data['user'] ?? {};
              final String userId = userData['userId']?.toString() ?? '-1';

              await prefs.setString('userId', userId);
              await prefs.setString('currentUserType', 'user');
              await prefs.setBool('isLoggedIn', true);

              // 개인 회원 메인 화면으로 이동
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const MainContainer(
                    currentUserType: 'user',
                    initialIndex: 0, // 데일리 탭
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
        // 로그인 실패 시 간단한 메시지만 표시
        _showSnackBar(context, '네이버 로그인에 실패했습니다.');
        return null;
      }
    } on MissingPluginException catch (e, s) {
      debugPrintStack(stackTrace: s);
      _showSnackBar(context, '네이버 로그인에 실패했습니다.');
      return null;
    } catch (error, s) {
      debugPrintStack(stackTrace: s);
      _showSnackBar(context, '네이버 로그인에 실패했습니다.');
      return null;
    } finally {
      // ✅ 중요: 모든 경로에서 _busy 플래그 해제
      _busy = false;
    }
  }

  /// 로그아웃
  Future<void> logoutFromNaver(BuildContext context) async {
    try {
      final NaverLoginResult result = await FlutterNaverLogin.logOut();
      if (result.status == NaverLoginStatus.loggedOut) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('네이버 로그아웃 성공')),
        );
      }
    } on MissingPluginException catch (e, s) {
      _showSnackBar(context, '네이버 로그아웃에 실패했습니다.');
      return null;
    } catch (error, s) {
      _showSnackBar(context, '네이버 로그아웃에 실패했습니다.');
      return null;
    } finally {
      _busy = false;
    }
  }

  /// 현재 로그인된 계정 정보
  Future<NaverAccountResult?> getCurrentAccount() async {
    try {
      return await FlutterNaverLogin.getCurrentAccount();
    } catch (_) {
      return null;
    }
  }

  void _showSnackBar(BuildContext ctx, String msg) =>
      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
}
