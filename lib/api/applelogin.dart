import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AppleLoginService {
  Future<void> signInWithApple(BuildContext context) async {
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      // Apple 로그인 성공 시 처리
      debugPrint('User ID: ${credential.userIdentifier}');
      debugPrint('Email: ${credential.email}');
      debugPrint('Name: ${credential.givenName} ${credential.familyName}');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('애플 로그인 성공: ${credential.userIdentifier}')),
      );
    } catch (error) {
      // Apple 로그인 실패 시 처리
      debugPrint('애플 로그인 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('애플 로그인 실패: $error')),
      );
    }
  }
}
