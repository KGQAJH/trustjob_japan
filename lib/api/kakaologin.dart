import 'package:flutter/material.dart';
import 'package:kakao_flutter_sdk_auth/kakao_flutter_sdk_auth.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'dart:convert';
import 'dart:async'; // ✅ TimeoutException을 위해 추가
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/match_card_all_list.dart';

class KakaoLoginService {
  bool _busy = false; // ✅ 이중 클릭/중복 호출 방지

  Future<void> loginWithKakao(BuildContext context, {String memberType = 'user'}) async {
    // ✅ 중복 호출 방지
    if (_busy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('처리 중입니다... 잠시만 기다려주세요.')),
      );
      return;
    }
    _busy = true;

    try {
      bool isInstalled = await isKakaoTalkInstalled();

      // 1. 로그인 (타임아웃 30초 추가)
      OAuthToken token = await Future.any([
        isInstalled
            ? UserApi.instance.loginWithKakaoTalk()
            : UserApi.instance.loginWithKakaoAccount(),
        Future.delayed(const Duration(seconds: 30), () {
          throw TimeoutException('카카오 로그인 타임아웃 (30초)');
        }),
      ]) as OAuthToken;

      // 2. 사용자 정보 가져오기
      User user = await UserApi.instance.me();
      final String? nickname = user.kakaoAccount?.profile?.nickname;
      final String? name = user.kakaoAccount?.name;
      final String? gender = user.kakaoAccount?.gender?.name;
      final String? birthyear = user.kakaoAccount?.birthyear;
      final String kakaoId = user.id.toString(); // 항상 제공됨
      final String kakaoAccessToken = token.accessToken;

      // 카카오 정보 가져오기
      print("카카오 로그인 성공:");
      print("닉네임: $nickname");
      print("이름: $name");
      print("성별: $gender");
      print("출생연도: $birthyear");
      print("카카오 ID: $kakaoId");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('카카오 로그인 성공: $nickname')),
      );

      // 3. 서버로 가입 여부 조회 요청
      const String url =
          'http://15.165.253.125:3000/login_kakao/check_kakao_account';

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nickname': nickname, // 꼭 포함
          'kakaoId': kakaoId, // 꼭 포함
          'name': name,
          'gender': gender,
          'birthyear': birthyear,
        }),
      );

      // 4. 응답 처리
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['isRegistered'] == false) {
          // 가입 이력 없음 → account_sns 이동
          Navigator.pushReplacementNamed(
            context,
            memberType == 'corp' ? '/account_sns_corp_unified' : '/account_sns_unified',
            arguments: {
              'googleDisplayName': nickname ?? '',
              'snsType': 'kakao',
              'snsId': kakaoId,
              'name': nickname ?? '',
              'memberType': memberType,
            },
          );
        } else {
          // 가입됨 → 로그인 처리
          final prefs = await SharedPreferences.getInstance();
          final String userId =
              responseData['user']['userId']?.toString() ?? '-1';
          final bool hasEducation =
              responseData['user']['hasEducation'] ?? false;
          final bool hasCareer = responseData['user']['hasCareer'] ?? false;

          // ① userId 저장 (한 번만)
          await prefs.setString('userId', userId);
          debugPrint('[KAKAO] userId=$userId 저장 완료');

          await prefs.setString('currentUserType', 'user'); // 🔹추가

          // ② 첫 진입용 unblindedIds 초기화
          await prefs.setStringList('unblinded_$userId', <String>[]);
          debugPrint('[KAKAO] unblinded_$userId 초기화 완료');

          // ③ 학력·경력 입력 여부에 따라 분기
          if (!hasEducation || !hasCareer) {
            Navigator.pushReplacementNamed(context, '/career_user_input_0');
          } else {
            debugPrint('[KAKAO] 학력/경력 OK → match_card_all_list 이동');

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
    } on TimeoutException catch (e) {
      // ✅ 타임아웃 전용 에러 처리
      print('카카오 로그인 타임아웃: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('카카오 로그인 시간 초과\n\n웹뷰가 응답하지 않습니다.\n다시 시도해주세요.'),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (error) {
      print('카카오 로그인 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('카카오 로그인 실패: $error')),
      );
    } finally {
      // ✅ 중요: 모든 경로에서 _busy 플래그 해제
      _busy = false;
    }
  }

  Future<void> logoutFromKakao(BuildContext context) async {
    try {
      await UserApi.instance.logout();
      print('카카오 로그아웃 완료');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('카카오 로그아웃 성공')),
      );
    } catch (error) {
      print('카카오 로그아웃 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('카카오 로그아웃 실패: $error')),
      );
    }
  }
}
