import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class ProposalService {
  static final String baseUrl = '${AppConfig.apiBaseUrl}';

  // 제안하기 API 호출
  static Future<Map<String, dynamic>> submitProposal({
    required String postId,
    required String message,
    required String currentUserType,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';
      
      final body = {
        'post_id': postId,
        'message': message,
        'proposer_type': currentUserType,
        'proposer_id': currentUserType == 'corp' ? corpId : userId,
      };

      print('📤 제안하기 요청: $body');

      final response = await http.post(
        Uri.parse('$baseUrl/proposals'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      print('📡 제안하기 응답: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 201) {
        final result = jsonDecode(response.body);
        return {
          'success': true,
          'data': result,
        };
      } else if (response.statusCode == 409) {
        return {
          'success': false,
          'error': '이미 제안한 게시물입니다.',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['message'] ?? '제안하기 실패',
        };
      }
    } catch (e) {
      print('❌ 제안하기 오류: $e');
      return {
        'success': false,
        'error': '네트워크 오류: $e',
      };
    }
  }

  // 제안 상태 확인
  static Future<bool> checkProposalStatus(String postId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';
      final currentUserType = prefs.getString('currentUserType') ?? 'user';
      
      final proposerId = currentUserType == 'corp' ? corpId : userId;
      
      final response = await http.get(
        Uri.parse('$baseUrl/proposals/status?post_id=$postId&proposer_id=$proposerId&proposer_type=$currentUserType'),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        return result['has_proposal'] ?? false;
      }
      return false;
    } catch (e) {
      print('❌ 제안 상태 확인 오류: $e');
      return false;
    }
  }

  // 제안 취소
  static Future<Map<String, dynamic>> cancelProposal(String postId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';
      final currentUserType = prefs.getString('currentUserType') ?? 'user';
      
      final proposerId = currentUserType == 'corp' ? corpId : userId;
      
      final response = await http.delete(
        Uri.parse('$baseUrl/proposals?post_id=$postId&proposer_id=$proposerId&proposer_type=$currentUserType'),
      );

      if (response.statusCode == 200) {
        return {'success': true};
      } else {
        return {
          'success': false,
          'error': '제안 취소 실패',
        };
      }
    } catch (e) {
      print('❌ 제안 취소 오류: $e');
      return {
        'success': false,
        'error': '네트워크 오류: $e',
      };
    }
  }
}
