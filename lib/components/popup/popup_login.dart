import 'package:flutter/material.dart';
import '../../function/popup_login_act_btn.dart';

class LoginPopup extends StatelessWidget {
  final VoidCallback onConfirm;

  const LoginPopup({Key? key, required this.onConfirm}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Colors.white,
      ),
      constraints: const BoxConstraints(maxWidth: 320),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 30, 18, 0),
            child: Column(
              children: [
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Inter',
                    ),
                    children: [
                      const TextSpan(text: '앗! 아직 '),
                      TextSpan(
                        text: '비로그인',
                        style: TextStyle(color: Colors.teal[400]),
                      ),
                      const TextSpan(text: ' 상태에요!\n로그인을 통해 다양한 혜택을 이용해보세요!'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SizedBox(height: 13),
                const Text(
                  '회원가입 시 아래 혜택들이 제공됩니다.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color.fromARGB(255, 0, 0, 0),
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 13),
                _BenefitItem(text: '위치 기반 채용 구인/구직 추천'),
                const SizedBox(height: 5),
                _BenefitItem(text: '자신의 상황에 맞는 구인/구직 추천'),
                const SizedBox(height: 6),
                _BenefitItem(text: '채팅을 이용한 간단한 면접'),
              ],
            ),
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              Expanded(
                child: ActionButton(
                  text: '로그인 하러가기',
                  color: Color.fromARGB(255, 234, 179, 73),
                  onPressed: onConfirm, // `onConfirm` 호출
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BenefitItem extends StatelessWidget {
  final String text;

  const _BenefitItem({Key? key, required this.text}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 31),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF908C8C),
            fontFamily: 'Inter',
          ),
        ),
      ),
    );
  }
}
