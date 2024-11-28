import 'dart:convert';
import 'package:http/http.dart' as http;

class RegisterApi {
  // 서버의 URL
  final String baseUrl;

  RegisterApi({required this.baseUrl});

  // 회원 등록 함수
  Future<Map<String, dynamic>> registerUser({
    required String username,
    required String password,
    required String name,
    required String birthdate,
    required String phone,
    required String address,
    required String detailedAddress,
    String? businessName,
    String? businessNumber,
    String? businessAddress,
    String? representativeName,
  }) async {
    // API 엔드포인트
    final url = Uri.parse('$baseUrl/register');

    // 전송할 데이터
    final Map<String, dynamic> requestBody = {
      'username': username,
      'password': password,
      'name': name,
      'birthdate': birthdate,
      'phone': phone,
      'address': address,
      'detailed_address': detailedAddress,
      'business_name': businessName ?? '',
      'business_number': businessNumber ?? '',
      'business_address': businessAddress ?? '',
      'representative_name': representativeName ?? '',
    };

    try {
      // POST 요청
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );

      // 응답 처리
      if (response.statusCode == 201) {
        return {
          'success': true,
          'message': '회원 데이터 저장 성공',
          'data': json.decode(response.body),
        };
      } else {
        return {
          'success': false,
          'message': '회원 데이터 저장 실패',
          'error': json.decode(response.body),
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '서버와의 통신 중 오류 발생',
        'error': e.toString(),
      };
    }
  }
}
