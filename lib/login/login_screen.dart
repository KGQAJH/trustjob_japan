import 'package:flutter/material.dart';
import 'fixed_bar.dart';
import 'header.dart';
import 'ad_banner.dart';
import 'login_form.dart';
import 'sns_login.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 680),
          child: const Column(
            children: [
              FixedBar(),
              Header(),
              AdBanner(),
              LoginForm(),
              SnsLogin(),
            ],
          ),
        ),
      ),
    );
  }
}
