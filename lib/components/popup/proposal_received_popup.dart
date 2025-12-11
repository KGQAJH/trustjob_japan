import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'msgbox.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class ProposalReceivedPopup {
  static Future<void> show(
    BuildContext context, {
    required String postId,
    required String proposerName,
    required String message,
    required Function(bool accepted) onResult,
  }) async {
    await msgbox(
      context,
      '새로운 제안',
      '${proposerName}님이 제안을 보냈습니다.\n\n제안 메시지:\n$message',
      false, // yesOnly = false (아니오/예 버튼 모두 표시)
      () async {
        // 예 버튼 (채팅 보내기)
        await _handleResponse(context, postId, true, onResult);
      },
      onNoPressed: () async {
        // 아니오 버튼 (거절)
        await _handleResponse(context, postId, false, onResult);
      },
      yesText: '채팅 보내기',
      noText: '거절',
    );
  }

  static Future<void> _handleResponse(
    BuildContext context,
    String postId,
    bool accepted,
    Function(bool accepted) onResult,
  ) async {
    try {
      if (accepted) {
        // 제안 수락 처리
        await _acceptProposal(postId);
        onResult(true);
        
        // 채팅으로 이동하는 로직
        _navigateToChat(context, postId);
      } else {
        // 제안 거절 처리
        await _rejectProposal(postId);
        onResult(false);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('제안을 거절했습니다.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('오류가 발생했습니다: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  static Future<void> _acceptProposal(String postId) async {
    try {
      final response = await http.put(
        Uri.parse('${AppConfig.apiBaseUrl}/proposals/$postId/accept'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        print('✅ 제안 수락 처리 완료');
      }
    } catch (e) {
      print('❌ 제안 수락 처리 오류: $e');
    }
  }

  static Future<void> _rejectProposal(String postId) async {
    try {
      final response = await http.put(
        Uri.parse('${AppConfig.apiBaseUrl}/proposals/$postId/reject'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        print('✅ 제안 거절 처리 완료');
      }
    } catch (e) {
      print('❌ 제안 거절 처리 오류: $e');
    }
  }

  static void _navigateToChat(BuildContext context, String postId) async {
    try {
      // 제안 정보에서 제안자와 수신자 정보 가져오기
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/proposals/$postId'),
      );
      
      if (response.statusCode == 200) {
        final proposalData = jsonDecode(response.body);
        final proposerId = proposalData['proposer_id']?.toString() ?? '';
        final proposerType = proposalData['proposer_type']?.toString() ?? '';
        final receiverId = proposalData['receiver_id']?.toString() ?? '';
        final receiverType = proposalData['receiver_type']?.toString() ?? '';
        
        // 채팅방 생성 또는 기존 채팅방으로 이동
        await _createOrJoinChatRoom(
          context,
          proposerId: proposerId,
          proposerType: proposerType,
          receiverId: receiverId,
          receiverType: receiverType,
        );
      } else {
        throw Exception('제안 정보를 가져올 수 없습니다.');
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
      
      if (response.statusCode == 201) {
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
      } else if (response.statusCode == 200) {
        // 기존 채팅방이 있는 경우
        final chatRoomData = jsonDecode(response.body);
        final roomId = chatRoomData['id']?.toString() ?? '';
        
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
}
