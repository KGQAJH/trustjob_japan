import 'package:flutter/material.dart';
import '../function/popup_login_act_btn.dart';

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
                Image.network(
                  'https://cdn.builder.io/api/v1/image/assets/6afff20aeabf47909fe1f759358847b8/51de0db3dcded014cdaf6693073f7b58b37e1a46e33e65f22542f75acb408d15?apiKey=6afff20aeabf47909fe1f759358847b8&',
                  width: 192,
                  height: 192,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 13),
                const Text(
                  '회원가입 시 아래 혜택들이 제공됩니다.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF908C8C),
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 13),
                _BenefitItem(text: '위치 기반 채용 공고 추천'),
                const SizedBox(height: 5),
                _BenefitItem(text: '멘토링 매칭'),
                const SizedBox(height: 6),
                _BenefitItem(text: '기업리뷰 작성/보기'),
              ],
            ),
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              Expanded(
                child: ActionButton(
                  text: '네, 좋아요!',
                  color: Color.fromARGB(255, 0, 0, 0),
                  onPressed: onConfirm, // `onConfirm` 호출
                ),
              ),
              Expanded(
                child: ActionButton(
                  text: '비회원으로 보기',
                  color: const Color(0xFF997DBE),
                  onPressed: () {
                    Navigator.of(context).pop(); // 팝업 닫기
                  },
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
