import 'package:flutter/material.dart';
import '../account_user/account_user_screen.dart';
import '../account_corp/account_corp_screen.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({Key? key}) : super(key: key);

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
          _buildTextField('아이디', 'images/ID.png'),
          const SizedBox(height: 15),
          _buildTextField('비밀번호', 'images/PW.png'),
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
              // Handle login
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
        Image.asset(iconUrl, width: 24, height: 24),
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
