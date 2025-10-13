import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class JobMatchDetailPage extends StatelessWidget {
  final int matchId;
  final Map<String, dynamic> matchData;
  final String currentUserType; // 'user' or 'corp'

  const JobMatchDetailPage({
    super.key,
    required this.matchId,
    required this.matchData,
    required this.currentUserType,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('매칭 상세'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: Padding(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('매칭 ID: $matchId',
                style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR')),
            SizedBox(height: 8.h),
            Text('상태/결제 진행 UI 구성 예정',
                style: TextStyle(fontSize: 16.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.w600)),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
                child: Text(
                  '결제 진행',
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
}


