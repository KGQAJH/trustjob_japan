import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:trustjob/api/googlelogin.dart';
import 'package:trustjob/api/applelogin.dart';

import 'package:trustjob/home_data_user.dart';
import 'package:trustjob/signup.dart';
import 'components/big_ads.dart'; // AdSlider import
import 'function/account_act_btn.dart'; // 회원가입 버튼 import
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/member_select.dart';
import 'api/naverlogin.dart';
import 'api/kakaologin.dart';
import 'dart:convert'; // JSON 처리를 위한 import
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'home_data_corp.dart';
import 'match_card_all_list.dart';
import 'match_card_all_list_corp.dart';
import 'user_career_input_1.dart';
import 'user_career_input_0.dart';
import 'corp_career_input_0.dart';

void main() {
  runApp(const LoginApp());
}

class LoginApp extends StatelessWidget {
  const LoginApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.light(),
      home: const LoginScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),

        '/user_career_input_0': (context) => UserCareerImage(
              userId: '',
            ),
        '/home_data_user': (context) => const MainPage(),
        '/corp_career_input_0': (context) => CorpCareerImage(
              corpId: '',
            ),
        '/home_data_corp': (context) => HomeScreenDataCorp(
              corpId: '',
            ),
        // 필요한 다른 라우트 추가
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

enum MemberType { personal, corporate }

class _LoginScreenState extends State<LoginScreen> {
  MemberType _selectedMemberType = MemberType.personal; // 기본값: 개인회원

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              const FixedBar(),
              TopNavigationBarNomalForm(title: "로그인"),
              const SizedBox(height: 40),
              AdSlider(),
              const SizedBox(height: 20),
              MemberTypeSelector(
                personalText: '개인회원',
                businessText: '기업회원',
                onSelectionChanged: (isPersonal) {
                  setState(() {
                    _selectedMemberType =
                        isPersonal ? MemberType.personal : MemberType.corporate;
                  });
                  print(isPersonal ? '개인회원 선택됨' : '기업회원 선택됨');
                },
              ),
              LoginForm(selectedMemberType: _selectedMemberType),
              const SizedBox(height: 40),
              const SnsLogin(),
            ],
          ),
        ),
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}

class LoginForm extends StatefulWidget {
  final MemberType selectedMemberType;

  const LoginForm({Key? key, required this.selectedMemberType})
      : super(key: key);

  @override
  _LoginFormState createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  bool _rememberMe = true;
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _pwController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _idController.addListener(() => setState(() {}));
    _pwController.addListener(() => setState(() {}));
    _loadRememberMe();
  }

  /// ✅ SharedPreferences에서 자동 로그인 설정 로드
  Future<void> _loadRememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _rememberMe = prefs.getBool('rememberMe') ?? true; // 기본값 true
    });
  }

  /// ✅ 체크박스 값 변경 시 SharedPreferences에 저장
  Future<void> _saveRememberMe(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('rememberMe', value);
  }

  @override
  void dispose() {
    _idController.dispose();
    _pwController.dispose();
    super.dispose();
  }

  // 로그인 요청 처리 함수
  Future<void> _login() async {
    final username = _idController.text;
    final password = _pwController.text;

    String loginEndpoint;

    if (widget.selectedMemberType == MemberType.personal) {
      loginEndpoint = 'http://43.203.226.194:3000/login';
    } else {
      loginEndpoint = 'http://43.203.226.194:3000/login_corp';
    }

    print('Sending login request to $loginEndpoint with username: $username');

    try {
      final response = await http.post(
        Uri.parse(loginEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      );

      print('Received response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['success'] == true) {
          print('로그인 성공');

          final prefs = await SharedPreferences.getInstance();
          if (widget.selectedMemberType == MemberType.personal) {
            final userId = responseData['user']['id']?.toString() ?? "-1";
            print('저장된 유저 ID: $userId');
            await prefs.setString('userId', userId);
            await prefs.setString('username', responseData['user']['username']);
          } else {
            // 서버 응답은 "user" 키에 기업회원 데이터가 담겨 있음
            final corpId = responseData['user']['id']?.toString() ?? "-1";
            print('저장된 기업 ID: $corpId');
            await prefs.setString('corpId', corpId);
            await prefs.setString('corpname', responseData['user']['username']);
            // 로그인 시 바로 업체 정보도 SharedPreferences에 저장합니다.
            await prefs.setString(
                'businessName', responseData['user']['business_name'] ?? "");
            await prefs.setString(
                'address', responseData['user']['address'] ?? "");
            await prefs.setString('detailedAddress',
                responseData['user']['detailed_address'] ?? "");
          }

          // 자동 로그인 플래그를 저장 (추가된 부분)
          await prefs.setBool('isLoggedIn', true);

          await _checkUserDataAndNavigate();
        } else {
          _showErrorDialog(responseData['message'] ?? '로그인 실패');
        }
      } else {
        _showErrorDialog('서버 오류: ${response.statusCode}');
      }
    } catch (e) {
      _showErrorDialog('로그인 요청 중 오류 발생');
    }
  }

  // 유저 데이터 조회 및 페이지 이동 함수
  Future<void> _checkUserDataAndNavigate() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // ─────────────────────────────────────────────
      // 1) 기업 회원
      // ─────────────────────────────────────────────
      if (widget.selectedMemberType == MemberType.corporate) {
        final corpId = prefs.getString('corpId') ?? "-1";
        print("[기업] 데이터 조회 요청 - corpId: $corpId");

        final uri =
            Uri.parse('http://43.203.226.194:3000/corp-data?corpId=$corpId');
        final response = await http.get(uri).timeout(
              const Duration(seconds: 10),
              onTimeout: () => throw Exception("서버 응답 지연 - 타임아웃 발생"),
            );

        print("[기업] 상태 코드: ${response.statusCode}");
        print("[기업] 응답: ${response.body}");

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final hasCorpInfo = data['hasCorpinformation'] == true; // ← API 키 확인!

          if (!hasCorpInfo) {
            print("기업 정보 없음 → 입력 페이지로 이동");
            Navigator.of(context, rootNavigator: true).pushReplacement(
              MaterialPageRoute(
                  builder: (_) => CorpCareerImage(corpId: corpId)),
            );
            return; // ★ 더 실행하지 말고 즉시 종료
          }

          // 기업 정보가 이미 있으면 매칭 리스트로
          print("기업 정보 있음 → 매칭 리스트로 이동");
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => MatchCardAllListCorp(
                title: "내 모든 매칭 리스트",
                corpId: corpId,
              ),
            ),
          );
          return;
        }

        _showErrorDialog("기업 정보 조회 실패");
        return;
      }

      // ─────────────────────────────────────────────
      // 2) 개인 회원
      // ─────────────────────────────────────────────
      final userId = prefs.getString('userId') ?? "-1";
      print("[유저] 데이터 조회 요청 - userId: $userId");

      final uri =
          Uri.parse('http://43.203.226.194:3000/user-data?userId=$userId');
      final response = await http.get(uri).timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("서버 응답 지연 - 타임아웃 발생"),
          );

      print("[유저] 상태 코드: ${response.statusCode}");
      print("[유저] 응답: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final hasCareer = data['hasCareer'] == true;
        final hasEducation = data['hasEducation'] == true;

        if (!hasCareer && !hasEducation) {
          print("경력·학력 정보 없음 → 입력 페이지로 이동");
          Navigator.of(context, rootNavigator: true).pushReplacement(
            MaterialPageRoute(builder: (_) => UserCareerImage(userId: userId)),
          );
          return;
        }

        print("경력 또는 학력 정보 있음 → 매칭 리스트로 이동");
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => MatchCardAllList(
              title: "내 모든 매칭 리스트",
              userId: userId,
            ),
          ),
        );
        return;
      }

      _showErrorDialog("유저 정보 조회 실패");
    } catch (e) {
      print('데이터 조회 중 오류 발생: $e');
      _showErrorDialog("서버 응답 지연 또는 네트워크 오류 발생");
    }
  }

  Future<void> checkSubscription(String userId) async {
    final url = Uri.parse(
        'https://43.203.226.194:3000/api/check_subscription?user_id=$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final result = jsonDecode(response.body);
      final prefs = await SharedPreferences.getInstance();
      prefs.setBool('hasSubscription', result['hasSubscription']);
      prefs.setString('subscriptionType', result['productId']);
    }
  }

  // _showErrorDialog 메서드: 오류 메시지를 AlertDialog로 표시
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('오류'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
            },
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
      String hint, String iconPath, TextEditingController controller) {
    return Row(
      children: [
        SvgPicture.asset(
          iconPath,
          width: 24,
          height: 24,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: controller,
            obscureText: hint == '비밀번호',
            style: TextStyle(
              fontFamily: 'NotoSans',
              color: controller.text.isEmpty
                  ? const Color(0xFF929292)
                  : Colors.black,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                fontFamily: 'NotoSans',
                color: Color(0xFF929292),
                fontSize: 13,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF929292)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF7851A9)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          const SizedBox(height: 20),
          _buildTextField('아이디', 'assets/icon_img/login/id.svg', _idController),
          const SizedBox(height: 15),
          _buildTextField(
              '비밀번호', 'assets/icon_img/login/pw.svg', _pwController),
          const SizedBox(height: 5),
          Row(
            children: [
              Checkbox(
                value: _rememberMe,
                onChanged: (value) {
                  setState(() {
                    _rememberMe = value ?? true;
                  });
                  _saveRememberMe(_rememberMe); // ✅ 체크 상태 저장
                },
              ),
              const Text(
                '자동 로그인',
                style: TextStyle(
                  fontFamily: 'NotoSans',
                  color: Color(0xFF929292),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _login,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7851A9),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              ),
              child: const Text(
                '로그인',
                style: TextStyle(
                  fontFamily: 'NotoSans',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '아이디 찾기 / 비밀번호 찾기',
                style: TextStyle(
                  fontFamily: 'NotoSans',
                  color: Color(0xFF929292),
                ),
              ),
              const AccountActBtn(),
            ],
          ),
        ],
      ),
    );
  }
}

class MainPage extends StatelessWidget {
  const MainPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('메인 페이지'),
      ),
      body: const Center(
        child: Text('로그인 성공! 메인 페이지입니다.'),
      ),
    );
  }
}

class SnsLogin extends StatefulWidget {
  const SnsLogin({Key? key}) : super(key: key);

  @override
  _SnsLoginState createState() => _SnsLoginState();
}

class _SnsLoginState extends State<SnsLogin> {
  final NaverLoginService _naverLoginService = NaverLoginService();
  final KakaoLoginService _kakaoLoginService = KakaoLoginService();
  final GoogleLoginService _googleLoginService = GoogleLoginService();
  final AppleLoginService _appleLoginService = AppleLoginService();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          top: 12,
          left: 0,
          right: 0,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 30),
            height: 1,
            color: const Color(0xFF7851A9),
          ),
        ),
        Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: const Text(
                '간편 로그인',
                style: TextStyle(
                  fontFamily: 'NotoSans',
                  fontSize: 15,
                  color: Color(0xFF364135),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildSnsButton(
                  'assets/icon_img/login/naver.svg',
                  '네이버',
                  () {
                    debugPrint('네이버 버튼 클릭됨');
                    _naverLoginService.loginWithNaver(context);
                  },
                ),
                const SizedBox(width: 8),
                _buildSnsButton(
                  'assets/icon_img/login/kakao.svg',
                  '카카오',
                  () {
                    debugPrint('카카오 버튼 클릭됨');
                    _kakaoLoginService.loginWithKakao(context);
                  },
                ),
                const SizedBox(width: 8),
                _buildSnsButton(
                  'assets/icon_img/login/google.svg',
                  '구글',
                  () {
                    debugPrint('구글 버튼 클릭됨');
                    _googleLoginService.loginWithGoogle(context);
                  },
                ),
                const SizedBox(width: 8),
                _buildSnsButton(
                  'assets/icon_img/login/apple.svg',
                  '애플',
                  () {
                    debugPrint('애플 버튼 클릭됨');
                    _appleLoginService.loginWithApple(context);
                  },
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSnsButton(String iconPath, String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          SvgPicture.asset(
            iconPath,
            width: 28,
            height: 28,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'NotoSans',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF929292),
            ),
          ),
        ],
      ),
    );
  }
}
