import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/account/sns/account_sns_apple.dart';
import 'package:trustjob/match_card_all_list.dart';
import 'package:trustjob/user_career_input_0.dart'; // ✅ 추가

class AppleLoginService {
  Future<void> loginWithApple(BuildContext context, {String memberType = 'user'}) async {
    try {
      // 1) Apple 로그인 요청
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      // 사용자가 로그인을 취소했는지 여부를 판별하기가 Google처럼 간단하지는 않지만,
      // try-catch에서 에러가 안 났다면 credential이 정상적으로 넘어온 것으로 간주
      if (credential == null) {
        // null 처리(애플 로그인 창 닫은 경우)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Apple 로그인 취소됨')),
        );
        return;
      }

      // 2) 필요한 정보(토큰, 이메일, 이름 등) 추출
      final String? email = credential.email; // null 가능(“Hide My Email” 등)
      final String? givenName = credential.givenName;
      final String? familyName = credential.familyName;
      final String? userIdentifier = credential.userIdentifier; // Apple 고유 식별자
      final String identityToken = credential.identityToken ?? '';

      debugPrint('Apple 로그인 성공');
      debugPrint('email: $email');
      debugPrint('givenName: $givenName');
      debugPrint('familyName: $familyName');
      debugPrint('userIdentifier: $userIdentifier');
      debugPrint('identityToken: $identityToken');

      // userIdentifier는 null이 거의 없으나 혹시 대비
      if (userIdentifier == null || userIdentifier.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Apple userIdentifier가 없습니다.')),
        );
        return;
      }

      // 3) 서버로 token/사용자 정보 전달 → 가입 여부 조회 (Google 예시와 유사한 흐름)
      const String url =
          'http://15.165.253.125:3000/login_apple/check_apple_account';
      // 위 URL은 예시입니다. 실제 서버 라우트에 맞춰 변경하세요.

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userIdentifier': userIdentifier,
          'identityToken': identityToken,
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final bool isRegistered = responseData['isRegistered'] ?? false;

        if (!isRegistered) {
          // 가입 이력 없음 → 회원가입 페이지로
          // 예: /account_sns_apple (Apple 전용 가입)
          debugPrint('이동 전 arguments.appleUid: ${credential.userIdentifier}');

          Navigator.pushReplacementNamed(
            context,
            memberType == 'corp' ? '/account_sns_corp_unified' : '/account_sns_unified',
            arguments: {
              'snsType': 'apple',
              'snsId': userIdentifier ?? '',
              'appleEmail': email ?? '',
              'appleDisplayName': '${givenName ?? ''} ${familyName ?? ''}'.trim(),
              'appleUid': userIdentifier ?? '',
              'name': '${givenName ?? ''} ${familyName ?? ''}'.trim(),
              'memberType': memberType,
            },
          );
        } else {
          // 이미 가입된 경우
          final prefs = await SharedPreferences.getInstance();
          final userData = responseData['user'] ?? {};
          final String userId = userData['userId']?.toString() ?? '-1';
          final bool hasEducation = userData['hasEducation'] ?? false;
          final bool hasCareer = userData['hasCareer'] ?? false;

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
            // 다 기재됨 → 홈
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('서버 오류: ${response.statusCode}')),
        );
      }
    } catch (error) {
      debugPrint('Apple 로그인 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Apple 로그인 실패: $error')),
      );
    }
  }

  Future<void> logoutFromApple(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('userId');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Apple 로그아웃 처리 완료')),
      );
    } catch (error) {
      debugPrint('Apple 로그아웃 오류: $error');
    }
  }
}
