// error_handler.dart
import 'package:flutter/material.dart';
import 'msgbox.dart'; // 미리 작성된 msgbox 함수가 있는 파일

class ErrorHandler {
  /// 에러 발생 시 팝업을 노출하는 함수
  static Future<void> showErrorPopup(
      BuildContext context, String title, String message) async {
    await msgbox(
      context,
      title,
      message,
      Icons.error, // 에러 아이콘
      true, // 확인 버튼만 표시 (yesOnly)
      () {
        // 확인 버튼 클릭 후 추가 동작이 필요하다면 여기에 작성
      },
    );
  }
}
