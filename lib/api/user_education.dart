import 'package:http/http.dart' as http;
import 'dart:convert';

class EducationService {
  final String serverUrl = "http://localhost:3000/user_education";

  /// 모든 학력 데이터를 저장
  Future<void> saveAllEducationToDatabase(
      String userId, List<Map<String, String?>> educationData) async {
    try {
      print("전송 전 educationData: $educationData");

      for (var education in educationData) {
        await _saveEducationToDatabase(userId, education);
      }
    } catch (e) {
      print("학력 데이터를 저장하는 중 오류 발생: $e");
    }
  }

  /// 단일 학력 데이터 저장
  Future<void> _saveEducationToDatabase(
      String userId, Map<String, String?> education) async {
    try {
      final data = {
        "userId": userId,
        ...education.map((key, value) => MapEntry(key, value ?? "")),
      };

      final response = await http.post(
        Uri.parse("$serverUrl/save"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        print("학력 데이터 저장 성공: ${response.body}");
      } else {
        print("학력 데이터 저장 실패: ${response.body}");
      }
    } catch (e) {
      print("단일 학력 데이터 저장 중 오류 발생: $e");
    }
  }
}
