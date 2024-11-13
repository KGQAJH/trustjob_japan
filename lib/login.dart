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
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              const FixedBar(),
              const Header(),
              const SizedBox(height: 40), // 광고와 탭 메뉴 사이 간격
              AdSlider(), // 광고 슬라이더
              const SizedBox(height: 20), // 탭 메뉴와 ID 입력 필드 사이 간격
              const MemberTypeSelector(),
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

class MemberTypeSelector extends StatefulWidget {
  const MemberTypeSelector({super.key});

  @override
  _MemberTypeSelectorState createState() => _MemberTypeSelectorState();
}

class _MemberTypeSelectorState extends State<MemberTypeSelector> {
  bool _isPersonalSelected = true;

  void _toggleMemberType(bool isPersonal) {
    setState(() {
      _isPersonalSelected = isPersonal;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(
            child: _buildMemberTypeButton('개인회원', _isPersonalSelected),
          ),
          Expanded(
            child: _buildMemberTypeButton('기업회원', !_isPersonalSelected),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberTypeButton(String text, bool isSelected) {
    return InkWell(
      onTap: () => _toggleMemberType(text == '개인회원'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isSelected
                  ? const Color(0xFF7851A9)
                  : const Color(0xFF9E9E9E),
            ),
          ),
          const SizedBox(height: 10),
          if (isSelected)
            Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              color: const Color(0xFF7851A9),
            ),
        ],
      ),
    );
  }
}

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  _LoginFormState createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  bool _rememberMe = false;
  final _idController = TextEditingController();
  final _pwController = TextEditingController();
  final bool _isPersonal = true; // 개인회원이 기본 선택

  @override
  void initState() {
    super.initState();
    _idController.addListener(() => setState(() {}));
    _pwController.addListener(() => setState(() {}));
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
          const SizedBox(height: 15),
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
              const Text('자동 로그인'),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7851A9),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero),
              ),
              child: const Text(
                '로그인',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('아이디 찾기 / 비밀번호 찾기',
                  style: TextStyle(color: Color(0xFF929292))),
              InkWell(
                onTap: () {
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
                    color: Color(0xFF929292),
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
            style: TextStyle(
              color: controller.text.isEmpty
                  ? const Color(0xFF929292)
                  : Colors.black,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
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
