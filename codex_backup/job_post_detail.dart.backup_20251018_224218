import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class JobPostDetailPage extends StatelessWidget {
  final String postId;
  final String currentUserType; // 'user' or 'corp'
  const JobPostDetailPage({super.key, required this.postId, required this.currentUserType});

  @override
  Widget build(BuildContext context) {
    // 간단히 서버에서 상세를 읽어오는 FutureBuilder로 교체
    Future<Map<String, dynamic>?> _fetch() async {
      final resp = await http.get(Uri.parse('http://15.165.253.125:3000/job_posts/$postId'));
      if (resp.statusCode == 200) {
        return jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      }
      return null;
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('게시글 상세'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _fetch(),
        builder: (context, snap) {
          final data = snap.data;
          if (snap.connectionState != ConnectionState.done) {
            return Center(child: CircularProgressIndicator());
          }
          if (data == null) {
            return Center(child: Text('게시글을 불러오지 못했습니다.', style: TextStyle(fontFamily: 'NotoSansKR')));
          }

          return Padding(
            padding: EdgeInsets.all(20.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (data['title'] ?? '').toString(),
                  style: TextStyle(fontSize: 18.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 12.h),
                Text(
                  (data['content'] ?? '').toString(),
                  style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR'),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/job_apply_form', arguments: {
                        'postId': postId,
                        'currentUserType': currentUserType,
                      });
                    },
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
          );
        },
      ),
    );
  }
}


