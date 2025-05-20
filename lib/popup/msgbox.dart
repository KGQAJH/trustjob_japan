import 'package:flutter/material.dart';

Future<void> msgbox(
  BuildContext context,
  String title,
  String message,
  bool yesOnly,
  VoidCallback onYesPressed, {
  VoidCallback? onNoPressed,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.transparent, // ✅ 배경 제거
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, animation, secondaryAnimation) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.of(context).size.width * 0.8,
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  offset: const Offset(0, 0),
                  blurRadius: 24,
                  spreadRadius: 4,
                ),
              ],
            ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ✅ 타이틀 (배경 제거)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                    color: Colors.black,
                    decoration: TextDecoration.none, // ✅ 명시적으로 제거
                  ),
                ),
              ),

              // ✅ 메시지
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Text(
                  message,
                  style: const TextStyle(
                    fontSize: 17,
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.normal,
                    color: Colors.black87,
                    decoration: TextDecoration.none, // ✅ 명시적으로 제거
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              // ✅ 네모난 확인 버튼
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
                        borderRadius: BorderRadius.zero, // ✅ 네모 버튼
                      ),
                    ),
                    child: const Text(
                      "확인",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontFamily: 'NotoSansKR',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        )
      );
    },
  );
}

