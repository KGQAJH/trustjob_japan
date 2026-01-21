import 'package:flutter/material.dart';
import 'package:kakao_flutter_sdk_auth/kakao_flutter_sdk_auth.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/maching_card/user/match_card_all_list.dart';
import 'package:trustjob/input_data/user/0_upload_shape.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import 'package:trustjob/main_container.dart'; // ✅ 데일리 탭 이동을 위해 추가

class KakaoLoginService {
  bool _busy = false;

  Future<bool> isKakaoTalkInstalledPublic() async {
    try {
      return await isKakaoTalkInstalled();
    } catch (e) {
      return false;
    }
  }

  /// 카카오 로그인 (앱 우선 → 미설치 시 자동 웹 OAuth)
  Future<void> loginWithKakao(BuildContext context,
      {String memberType = 'user'}) async {
    if (_busy) return;
    _busy = true;

    try {
      final bool isInstalled = await isKakaoTalkInstalled();
      OAuthToken token;

      if (isInstalled) {
        try {
          token = await UserApi.instance
              .loginWithKakaoTalk()
              .timeout(const Duration(seconds: 20));
        } on TimeoutException catch (_) {
          token = await UserApi.instance
              .loginWithKakaoAccount()
              .timeout(const Duration(seconds: 20));
        } on KakaoAuthException catch (e) {
          final err = e.error.toString().toLowerCase();
          if (err.contains('cancel')) {
            return;
          }
          token = await UserApi.instance
              .loginWithKakaoAccount()
              .timeout(const Duration(seconds: 20));
        } catch (e) {
          token = await UserApi.instance
              .loginWithKakaoAccount()
              .timeout(const Duration(seconds: 20));
        }
      } else {
        token = await UserApi.instance
            .loginWithKakaoAccount()
            .timeout(const Duration(seconds: 20));
      }

      // ✅ 사용자 정보 가져오기
      User user = await UserApi.instance.me();
      final String? nickname = user.kakaoAccount?.profile?.nickname;
      final String? name = user.kakaoAccount?.name;
      final String? gender = user.kakaoAccount?.gender?.name;
      final String? birthyear = user.kakaoAccount?.birthyear;
      final String kakaoId = user.id.toString();
      final String kakaoAccessToken = token.accessToken;

      // 카카오 로그인 성공 (개인정보 로그 제거됨)

      // ✅ 서버로 가입 여부 조회
      final String url =
          '${AppConfig.apiBaseUrl}/login_kakao/check_kakao_account';

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nickname': nickname,
          'kakaoId': kakaoId,
          'name': name,
          'gender': gender,
          'birthyear': birthyear,
          'accessToken': kakaoAccessToken, // ✅ Access Token 추가
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['isRegistered'] == false) {
          Navigator.pushReplacementNamed(
            context,
            '/account_tcu',
            arguments: {
              'type': memberType,
              'googleDisplayName': nickname ?? '',
              'snsType': 'kakao',
              'snsId': kakaoId,
              'name': name ?? nickname ?? '', // 실명 우선, 없으면 닉네임
              'memberType': memberType,
              // ✅ 추가 정보 전달
              'email': user.kakaoAccount?.email ?? '',
              'gender': gender, // 'male' 또는 'female'
              'birthyear': birthyear ?? '',
              'birthday': user.kakaoAccount?.birthday ?? '', // MMDD 형식
              'phone': user.kakaoAccount?.phoneNumber ?? '',
            },
          );
        } else {
          // ✅ 이미 가입된 경우 - 계정 타입에 따라 분기 처리
          final prefs = await SharedPreferences.getInstance();
          final String accountType = responseData['accountType'] ?? 'user';

          if (accountType == 'corp') {
            // ✅ 기업 회원으로 가입된 경우
            final corpData = responseData['corp'] ?? {};
            final String corpId = corpData['corpId']?.toString() ?? '-1';
            final bool needsProof = responseData['needsProof'] ?? false;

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
            final userData = responseData['user'] ?? {};
            final String userId = userData['userId']?.toString() ?? '-1';

            await prefs.setString('userId', userId);
            await prefs.setString('currentUserType', 'user');
            await prefs.setBool('isLoggedIn', true);
            await prefs.setStringList('unblinded_$userId', <String>[]);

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
      }
    } catch (error) {
      // 로그인 오류 처리
    } finally {
      _busy = false;
    }
  }

  Future<void> logoutFromKakao(BuildContext context) async {
    try {
      await UserApi.instance.logout();
    } catch (error) {
      // 로그아웃 오류 처리
    } finally {
      _busy = false;
    }
  }
}
