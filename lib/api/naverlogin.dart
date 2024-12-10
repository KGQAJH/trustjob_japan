import 'package:flutter/material.dart';
import 'package:flutter_naver_login/flutter_naver_login.dart';

class NaverLoginService {
  Future<void> loginWithNaver(BuildContext context) async {
    try {
      // 기존 세션 및 토큰 삭제
      //await FlutterNaverLogin.logOutAndDeleteToken();

      // 새로운 로그인 시도
      NaverLoginResult result = await FlutterNaverLogin.logIn();

      if (result.status == NaverLoginStatus.loggedIn) {
        print('AccessToken: ${result.accessToken}');
        print('User ID: ${result.account.id}');
        print('Email: ${result.account.email}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('네이버 로그인 성공: ${result.account.nickname}')),
        );
      } else {
        print('네이버 로그인 실패: ${result.status}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('네이버 로그인 실패: ${result.status}')),
        );
      }
    } catch (error) {
      print('네이버 로그인 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('네이버 로그인 오류: $error')),
      );
    }
  }

  Future<void> logoutFromNaver(BuildContext context) async {
    try {
      await FlutterNaverLogin.logOutAndDeleteToken();
      print('네이버 로그아웃 및 토큰 삭제 완료');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('네이버 로그아웃 성공')),
      );
    } catch (error) {
      print('네이버 로그아웃 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('네이버 로그아웃 오류: $error')),
      );
    }
  }
}
