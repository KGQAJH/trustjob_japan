import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleLoginService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'https://www.googleapis.com/auth/userinfo.profile',
    ],
  );

  Future<void> loginWithGoogle(BuildContext context) async {
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account != null) {
        final GoogleSignInAuthentication auth = await account.authentication;

        print('Google ID Token: ${auth.idToken}');
        print('Google Access Token: ${auth.accessToken}');
        print('Google User Email: ${account.email}');
        print('Google Display Name: ${account.displayName}');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Google 로그인 성공: ${account.displayName}'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google 로그인 취소됨')),
        );
      }
    } catch (error) {
      print('Google 로그인 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Google 로그인 실패: $error')),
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
