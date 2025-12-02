import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../search_main_page.dart';
import 'jicjob/search_jicjob_main_page.dart';

/// 검색 타입 선택 페이지
/// 구인구직 검색 vs 직잡 검색 선택
class SearchTypePage extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'

  const SearchTypePage({
    super.key,
    required this.currentUserType,
  });

  @override
  State<SearchTypePage> createState() => _SearchTypePageState();
}

class _SearchTypePageState extends State<SearchTypePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // 상단 타이틀 (원래대로)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
              child: Row(
                children: [
                  Text(
                    '서치',
                    style: TextStyle(
                      fontSize: 24.sp,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
            // 메인 콘텐츠
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SizedBox(height: 16.h),
                    // 구인구직 검색 카드
                    _buildSearchTypeCard(
                      imagePath: 'assets/daily/near_map.png',
                      title: '구인구직 검색',
                      description: widget.currentUserType == 'user'
                          ? '내 주변 기업들을 검색하고,\n원하는 조건의 기업을 찾아보세요.'
                          : '내 주변 인재들을 검색하고,\n원하는 조건의 인재를 찾아보세요.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SearchMainPage(
                              currentUserType: widget.currentUserType,
                              initialTabIndex: 0,
                              showBottomNav: true,
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 20.h),
                    // 직잡 검색 카드
                    _buildSearchTypeCard(
                      imagePath: 'assets/icon_img/gicjob/with.png',
                      title: '직잡 검색',
                      description: '내 주변에 등록된 직잡 게시글을 검색하고\n원하는 조건의 게시글을 찾아보세요.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SearchJicjobMainPage(
                              currentUserType: widget.currentUserType,
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 40.h),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchTypeCard({
    required String imagePath,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              height: 120.h,
              child: Center(
                child: Image.asset(
                  imagePath,
                  width: 100.w,
                  height: 100.h,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              description,
              style: TextStyle(
                fontSize: 16.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.black54,
                height: 1.5.h,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
