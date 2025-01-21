import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:trustjob/api/googlelogin.dart';
import 'package:trustjob/signup.dart';
import 'components/big_ads.dart'; // AdSlider import
import 'function/account_act_btn.dart'; // 회원가입 버튼 import
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/member_select.dart';
import 'api/naverlogin.dart';
import 'api/kakaologin.dart';
import 'api/applelogin.dart';
import 'dart:convert'; // JSON 처리를 위한 import
import 'package:http/http.dart' as http;
import 'user_career_input_1.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'corp_career_input_1.dart';
import 'home_data_corp.dart';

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
        '/career_user_input_1': (context) => const UserCareerInput(),
        '/home_data_user': (context) => const MainPage(),
        '/career_corp_input_1': (context) =>
            const CorpCareerInput(), // 회사 정보 1페이지 (업체 정보)
        '/home_data_corp': (context) => HomeScreenDataCorp(), // 메인 화면 (메인)

        // 필요한 다른 라우트 추가
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  // StatefulWidget으로 변경
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

enum MemberType { personal, corporate } // 회원 유형을 위한 enum 정의

class _LoginScreenState extends State<LoginScreen> {
  MemberType _selectedMemberType = MemberType.personal; // 기본값을 개인회원으로 설정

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
              const SizedBox(height: 40), // 광고와 탭 메뉴 사이 간격
              AdSlider(), // 광고 슬라이더
              const SizedBox(height: 20), // 탭 메뉴와 ID 입력 필드 사이 간격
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
                horizontalPadding: 25.0, // 원하는 horizontal padding 값
                buttonMargin: 15.0, // 원하는 button margin 값
              ),
              LoginForm(selectedMemberType: _selectedMemberType), // 회원 유형 전달
              const SizedBox(height: 40), // 로그인 필드와 소셜 로그인 사이 간격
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
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}

class LoginForm extends StatefulWidget {
  final MemberType selectedMemberType; // 선택된 회원 유형을 받기 위한 변수

  const LoginForm({Key? key, required this.selectedMemberType})
      : super(key: key);

  @override
  _LoginFormState createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  bool _rememberMe = false;
  final _idController = TextEditingController();
  final _pwController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _idController.addListener(() => setState(() {}));
    _pwController.addListener(() => setState(() {}));
  }

  // 서버와 통신하여 로그인 요청을 처리하는 함수
  Future<void> _login() async {
    final username = _idController.text;
    final password = _pwController.text;

    String loginEndpoint;
    if (widget.selectedMemberType == MemberType.personal) {
      loginEndpoint = 'http://43.203.226.194:3000/login';
    } else {
      loginEndpoint = 'http://43.203.226.194:3000/login_corp'; // 기업회원 로그인 엔드포인트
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

          // userId를 SharedPreferences에 저장
          final userId = responseData['user']['id']?.toString() ?? "-1";
          print('저장된 유저 ID: $userId');

          await prefs.setString('userId', userId);
          await prefs.setString('username', responseData['user']['username']);

          // 로그인 성공 후 유저 데이터 확인 및 페이지 이동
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

  // 유저 정보 조회 및 페이지 이동 함수
  Future<void> _checkUserDataAndNavigate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? "-1";

      print("유저 데이터 조회 요청 - userId: $userId");

      final response = await http
          .get(Uri.parse('http://43.203.226.194:3000/user-data?userId=$userId'))
          .timeout(Duration(seconds: 10), onTimeout: () {
        throw Exception("서버 응답 지연 - 타임아웃 발생");
      });

      print("서버 응답 상태 코드: ${response.statusCode}");
      print("서버 응답 데이터: ${response.body}");

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print("서버에서 받은 데이터: $responseData");

        if (widget.selectedMemberType == MemberType.corporate) {
          if (responseData['hasCareer'] == false) {
            print("기업 정보 없음, 입력 페이지로 이동합니다.");
            Navigator.pushReplacementNamed(context, '/career_corp_input_1');
          } else {
            print("기업 정보 있음, 메인 페이지로 이동합니다.");

            Navigator.pushReplacementNamed(context, '/home_data_corp');
          }
        } else {
          if (responseData['hasCareer'] == false &&
              responseData['hasEducation'] == false) {
            print("경력 및 학력 정보 없음, 입력 페이지로 이동합니다.");
            Navigator.pushReplacementNamed(context, '/career_user_input_1');
          } else {
            print("학력 또는 경력 정보 있음, 메인 페이지로 이동합니다.");
            Navigator.pushReplacementNamed(context, '/home_data_user');
          }
        }
      } else {
        print("유저 데이터 조회 실패: 상태 코드 - ${response.statusCode}");
        _showErrorDialog("유저 정보 조회 실패");
      }
    } catch (e) {
      print('유저 데이터 조회 중 오류 발생: $e');
      _showErrorDialog("서버 응답 지연 또는 네트워크 오류 발생");
    }
  }

  // 오류 메시지를 다이얼로그로 보여주는 함수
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
                    _rememberMe = value ?? false;
                  });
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
              onPressed: _login, // 로그인 버튼 클릭 시 호출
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
              const AccountActBtn(), // AccountActBtn을 여기에 추가
            ],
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
            obscureText: hint == '비밀번호' ? true : false, // 비밀번호 입력 시 숨김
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
        // 스트라이프
        Positioned(
          top: 12, // 텍스트보다 아래에 배치
          left: 0,
          right: 0,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 30),
            height: 1, // 스트라이프 높이
            color: const Color(0xFF7851A9), // 스트라이프 색상
          ),
        ),
        // 간편 로그인 텍스트와 소셜 로그인 버튼들
        Column(
          children: [
            Container(
              color: Colors.white, // 배경색을 흰색으로 설정하여 스트라이프와 겹치는 부분을 끊어 보이게 만듭니다
              padding:
                  const EdgeInsets.symmetric(horizontal: 5), // 텍스트 주변에 여백 추가
              child: const Text(
                '간편 로그인',
                style: TextStyle(
                  fontFamily: 'NotoSans',
                  fontSize: 15,
                  color: Color(0xFF364135),
                ),
              ),
            ),
            const SizedBox(height: 10), // 텍스트와 소셜 버튼 사이 간격
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildSnsButton(
                  'assets/icon_img/login/naver.svg',
                  '네이버',
                  () {
                    debugPrint('네이버 버튼 클릭됨'); // 디버그 메시지
                    _naverLoginService.loginWithNaver(context); // 네이버 로그인 호출
                  },
                ),
                const SizedBox(width: 8),
                _buildSnsButton(
                  'assets/icon_img/login/kakao.svg',
                  '카카오',
                  () {
                    debugPrint('카카오 버튼 클릭됨'); // 디버그 메시지
                    _kakaoLoginService.loginWithKakao(context); // 카카오 로그인 호출
                  },
                ),
                const SizedBox(width: 8),
                _buildSnsButton(
                  'assets/icon_img/login/google.svg',
                  '구글',
                  () {
                    debugPrint('구글 버튼 클릭됨'); // 디버그 메시지
                    _googleLoginService.loginWithGoogle(context);
                  },
                ),
                const SizedBox(width: 8),
                _buildSnsButton(
                  'assets/icon_img/login/apple.svg',
                  '애플',
                  () {
                    debugPrint('애플 버튼 클릭됨'); // 디버그 메시지
                    _appleLoginService.signInWithApple(context);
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

  void _handleLogin(String platform) {
    switch (platform) {
      case '네이버':
        print('네이버 로그인 API 호출');
        // 네이버 로그인 API 호출 코드 작성
        break;
      case '카카오':
        print('카카오 로그인 API 호출');
        // 카카오 로그인 API 호출 코드 작성
        break;
      case '구글':
        print('구글 로그인 API 호출');
        // 구글 로그인 API 호출 코드 작성
        break;
      case '애플':
        print('애플 로그인 API 호출');
        // 애플 로그인 API 호출 코드 작성
        break;
    }
  }
}
