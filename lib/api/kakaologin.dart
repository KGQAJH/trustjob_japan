import 'package:flutter/material.dart';
import 'package:kakao_flutter_sdk_auth/kakao_flutter_sdk_auth.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

class KakaoLoginService {
  Future<void> loginWithKakao(BuildContext context) async {
    try {
      // 카카오톡 설치 여부 확인
      bool kakaoTalkInstalled = await isKakaoTalkInstalled();

      // 카카오톡 또는 계정으로 로그인
      OAuthToken token = kakaoTalkInstalled
          ? await UserApi.instance.loginWithKakaoTalk()
          : await UserApi.instance.loginWithKakaoAccount();

      // 사용자 정보 가져오기
      User user = await UserApi.instance.me();
      print('카카오 로그인 성공: ${user.kakaoAccount?.profile?.nickname}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('카카오 로그인 성공: ${user.kakaoAccount?.profile?.nickname}'),
        ),
      );
    } catch (error) {
      print('카카오 로그인 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('카카오 로그인 실패: $error')),
      );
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
