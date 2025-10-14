import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class JobPostCreatePage extends StatefulWidget {
  final String currentUserType; // expected 'corp'
  const JobPostCreatePage({super.key, required this.currentUserType});

  @override
  State<JobPostCreatePage> createState() => _JobPostCreatePageState();
}

class _JobPostCreatePageState extends State<JobPostCreatePage> {
  String postType = '단기';
  final TextEditingController _title = TextEditingController();
  final TextEditingController _content = TextEditingController();
  final TextEditingController _location = TextEditingController();
  final TextEditingController _pay = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _location.dispose();
    _pay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('게시글 등록'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: Padding(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ToggleButtons(
              isSelected: ['단기','프리랜서','심부름'].map((t) => t == postType).toList(),
              onPressed: (i) {
                setState(() {
                  postType = ['단기','프리랜서','심부름'][i];
                });
              },
              children: const [
                Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('단기')),
                Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('프리랜서')),
                Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('심부름')),
              ],
            ),
            SizedBox(height: 16.h),
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: '제목'),
            ),
            SizedBox(height: 8.h),
            TextField(
              controller: _content,
              maxLines: 4,
              decoration: const InputDecoration(labelText: '내용'),
            ),
            SizedBox(height: 8.h),
            TextField(
              controller: _location,
              decoration: const InputDecoration(labelText: '위치'),
            ),
            SizedBox(height: 8.h),
            TextField(
              controller: _pay,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '금액(정수)'),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
                child: Text(
                  '등록',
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
  
  Future<void> _submit() async {
    try {
      final mappedType = postType == '단기' ? 'short_term' : (postType == '프리랜서' ? 'freelancer' : 'errand');
      final body = {
        'author_type': 'corp',
        'author_corp_id': 29, // 테스트: 나중에 로그인 상태 사용
        'type': mappedType,
        'title': _title.text.trim(),
        'content': _content.text.trim(),
        'location_text': _location.text.trim(),
        'pay_amount': int.tryParse(_pay.text.trim() == '' ? '0' : _pay.text.trim()),
        'pay_unit': 'hour'
      };
      final resp = await http.post(
        Uri.parse('http://15.165.253.125:3000/job_posts'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      if (!mounted) return;
      if (resp.statusCode == 201) {
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('등록 실패')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('오류: $e')),
      );
    }
  }
}


