import 'package:flutter/material.dart';

Future<void> msgbox(
  BuildContext context,
  String title,
  String message,
  IconData icon,
  bool yesOnly,
  VoidCallback onYesPressed, {
  VoidCallback? onNoPressed,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Center(
            child: Container(
              width: MediaQuery.of(context).size.width * 0.8,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(0),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 상단 타이틀
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: const BoxDecoration(
                      color: Colors.purple,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(0)),
                    ),
                    child: const Center(
                      child: Text(
                        '임금 정보 없음',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 32, color: Colors.purple),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            message,
                            style: const TextStyle(fontSize: 18, color: Colors.black87),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 확인 버튼
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          onYesPressed();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                        "확인",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17, // ✅ 여기 사이즈 키움
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                )
              ],
            ),
          ),
        ),
      );
    },
  );
}

