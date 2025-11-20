import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/account/sns/account_sns.dart';
import 'package:trustjob/input_data/user/0_upload_shape.dart';
import 'package:trustjob/maching_card/user/match_card_all_list.dart';

class GoogleLoginService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'https://www.googleapis.com/auth/userinfo.profile',
    ],
  );

  Future<void> loginWithGoogle(BuildContext context, {String memberType = 'user'}) async {
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) {
        // 사용자가 구글 로그인 창에서 취소한 경우
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google 로그인 취소됨')),
        );
        return;
      }

      // 구글 계정 정보
      final GoogleSignInAuthentication auth = await account.authentication;
      final String email = account.email;
      final String displayName = account.displayName ?? '';
      final String googleIdToken = auth.idToken ?? '';
      final String googleAccessToken = auth.accessToken ?? '';
      final String? photoUrl = account.photoUrl;
      final String? id = account.id;

      // ✅ 구글 로그인 수집 정보 전체 로그
      debugPrint('========================================');
      debugPrint('🔴 [구글 로그인] 수집된 정보:');
      debugPrint('========================================');
      debugPrint('ID (고유값): ${id ?? '(수집되지 않음)'}');
      debugPrint('이메일 (email): $email');
      debugPrint('이름 (displayName): $displayName');
      debugPrint('프로필 사진 URL: ${photoUrl ?? '(수집되지 않음)'}');
      debugPrint('서버 인증 코드: ${account.serverAuthCode ?? '(수집되지 않음)'}');
      debugPrint('========================================');
      debugPrint('ID Token: $googleIdToken');
      debugPrint('Access Token: $googleAccessToken');
      debugPrint('========================================');

      // ---------------------------------------
      // 1) 서버로 가입 여부 조회 API 호출 (개인 회원)
      // ---------------------------------------
      const String url =
          'https://api.itlab.io.kr/login_google/check_google_account';

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'idToken': googleIdToken,
          'accessToken': googleAccessToken,
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        // ---------------------------------------
        // 2) 가입 이력이 없는 경우 → account_sns (구글 회원가입 폼)으로 이동
        // ---------------------------------------
        if (responseData['isRegistered'] == false) {
          Navigator.pushReplacementNamed(
            context,
            '/account_tcu',
            arguments: {
              'type': memberType,
              'snsType': 'google',
              'snsId': email,
              'googleEmail': email,
              'googleDisplayName': displayName,
              'name': displayName,
              'memberType': memberType,
            },
          );
        } else {
          // ---------------------------------------
          // 3) 이미 가입된 경우
          // ---------------------------------------
          final prefs = await SharedPreferences.getInstance();
          final String userId =
              responseData['user']['userId']?.toString() ?? '-1';
          final bool hasEducation =
              responseData['user']['hasEducation'] ?? false;
          final bool hasCareer = responseData['user']['hasCareer'] ?? false;

          // SharedPreferences 에 userId 저장
          await prefs.setString('userId', userId);
          await prefs.setString('currentUserType', 'user');
          await prefs.setBool('isLoggedIn', true); // ✅ 로그인 상태 저장

          // 4) 학력/경력 미기재 → UserCareerInput 페이지, 있으면 메인페이지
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
        // 서버 오류
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('서버 오류: ${response.statusCode}')),
        );
      }
    } catch (error) {
      print('Google 로그인 오류: $error');

      String errorMessage = 'Google 로그인 실패';
      if (error.toString().contains('ApiException: 10')) {
        errorMessage = 'Google 로그인 설정 오류\n에뮬레이터에서는 정상 작동하지 않을 수 있습니다.\n실제 디바이스에서 테스트해보세요.';
      } else if (error.toString().contains('network_error')) {
        errorMessage = '네트워크 연결을 확인해주세요.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  Future<void> logoutFromGoogle(BuildContext context) async {
    try {
      await _googleSignIn.signOut();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Google 로그아웃 성공')),
      );
    } catch (error) {
      print('Google 로그아웃 오류: $error');
    }
  }
}
