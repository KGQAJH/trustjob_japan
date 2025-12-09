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
      debugPrint('네이버 앱 설치 확인 실패: $e');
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

        // ✅ NaverAccountResult 객체 전체 출력 (디버깅용)
        debugPrint('🔍 [네이버] NaverAccountResult 전체 객체:');
        debugPrint('acc.toString(): $acc');

        // ✅ 네이버 로그인 수집 정보 전체 로그
        debugPrint('========================================');
        debugPrint('🔵 [네이버 로그인] 수집된 정보:');
        debugPrint('========================================');
        debugPrint('ID (고유값): $naverId');
        debugPrint('이름 (name): $name');
        debugPrint('휴대폰 번호 (mobile): $mobile');
        debugPrint('이메일 (email): ${acc?.email ?? '(수집되지 않음)'}');
        debugPrint('닉네임 (nickname): ${acc?.nickname ?? '(수집되지 않음)'}');
        debugPrint('성별 (gender): ${acc?.gender ?? '(수집되지 않음)'}');
        debugPrint('출생연도 (birthYear): ${acc?.birthYear ?? '(수집되지 않음)'}');
        debugPrint('생일 (birthday): ${acc?.birthday ?? '(수집되지 않음)'}');
        debugPrint('나이대 (age): ${acc?.age ?? '(수집되지 않음)'}');
        debugPrint('프로필 이미지: ${acc?.profileImage ?? '(수집되지 않음)'}');
        debugPrint('========================================');
        debugPrint('Access Token: ${token.accessToken}');
        debugPrint('Token Type: ${token.tokenType}');
        debugPrint('========================================');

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
            final prefs = await SharedPreferences.getInstance();
            final String userId = data['user']['userId']?.toString() ?? '-1';
            final bool hasEducation = data['user']['hasEducation'] ?? false;
            final bool hasCareer = data['user']['hasCareer'] ?? false;

            await prefs.setString('userId', userId);
            await prefs.setString('currentUserType', 'user');
            await prefs.setBool('isLoggedIn', true); // ✅ 로그인 상태 저장

            if (!hasEducation || !hasCareer) {
              // ✅ 경력/학력 미입력 시 MaterialPageRoute 사용
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const UserCareerImage(userId: ''),
                ),
              );
            } else {
              // ✅ 경력/학력 완료 시 홈 화면으로 이동
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => MatchCardAllList(
                    title: '데일리',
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
        // 로그인 실패 시 간단한 메시지만 표시
        _showSnackBar(context, '네이버 로그인에 실패했습니다.');
        return null;
      }
    } on MissingPluginException catch (e, s) {
      debugPrint('네이버 로그인 MissingPluginException: $e');
      debugPrintStack(stackTrace: s);
      _showSnackBar(context, '네이버 로그인에 실패했습니다.');
      return null;
    } catch (error, s) {
      debugPrint('네이버 로그인 일반 오류: $error');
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
        debugPrint('네이버 로그아웃 완료');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('네이버 로그아웃 성공')),
        );
      }
    } on MissingPluginException catch (e, s) {
      debugPrint('네이버 로그아웃 MissingPluginException: $e');
      debugPrintStack(stackTrace: s);
      _showSnackBar(context, '네이버 로그아웃에 실패했습니다.');
      return null;
    } catch (error, s) {
      debugPrint('네이버 로그아웃 오류: $error');
      debugPrintStack(stackTrace: s);
      _showSnackBar(context, '네이버 로그아웃에 실패했습니다.');
      return null;
    } finally {
      _busy = false;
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
