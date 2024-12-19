import 'package:http/http.dart' as http;
import 'dart:convert';

class CareerService {
  final String serverUrl;
  final String userId; // 사용자 ID
  final int careerLimit; // 경력 제한 수

  List<Map<String, String>> careers = []; // 경력 데이터 저장 리스트

  CareerService({
    required this.serverUrl,
    required this.userId,
    this.careerLimit = 3, // 기본값 3
  });

  /// 경력 데이터 추가
  bool addCareer(Map<String, String> career) {
    if (careers.length >= careerLimit) {
      print("경력 데이터는 최대 $careerLimit 개까지만 저장할 수 있습니다.");
      return false;
    }
    careers.add(career);
    print("경력 데이터 추가: $career");
    return true;
  }

  /// 모든 경력 데이터 저장
  Future<void> saveAllCareersToDatabase() async {
    if (careers.isEmpty) {
      print("저장할 경력 데이터가 없습니다.");
      return;
    }

    if (careers.length > careerLimit) {
      print("경력 데이터가 $careerLimit 개를 초과했습니다.");
      return;
    }

    for (var career in careers) {
      await _saveCareerToDatabase(career);
    }
  }

  /// 단일 경력 데이터 저장
  Future<void> _saveCareerToDatabase(Map<String, String> career) async {
    try {
      // 서버로 전송할 데이터 구성
      final data = {
        "userId": userId, // 사용자 ID 포함
        ...career,
      };

      final response = await http.post(
        Uri.parse("$serverUrl/career"),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        print("경력 데이터 저장 성공: ${response.body}");
      } else {
        print("경력 데이터 저장 실패: ${response.body}");
      }
    } catch (e) {
      print("경력 데이터 저장 중 오류 발생: $e");
    }
  }

  /// 경력 데이터 초기화
  void clearCareers() {
    careers.clear();
    print("경력 데이터 초기화 완료");
  }
}
