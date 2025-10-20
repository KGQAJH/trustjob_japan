import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'popup/msgbox.dart';

class JobApplyFormPage extends StatefulWidget {
  final String postId;
  final String currentUserType; // expected 'user'
  const JobApplyFormPage({super.key, required this.postId, required this.currentUserType});

  @override
  State<JobApplyFormPage> createState() => _JobApplyFormPageState();
}

class _JobApplyFormPageState extends State<JobApplyFormPage> {
  final TextEditingController _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final String postId = args['postId'].toString();
    final String currentUserType = args['currentUserType']?.toString() ?? 'user';
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('지원 메시지 작성'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: Padding(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('게시글: ${widget.postId}',
                style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR')),
            SizedBox(height: 12.h),
            TextField(
              controller: _messageController,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: '간단한 지원 메시지를 작성해 주세요',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.r)),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _showSupportOptions(context, postId, currentUserType),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
                child: Text(
                  '지원하기',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Future<void> _showSupportOptions(BuildContext context, String postId, String currentUserType) async {
    await msgbox(
      context,
      '지원 방법 선택',
      '어떤 방법으로 연락하시겠습니까?',
      false, // yesOnly = false (아니오/예 버튼 모두 표시)
      () async {
        // 예 버튼 (제안하기)
        await _submitProposal(context, postId, currentUserType);
      },
      onNoPressed: () async {
        // 아니오 버튼 (지원하기)
        await _submitApplication(context, postId, currentUserType);
      },
      yesText: '제안하기',
      noText: '지원하기',
    );
  }

  Future<void> _submitProposal(BuildContext context, String postId, String currentUserType) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';
      
      // 제안하기 API 호출
      final body = {
        'post_id': postId,
        'message': _messageController.text.trim(),
        'proposer_type': currentUserType,
        'proposer_id': currentUserType == 'corp' ? corpId : userId,
      };
      
      final resp = await http.post(
        Uri.parse('http://15.165.253.125:3000/proposals'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      
      if (!context.mounted) return;
      if (resp.statusCode == 201) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('제안이 전송되었습니다.')),
        );
      } else if (resp.statusCode == 409) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('이미 제안한 게시물입니다.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('제안 실패: ${resp.body}')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('오류: $e')),
      );
    }
  }

  Future<void> _submitApplication(BuildContext context, String postId, String currentUserType) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      
      // 지원하기 API 호출
      final body = {
        'user_id': userId.isNotEmpty ? int.parse(userId) : 62,
        'message': _messageController.text.trim(),
      };
      
      final resp = await http.post(
        Uri.parse('http://15.165.253.125:3000/job_posts/$postId/apply'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      
      if (!context.mounted) return;
      if (resp.statusCode == 201) {
        // 지원 성공 시 상대방에게 알림 전송
        await _sendNotificationToPostOwner(postId);
        
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('지원이 접수되었습니다.')),
        );
      } else if (resp.statusCode == 409) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('이미 지원한 게시물입니다.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('지원 실패: ${resp.body}')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('오류: $e')),
      );
    }
  }

  // 게시물 작성자에게 지원 알림 전송
  Future<void> _sendNotificationToPostOwner(String postId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final userName = prefs.getString('userName') ?? '사용자';
      
      // 게시물 정보 조회
      final postResp = await http.get(
        Uri.parse('http://15.165.253.125:3000/job_posts/$postId'),
      );
      
      if (postResp.statusCode == 200) {
        final postData = jsonDecode(postResp.body);
        final postTitle = postData['title'] ?? '게시물';
        
               // 게시물 작성자 정보 확인
               if (postData['author_user_id'] != null) {
                 final postOwnerId = postData['author_user_id'].toString();
          
          final notificationBody = {
            'typeCode': 'job_apply',
            'targetType': 'user',
            'targetId': postOwnerId,
            'senderType': 'user',
            'senderId': userId,
            'variables': {
              'user': userName,
              'postTitle': postTitle,
            },
            'linkUrl': '/job_post_detail?postId=$postId',
          };
          
          final notificationResp = await http.post(
            Uri.parse('http://15.165.253.125:3000/notifications/send'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(notificationBody),
          );
          
          if (notificationResp.statusCode == 200) {
            print('🔔 지원 알림 전송 성공: $userName이 $postTitle에 지원');
          } else {
            print('🔔 지원 알림 전송 실패: ${notificationResp.statusCode}');
          }
               } else if (postData['author_corp_id'] != null) {
                 final postOwnerId = postData['author_corp_id'].toString();
          
          final notificationBody = {
            'typeCode': 'job_apply',
            'targetType': 'corp',
            'targetId': postOwnerId,
            'senderType': 'user',
            'senderId': userId,
            'variables': {
              'user': userName,
              'postTitle': postTitle,
            },
            'linkUrl': '/job_post_detail?postId=$postId',
          };
          
          final notificationResp = await http.post(
            Uri.parse('http://15.165.253.125:3000/notifications/send'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(notificationBody),
          );
          
          if (notificationResp.statusCode == 200) {
            print('🔔 지원 알림 전송 성공: $userName이 $postTitle에 지원');
          } else {
            print('🔔 지원 알림 전송 실패: ${notificationResp.statusCode}');
          }
        }
      }
    } catch (e) {
      print('🔔 지원 알림 전송 오류: $e');
    }
  }

}


