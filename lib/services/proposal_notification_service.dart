import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../components/popup/proposal_received_popup.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class ProposalNotificationService {
  static bool _isListening = false;
  
  // 제안 알림 리스너 시작
  static void startListening(BuildContext context) {
    if (_isListening) return;
    
    _isListening = true;
    _checkForNewProposals(context);
  }
  
  // 제안 알림 리스너 중지
  static void stopListening() {
    _isListening = false;
  }
  
  // 새로운 제안 확인
  static Future<void> _checkForNewProposals(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';
      final currentUserType = prefs.getString('currentUserType') ?? 'user';
      
      // 제안받은 항목들 확인
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/proposals/received?receiver_id=${currentUserType == 'corp' ? corpId : userId}&receiver_type=$currentUserType'),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final proposals = List<Map<String, dynamic>>.from(data['proposals'] ?? []);
        
        // 새로운 제안이 있으면 팝업 표시
        for (final proposal in proposals) {
          final isNew = proposal['is_new'] ?? false;
          if (isNew && context.mounted) {
            _showProposalReceivedPopup(context, proposal);
          }
        }
      }
    } catch (e) {
      print('❌ 제안 알림 확인 오류: $e');
    }
    
    // 5초 후 다시 확인
    if (_isListening) {
      Future.delayed(Duration(seconds: 5), () {
        if (_isListening && context.mounted) {
          _checkForNewProposals(context);
        }
      });
    }
  }
  
  // 제안받은 팝업 표시
  static void _showProposalReceivedPopup(BuildContext context, Map<String, dynamic> proposal) {
    final proposerName = proposal['proposer_name']?.toString() ?? '익명';
    final message = proposal['message']?.toString() ?? '';
    final postId = proposal['post_id']?.toString() ?? '';
    
    ProposalReceivedPopup.show(
      context,
      postId: postId,
      proposerName: proposerName,
      message: message,
      onResult: (accepted) {
        if (accepted) {
          // 채팅으로 이동
          _navigateToChat(context, proposal);
        } else {
          // 제안 거절 처리
          _rejectProposal(proposal);
        }
      },
    );
  }
  
  // 채팅으로 이동
  static void _navigateToChat(BuildContext context, Map<String, dynamic> proposal) async {
    try {
      final proposerId = proposal['proposer_id']?.toString() ?? '';
      final proposerType = proposal['proposer_type']?.toString() ?? '';
      final receiverId = proposal['receiver_id']?.toString() ?? '';
      final receiverType = proposal['receiver_type']?.toString() ?? '';
      
      // 채팅방 생성 또는 기존 채팅방으로 이동
      await _createOrJoinChatRoom(
        context,
        proposerId: proposerId,
        proposerType: proposerType,
        receiverId: receiverId,
        receiverType: receiverType,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('채팅방 생성 중 오류가 발생했습니다: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  static Future<void> _createOrJoinChatRoom(
    BuildContext context, {
    required String proposerId,
    required String proposerType,
    required String receiverId,
    required String receiverType,
  }) async {
    try {
      // 채팅방 생성 API 호출
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/chat_rooms'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'corp_id': proposerType == 'corp' ? proposerId : receiverId,
          'user_id': proposerType == 'user' ? proposerId : receiverId,
          'created_by_corp': proposerType == 'corp' ? 1 : 0,
        }),
      );
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        final chatRoomData = jsonDecode(response.body);
        final roomId = chatRoomData['id']?.toString() ?? '';
        
        // 채팅 상세 페이지로 이동
        Navigator.pushNamed(
          context,
          '/chat_detail',
          arguments: {
            'roomId': roomId,
            'userId': proposerType == 'user' ? proposerId : receiverId,
            'corpId': proposerType == 'corp' ? proposerId : receiverId,
            'currentUserType': proposerType,
          },
        );
      } else {
        throw Exception('채팅방 생성에 실패했습니다.');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('채팅방 생성 중 오류가 발생했습니다: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  // 제안 거절 처리
  static Future<void> _rejectProposal(Map<String, dynamic> proposal) async {
    try {
      final proposalId = proposal['id']?.toString() ?? '';
      final response = await http.put(
        Uri.parse('${AppConfig.apiBaseUrl}/proposals/$proposalId/reject'),
      );
      
      if (response.statusCode == 200) {
        print('✅ 제안 거절 처리 완료');
      }
    } catch (e) {
      print('❌ 제안 거절 처리 오류: $e');
    }
  }
}
