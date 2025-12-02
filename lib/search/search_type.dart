import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
            // 상단 타이틀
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
            SizedBox(height: 20.h),
            // 설명 텍스트
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Text(
                '어떤 검색을 원하시나요?',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black87,
                ),
              ),
            ),
            SizedBox(height: 40.h),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // 구인구직 검색 카드
                    _buildSearchTypeCard(
                      context: context,
                      iconPath: 'assets/icon_img/navigation/nv_map.svg',
                      title: '구인구직 검색',
                      description: widget.currentUserType == 'user'
                          ? '내 주변 기업들을 검색하고\n원하는 조건의 기업을 찾아보세요.'
                          : '내 주변 인재들을 검색하고\n원하는 조건의 인재를 찾아보세요.',
                      cardColor: const Color(0xFFFFF8E1), // 연한 노랑
                      iconColor: const Color(0xFFEAB349),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SearchMainPage(
                              currentUserType: widget.currentUserType,
                              initialTabIndex: 0,
                              showBottomNav: false,
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 24.h),
                    // 직잡 검색 카드
                    _buildSearchTypeCard(
                      context: context,
                      iconPath: 'assets/icon_img/navigation/nv_gicjob.svg',
                      title: '직잡 검색',
                      description: '내 주변에 등록된 직잡 게시글을 검색하고\n원하는 조건의 게시글을 찾아보세요.',
                      cardColor: const Color(0xFFE8F5E9), // 연한 녹색
                      iconColor: const Color(0xFF4CAF50),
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
    required BuildContext context,
    required String iconPath,
    required String title,
    required String description,
    required Color cardColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20.w),
        padding: EdgeInsets.all(24.r),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // 아이콘
            Container(
              width: 60.w,
              height: 60.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Center(
                child: SvgPicture.asset(
                  iconPath,
                  width: 32.w,
                  height: 32.h,
                  colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                ),
              ),
            ),
            SizedBox(width: 16.w),
            // 텍스트
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black54,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            // 화살표
            Icon(
              Icons.arrow_forward_ios,
              size: 16.sp,
              color: Colors.black45,
            ),
          ],
        ),
      ),
    );
  }
}
