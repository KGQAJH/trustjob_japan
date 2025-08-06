import 'package:flutter/material.dart';

class MarketingConsentPopup extends StatelessWidget {
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const MarketingConsentPopup({
    Key? key,
    required this.onAccept,
    required this.onDecline,
  }) : super(key: key);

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
          const SizedBox(height: 36),
          const Text(
            '마케팅 정보 푸시 수신 동의',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 18),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              '니드포유에서 제공하는 다양한 이벤트와 프로모션 등\n유용한 혜택 정보를 푸시 알림으로 받아보시겠어요?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.black,
                fontWeight: FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(height: 32),
          Image.network(
            'https://cdn.builder.io/api/v1/image/assets/6afff20aeabf47909fe1f759358847b8/2c84ab6a3b40ee2f193afe5c4164b5c4b1083b8f524f16814a912dc301c2bb12?apiKey=6afff20aeabf47909fe1f759358847b8&',
            width: 192,
            height: 192,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 17),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              '마케팅 정보 수신 동의 변경은\nMY 설정 > 알림설정에서 변경 가능합니다.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF969696),
              ),
            ),
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: onAccept,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(255, 0, 0, 0),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text('네, 좋아요!'),
                ),
              ),
              Expanded(
                child: ElevatedButton(
                  onPressed: onDecline,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF9B0000),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text('아니오'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
