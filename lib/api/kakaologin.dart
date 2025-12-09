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

class KakaoLoginService {
  bool _busy = false;

  Future<bool> isKakaoTalkInstalledPublic() async {
    try {
      return await isKakaoTalkInstalled();
    } catch (e) {
      debugPrint('카카오톡 설치 확인 실패: $e');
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
          debugPrint('⏱ 카카오톡 로그인 지연 → 웹 OAuth로 전환');
          token = await UserApi.instance
              .loginWithKakaoAccount()
              .timeout(const Duration(seconds: 20));
        } on KakaoAuthException catch (e) {
          final err = e.error.toString().toLowerCase();
          if (err.contains('cancel')) {
            debugPrint('⚠️ 사용자가 로그인 취소');
            return;
          }
          debugPrint('⚠️ 카카오톡 로그인 실패 → 웹 OAuth로 전환');
          token = await UserApi.instance
              .loginWithKakaoAccount()
              .timeout(const Duration(seconds: 20));
        } catch (e) {
          debugPrint('⚠️ 기타 오류 → 웹 OAuth로 전환: $e');
          token = await UserApi.instance
              .loginWithKakaoAccount()
              .timeout(const Duration(seconds: 20));
        }
      } else {
        debugPrint('📱 카카오톡 미설치 → 웹 OAuth 로그인 시작');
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

      // ✅ 카카오 로그인 수집 정보 전체 로그
      debugPrint('========================================');
      debugPrint('🟡 [카카오 로그인] 수집된 정보:');
      debugPrint('========================================');
      debugPrint('ID (고유값): $kakaoId');
      debugPrint('닉네임 (nickname): ${nickname ?? '(수집되지 않음)'}');
      debugPrint('이름 (name): ${name ?? '(수집되지 않음)'}');
      debugPrint('성별 (gender): ${gender ?? '(수집되지 않음)'}');
      debugPrint('출생연도 (birthyear): ${birthyear ?? '(수집되지 않음)'}');
      debugPrint('생일 (birthday): ${user.kakaoAccount?.birthday ?? '(수집되지 않음)'}');
      debugPrint('이메일 (email): ${user.kakaoAccount?.email ?? '(수집되지 않음)'}');
      debugPrint('휴대폰 번호 (phoneNumber): ${user.kakaoAccount?.phoneNumber ?? '(수집되지 않음)'}');
      debugPrint('나이대 (ageRange): ${user.kakaoAccount?.ageRange ?? '(수집되지 않음)'}');
      debugPrint('프로필 이미지 URL: ${user.kakaoAccount?.profile?.profileImageUrl ?? '(수집되지 않음)'}');
      debugPrint('썸네일 이미지 URL: ${user.kakaoAccount?.profile?.thumbnailImageUrl ?? '(수집되지 않음)'}');
      debugPrint('이메일 인증 여부: ${user.kakaoAccount?.isEmailValid ?? '(수집되지 않음)'}');
      debugPrint('이메일 수신 동의: ${user.kakaoAccount?.isEmailVerified ?? '(수집되지 않음)'}');
      debugPrint('========================================');
      debugPrint('Access Token: $kakaoAccessToken');
      debugPrint('========================================');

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
          final prefs = await SharedPreferences.getInstance();
          final String userId =
              responseData['user']['userId']?.toString() ?? '-1';
          final bool hasEducation =
              responseData['user']['hasEducation'] ?? false;
          final bool hasCareer = responseData['user']['hasCareer'] ?? false;

          await prefs.setString('userId', userId);
          await prefs.setString('currentUserType', 'user');
          await prefs.setBool('isLoggedIn', true); // ✅ 로그인 상태 저장
          await prefs.setStringList('unblinded_$userId', <String>[]);

          if (!hasEducation || !hasCareer) {
            // ✅ 경력/학력 미입력 시 MaterialPageRoute 사용
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const UserCareerImage(userId: ''),
              ),
            );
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
      } else {
        debugPrint('❌ 서버 오류: ${response.statusCode}');
      }
    } catch (error) {
      debugPrint('❌ 로그인 오류: $error');
    } finally {
      _busy = false;
    }
  }

  Future<void> logoutFromKakao(BuildContext context) async {
    try {
      await UserApi.instance.logout();
      debugPrint('✅ 카카오 로그아웃 완료');
    } catch (error) {
      debugPrint('❌ 카카오 로그아웃 오류: $error');
    }
  }
}
