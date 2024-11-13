import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/big_ads.dart'; // AdSlider 컴포넌트를 참조하는 import
import '../account_user/account_user_screen.dart';
import '../account_corp/account_corp_screen.dart';

void main() {
  runApp(const LoginApp());
}

class LoginApp extends StatelessWidget {
  const LoginApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.light(),
      home: const LoginScreen(),
    );
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 680), // 페이지 크기 설정
          child: Column(
            children: [
              const FixedBar(),
              const Header(),
              const SizedBox(height: 40), // 광고와 탭 메뉴 사이 간격
              AdSlider(), // 광고 슬라이더
              const SizedBox(height: 20), // 탭 메뉴와 ID 입력 필드 사이 간격
              const LoginForm(),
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
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      color: Colors.white,
    );
  }
}

class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10, top: 35),
          child: Row(
            children: [
              SvgPicture.asset('assets/icon_img/back_btn.svg',
                  width: 24, height: 24), // 에셋 이미지 사용
              const SizedBox(width: 16),
              const Text(
                '로그인',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7851A9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 1,
          color: const Color(0xFF7851A9),
        ),
      ],
    );
  }
}

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  LoginFormState createState() => LoginFormState();
}

class LoginFormState extends State<LoginForm> {
  bool _isPersonal = true; // 개인회원이 기본 선택
  bool _rememberMe = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Column(
        children: [
          const SizedBox(height: 64),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMemberTypeButton('개인회원', true),
              _buildMemberTypeButton('기업회원', false),
            ],
          ),
          const SizedBox(height: 20),
          _buildTextField('아이디', 'assets/icon_img/login/id.svg'),
          const SizedBox(height: 15),
          _buildTextField('비밀번호', 'assets/icon_img/login/pw.svg'),
          const SizedBox(height: 17),
          Row(
            children: [
              Checkbox(
                value: _rememberMe,
                onChanged: (value) {
                  setState(() {
                    _rememberMe = value!;
                  });
                },
              ),
              const Text('자동 로그인'),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              // 로그인 처리
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7851A9),
              minimumSize: const Size(250, 50),
            ),
            child: const Text(
              '로그인',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('아이디 찾기 / 비밀번호 찾기'),
              InkWell(
                onTap: () {
                  // 회원가입 버튼 클릭 시, 개인회원인지 기업회원인지에 따라 이동 페이지 결정
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => _isPersonal
                          ? const AccountUserScreen() // 개인회원일 때
                          : const AccountCorpScreen(), // 기업회원일 때
                    ),
                  );
                },
                child: const Text(
                  '회원가입',
                  style: TextStyle(
                    color: Colors.blue,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMemberTypeButton(String text, bool isPersonal) {
    return InkWell(
      onTap: () {
        setState(() {
          _isPersonal = isPersonal;
        });
      },
      child: Column(
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _isPersonal == isPersonal
                  ? const Color(0xFF7851A9)
                  : const Color(0xFF9E9E9E),
            ),
          ),
          if (_isPersonal == isPersonal)
            Container(
              height: 2,
              width: 100,
              color: const Color(0xFF7851A9),
              margin: const EdgeInsets.only(top: 7),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField(String hint, String iconUrl) {
    return Row(
      children: [
        SvgPicture.asset(iconUrl, width: 24, height: 24),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                color: Color(0xFFD7D7D7),
                fontSize: 13,
                fontWeight: FontWeight.w300,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5),
                borderSide: const BorderSide(color: Color(0xFFCDCDCD)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class SnsLogin extends StatelessWidget {
  const SnsLogin({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          '간편 로그인',
          style: TextStyle(
            fontSize: 15,
            color: Color(0xFF364135),
          ),
        ),
        const SizedBox(height: 7),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildSnsButton('assets/icon_img/login/naver.svg', 'Naver'),
            const SizedBox(width: 8),
            _buildSnsButton('assets/icon_img/login/kakao.svg', '카카오'),
            const SizedBox(width: 8),
            _buildSnsButton('assets/icon_img/login/google.svg', '구글'),
            const SizedBox(width: 8),
            _buildSnsButton('assets/icon_img/login/apple.svg', '애플'),
          ],
        ),
      ],
    );
  }

  Widget _buildSnsButton(String iconPath, String text) {
    return Row(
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
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF929292),
          ),
        ),
      ],
    );
  }
}
