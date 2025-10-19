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

}


