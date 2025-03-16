import 'package:flutter/material.dart';

Future<void> msgbox(
    BuildContext context,
    String title,
    String message,
    IconData icon,
    bool yesOnly,
    VoidCallback onYesPressed,
    {VoidCallback? onNoPressed}) {
  return showDialog(
    context: context,
    barrierDismissible: false, // 배경 클릭 시 닫히지 않도록 설정
    builder: (BuildContext context) {
      return Dialog(
        backgroundColor: Colors.transparent, // 배경 투명
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 검은색 반투명 배경
            Container(
              width: double.infinity,
              height: double.infinity,
              color: Colors.black.withOpacity(0.5),
            ),
            // 다이얼로그 컨텐츠
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 타이틀
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.purple,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  // 아이콘 + 메시지
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 30, color: Colors.purple),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          message,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // 버튼들
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // "예" 버튼
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          onYesPressed();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: const Text("예", style: TextStyle(color: Colors.white)),
                      ),
                      // "아니오" 버튼 (yesOnly가 false일 때만 표시)
                      if (!yesOnly)
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            if (onNoPressed != null) onNoPressed();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: const Text("아니오", style: TextStyle(color: Colors.white)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
