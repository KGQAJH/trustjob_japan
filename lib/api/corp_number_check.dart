import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

/// 사업자 등록번호 체크 함수
/// [businessNumber]: 입력된 사업자 등록번호
/// [onSuccess]: 성공 시 호출할 콜백 함수
/// [onError]: 실패 시 호출할 콜백 함수
Future<void> checkBusinessRegistration({
  required String businessNumber,
  required Function(String message) onSuccess,
  required Function(String errorMessage) onError,
}) async {
  if (businessNumber.isEmpty) {
    onError('사업자 등록번호를 입력해주세요.');
    return;
  }

  final url = '${AppConfig.apiBaseUrl}/api/check-business-number';

  try {
    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
      },
      body: json.encode({'businessNumber': businessNumber}),
    );

    if (response.statusCode == 200) {
      final result = json.decode(response.body);
      onSuccess(result['message']);
    } else {
      throw Exception('서버 응답에 실패했습니다.');
    }
  } catch (error) {
    onError('사업자 정보를 불러오는데 실패했습니다.');
  }
}
