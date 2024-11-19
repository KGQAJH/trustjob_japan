import 'package:flutter/material.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'popup/popup_access.dart';
import 'popup/popup_noti.dart';
import 'popup/popup_login.dart';
import 'home.dart'; // HomeScreen
import 'signup.dart'; // SignUpScreen
import 'account.dart'; // AccountForm
import 'user_career_input.dart';

void main() {
  runApp(const FigmaToCodeApp());
}

class FigmaToCodeApp extends StatelessWidget {
  const FigmaToCodeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color.fromARGB(255, 18, 32, 47),
      ),
      initialRoute: '/loading', // 로딩 화면을 초기 화면으로 설정
      routes: {
        '/loading': (context) => const AppEntryScreen(), // 로딩 화면
        '/career_user':(context) => const UserCareerInput(), // 로딩 화면
        '/home': (context) => HomeScreen(), // 메인 화면 (메인)
        '/signup': (context) => const SignUpScreen(), // 가입 완료 화면
        '/account': (context) => const AccountForm(), // 회원가입 폼 화면
      },
    );
  }
}

class AppEntryScreen extends StatefulWidget {
  const AppEntryScreen({Key? key}) : super(key: key);

  @override
  _AppEntryScreenState createState() => _AppEntryScreenState();
}

class _AppEntryScreenState extends State<AppEntryScreen> {
  bool? isLoggedIn;
  bool? isFirstRun;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkFirstRun().then((_) => checkLoginStatus());
    });
  }

  Future<void> checkFirstRun() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool firstRun = prefs.getBool('first_run') ?? true;

    if (firstRun) {
      await showPermissionPopups();
      await prefs.setBool('first_run', false);
    }
  }

  Future<void> showPermissionPopups() async {
    await showDialog(
      context: context,
      builder: (context) => PopupAccess(
        onConfirm: () {
          Navigator.of(context).pop();
        },
      ),
    );

    await showDialog(
      context: context,
      builder: (context) => MarketingConsentPopup(
        onAccept: () {
          Navigator.of(context).pop();
        },
        onDecline: () {
          Navigator.of(context).pop();
        },
      ),
    );

    await showDialog(
      context: context,
      builder: (context) => LoginPopup(
        onConfirm: () {
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> checkLoginStatus() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool loggedIn = prefs.getBool('isLoggedIn') ?? false;

    if (!loggedIn) {
      Navigator.of(context).pushReplacementNamed('/home');
    } else {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: CircularProgressIndicator(), // 로딩 화면 표시
      ),
    );
  }
}
