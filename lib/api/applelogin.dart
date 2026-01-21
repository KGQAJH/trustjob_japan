import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/maching_card/user/match_card_all_list.dart';
import 'package:trustjob/input_data/user/0_upload_shape.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import 'package:trustjob/main_container.dart'; // ✅ 데일리 탭 이동을 위해 추가

class AppleLoginService {
  Future<void> loginWithApple(BuildContext context, {String memberType = 'user'}) async {
    try {
      // 1) Apple 로그인 요청
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Apple 로그인 시간이 초과되었습니다. 다시 시도해주세요.');
        },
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
      final String? email = credential.email; // null 가능("Hide My Email" 등)
      final String? givenName = credential.givenName;
      final String? familyName = credential.familyName;
      final String? userIdentifier = credential.userIdentifier; // Apple 고유 식별자
      final String identityToken = credential.identityToken ?? '';
      final String? authorizationCode = credential.authorizationCode;

      // 애플 로그인 성공 (개인정보 로그 제거됨)

      // userIdentifier는 null이 거의 없으나 혹시 대비
      if (userIdentifier == null || userIdentifier.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Apple userIdentifier가 없습니다.')),
        );
        return;
      }

      // 3) 서버로 token/사용자 정보 전달 → 가입 여부 조회 (Google 예시와 유사한 흐름)
      final String url =
          '${AppConfig.apiBaseUrl}/login_apple/check_apple_account';

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userIdentifier': userIdentifier,
          'identityToken': identityToken,
        }),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('서버 연결 시간이 초과되었습니다. 네트워크 연결을 확인해주세요.');
        },
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final bool isRegistered = responseData['isRegistered'] ?? false;

        if (!isRegistered) {
          // 가입 이력 없음 → 회원가입 페이지로
          Navigator.pushReplacementNamed(
            context,
            '/account_tcu',
            arguments: {
              'type': memberType,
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
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('서버 오류: ${response.statusCode}')),
        );
      }
    } on SignInWithAppleAuthorizationException catch (e) {
      // Apple 로그인 특정 예외 처리
      if (e.code == AuthorizationErrorCode.canceled) {
        // 사용자가 취소한 경우 - 조용히 처리
        return;
      } else if (e.code == AuthorizationErrorCode.failed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Apple 로그인에 실패했습니다. 다시 시도해주세요.')),
        );
      } else if (e.code == AuthorizationErrorCode.invalidResponse) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Apple 서버로부터 잘못된 응답을 받았습니다.')),
        );
      } else if (e.code == AuthorizationErrorCode.notHandled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Apple 로그인 처리 중 오류가 발생했습니다.')),
        );
      } else if (e.code == AuthorizationErrorCode.unknown) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('알 수 없는 오류가 발생했습니다.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Apple 로그인 오류: ${e.message}')),
        );
      }
    } catch (error) {
      // 사용자에게 더 친절한 에러 메시지 제공
      String errorMessage = 'Apple 로그인 실패';
      if (error.toString().contains('timeout') || error.toString().contains('시간')) {
        errorMessage = '네트워크 연결이 불안정합니다. 다시 시도해주세요.';
      } else if (error.toString().contains('network') || error.toString().contains('연결')) {
        errorMessage = '네트워크 연결을 확인해주세요.';
      } else if (error.toString().contains('서버')) {
        errorMessage = '서버 연결에 실패했습니다. 잠시 후 다시 시도해주세요.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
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
      // 로그아웃 오류 (로그 제거됨)
    }
  }
}
