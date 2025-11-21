import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 공지사항 상세 페이지
class NoticeDetailPage extends StatelessWidget {
  final Map<String, dynamic> post;

  const NoticeDetailPage({
    super.key,
    required this.post,
  });

  @override
  Widget build(BuildContext context) {
    final title = post['title'] ?? '제목 없음';
    final content = post['content'] ?? post['snippet'] ?? '내용 없음';
    final createdAt = post['created_at'] ?? '';

    // 날짜 포맷팅 (KST)
    String formattedDate = '';
    if (createdAt.isNotEmpty) {
      try {
        // API에서 "YYYY-MM-DD HH:mm:ss" 형식으로 받아오는 경우 (이미 KST)
        if (createdAt.contains(' ') && !createdAt.contains('T')) {
          // "2025-11-12 16:18:55" → 그대로 표시 (이미 KST)
          formattedDate = createdAt;
        } else {
          // ISO 8601 형식인 경우 로컬 시간으로 변환
          final date = DateTime.parse(createdAt).toLocal();
          formattedDate = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
        }
      } catch (e) {
        formattedDate = createdAt;
      }
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // 상단 닫기 버튼
            Container(
              alignment: Alignment.centerLeft,
              padding: EdgeInsets.all(16.w),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40.w,
                  height: 40.w,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.close,
                    size: 28.sp,
                    color: Colors.black,
                  ),
                ),
              ),
            ),

            // 제목
            Container(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  fontFamily: 'NotoSansKR',
                  height: 1.4,
                ),
              ),
            ),

            // 날짜
            Container(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
              alignment: Alignment.centerLeft,
              child: Text(
                formattedDate,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: Colors.grey.shade600,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),

            Divider(height: 1, thickness: 1, color: Colors.grey.shade300),

            // 내용 (스크롤 가능)
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(20.w),
                child: Text(
                  content,
                  style: TextStyle(
                    fontSize: 15.sp,
                    color: Colors.black87,
                    height: 1.6,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
            ),

            // 하단 닫기 버튼
            Container(
              padding: EdgeInsets.all(20.w),
              child: SizedBox(
                width: double.infinity,
                height: 52.h,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF3D00),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    '닫기',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
