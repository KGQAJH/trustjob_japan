import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

/// MaterialApp의 home 위젯을 AutoLoginScreen으로 지정하여
/// 앱 실행 시 자동 로그인 여부와 사용자/기업 정보를 체크합니다.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Auto Login Example',
      theme: ThemeData.light(),
      home: const AutoLoginScreen(),
      routes: {
        // 자동 로그인 실패 또는 정보가 없을 경우 이동할 로그인 화면
        '/login': (context) => const LoginScreen(),
        // 개인 정보 입력(경력/학력 입력) 화면
        '/user_career_input_all': (context) => const CombinedCareerPage(),
        // 기업 정보 입력 화면
        '/corp_career_input_all': (context) => const CombinedCareerPage(),
      },
    );
  }
}

/// AutoLoginScreen은 앱 실행 시 로딩 화면으로 보여지며,
/// SharedPreferences에서 자동 로그인 설정(rememberMe)과
/// userId 또는 corpId 값을 확인한 후, 서버에 데이터를 조회하여
/// 조건에 맞게 화면을 분기합니다.
class AutoLoginScreen extends StatefulWidget {
  const AutoLoginScreen({super.key});

  @override
  _AutoLoginScreenState createState() => _AutoLoginScreenState();
}

class _AutoLoginScreenState extends State<AutoLoginScreen> {
  @override
  void initState() {
    super.initState();
    _checkAutoLogin();
  }

  /// 자동 로그인 체크 함수
  /// 1. SharedPreferences에서 'rememberMe' 플래그를 확인
  /// 2. userId(개인) 또는 corpId(기업)가 저장되어 있는지 확인
  /// 3. 저장된 ID에 따라 서버에서 추가 정보를 조회한 후 분기합니다.
  Future<void> _checkAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool('rememberMe') ?? false;

    // 자동 로그인 설정이 되어 있지 않으면 로그인 화면으로 이동
    if (!rememberMe) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    // 개인 혹은 기업 로그인 정보를 확인합니다.
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');

    if (userId != null && userId != "-1") {
      // 개인 유저인 경우 서버에서 학력/경력 정보를 조회
      try {
        final response = await http
            .get(
              Uri.parse('${AppConfig.apiBaseUrl}/user-data?userId=$userId'),
            )
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);
          print("서버 응답: $responseData");

          // 학력과 경력 정보가 모두 없는 경우 → 경력/학력 입력 화면으로 이동
          if (responseData['hasCareer'] == false &&
              responseData['hasEducation'] == false) {
            Navigator.pushReplacementNamed(context, '/user_career_input_all');
          } else {
            // 정보가 있는 경우 → 개인 매칭 리스트 페이지로 이동
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => MatchCardAllList(
                  title: "데일리",
                  userId: userId,
                ),
              ),
            );
          }
        } else {
          Navigator.pushReplacementNamed(context, '/login');
        }
      } catch (e) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    } else if (corpId != null && corpId != "-1") {
      // 기업 유저인 경우 서버에서 기업 정보를 조회
      try {
        final response = await http
            .get(
              Uri.parse('${AppConfig.apiBaseUrl}/corp-data?corpId=$corpId'),
            )
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);
          // 기업 정보가 입력되지 않은 경우 → 기업 정보 입력 화면으로 이동
          if (responseData['hasCorpinformation'] == false) {
            Navigator.pushReplacementNamed(context, '/corp_career_input_all');
          } else {
            // 기업 정보가 있는 경우 → 기업 매칭 리스트 페이지로 이동
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => MatchCardAllListCorp(
                  title: "데일리",
                  corpId: corpId,
                ),
              ),
            );
          }
        } else {
          Navigator.pushReplacementNamed(context, '/login');
        }
      } catch (e) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    } else {
      // 개인, 기업 정보 모두 없으면 로그인 화면으로 이동
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 로딩 중에는 Lottie 애니메이션을 표시합니다.
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: 100,
          height: 100,
          child: Lottie.asset(
            'assets/lottie/loading_ui.json',
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

/// 로그인 화면 (자동 로그인 실패 시 보여짐)
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login Screen")),
      body: const Center(child: Text("로그인 화면")),
    );
  }
}

/// 개인 경력/학력 입력 화면 (정보가 없을 경우)
class CombinedCareerPage extends StatelessWidget {
  const CombinedCareerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("개인 경력/학력 입력")),
      body: const Center(child: Text("개인 경력/학력 입력 페이지")),
    );
  }
}

/// 기업 정보 입력 화면 (정보가 없을 경우)
class CombinedCorpCareerPage extends StatelessWidget {
  const CombinedCorpCareerPage(
      {super.key, required String corpId, required bool isEditMode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("기업 정보 입력")),
      body: const Center(child: Text("기업 정보 입력 페이지")),
    );
  }
}

/// 개인 매칭 리스트 화면 (학력/경력 정보가 있을 경우)
class MatchCardAllList extends StatelessWidget {
  final String title;
  final String userId;
  const MatchCardAllList(
      {required this.title, required this.userId, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text("개인 매칭 리스트 페이지\nUser ID: $userId")),
    );
  }
}

/// 기업 매칭 리스트 화면 (기업 정보가 있을 경우)
class MatchCardAllListCorp extends StatelessWidget {
  final String title;
  final String corpId;
  const MatchCardAllListCorp(
      {required this.title, required this.corpId, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text("기업 매칭 리스트 페이지\nCorp ID: $corpId")),
    );
  }
}
