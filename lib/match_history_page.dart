import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 매칭 히스토리 페이지
class MatchHistoryPage extends StatefulWidget {
  final String currentUserType;

  const MatchHistoryPage({
    Key? key,
    required this.currentUserType,
  }) : super(key: key);

  @override
  State<MatchHistoryPage> createState() => _MatchHistoryPageState();
}

class _MatchHistoryPageState extends State<MatchHistoryPage> {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 80.sp,
            color: Colors.grey,
          ),
          SizedBox(height: 16.h),
          Text(
            '매칭 히스토리',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            '아직 매칭 히스토리가 없습니다.',
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.grey[600],
              fontFamily: 'NotoSansKR',
            ),
          ),
        ],
      ),
    );
  }
}
