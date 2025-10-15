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
        final uri = Uri.parse('intent://naver.com#Intent;scheme=naversearchapp;package=com.nhn.android.search;end');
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
  Future<String?> loginWithNaver(BuildContext context, {String memberType = 'user'}) async {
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
              memberType == 'corp' ? '/account_sns_corp_unified' : '/account_sns_unified',
              arguments: {
                'snsType': 'naver',
                'snsId': naverId,
                'naverId': naverId,
                'name': name,
                'mobile': mobile,
                'memberType': memberType,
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
        // ⚠️ 로그인 실패 시 네이버 앱 설치 안내
        if (defaultTargetPlatform == TargetPlatform.android) {
          _showSnackBar(
            context,
            '네이버 로그인 실패\n\n'
            '네이버 앱이 설치되지 않은 경우 브라우저 로그인이 작동하지 않을 수 있습니다.\n'
            '네이버 앱을 설치한 후 다시 시도해주세요.',
          );
        } else {
          _showSnackBar(context, '네이버 로그인 취소 또는 실패');
        }
        return null;
      }
    } on MissingPluginException catch (e, s) {
      debugPrint('네이버 로그인 MissingPluginException: $e');
      debugPrintStack(stackTrace: s);
      _showSnackBar(
        context,
        '네이버 로그인 플러그인 설정 오류\n\n해결 방법:\n'
        '1. 앱 완전 종료 후 재실행\n'
        '2. flutter clean && flutter pub get\n'
        '3. iOS: cd ios && pod install\n'
        '4. Android: cd android && ./gradlew clean\n'
        '5. Info.plist 설정 확인\n'
        '6. 실제 디바이스에서 테스트',
      );
      return null;
    } catch (error, s) {
      debugPrint('네이버 로그인 일반 오류: $error');
      debugPrintStack(stackTrace: s);
      _showSnackBar(context, '네이버 로그인 실패: $error');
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
      // ✅ 플러그인 미등록 시 명확한 안내
      debugPrint('네이버 로그인 MissingPluginException: $e');
      debugPrintStack(stackTrace: s);
      _showSnackBar(
        context,
        '플러그인이 앱에 등록되지 않았습니다.\n'
        '① 앱을 완전 종료 후 재실행(핫리로드 X)\n'
        '② iOS: pod install 재실행\n'
        '③ Android: gradle clean 후 재빌드\n'
        '④ 웹/데스크톱이 아닌 실제 iOS/Android에서 실행',
      );
      return null;
    } catch (error, s) {
      debugPrint('네이버 로그인 오류: $error');
      debugPrintStack(stackTrace: s);
      _showSnackBar(context, '네이버 로그인 실패: $error');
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
