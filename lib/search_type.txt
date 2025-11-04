import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'search_main_page.dart';
import 'match_card_all_list.dart';
import 'match_card_all_list_corp.dart';

class SearchType extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'

  const SearchType({
    Key? key,
    required this.currentUserType,
  }) : super(key: key);

  @override
  State<SearchType> createState() => _SearchTypeState();
}

class _SearchTypeState extends State<SearchType> {
  Future<void> _goBack() async {
    final prefs = await SharedPreferences.getInstance();
    final String? id = widget.currentUserType == 'corp'
        ? prefs.getString('corpId')
        : prefs.getString('userId');

    if (!mounted) return;

    if (id != null && id.isNotEmpty) {
      // 데일리 페이지로 돌아가기
      if (widget.currentUserType == 'corp') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MatchCardAllListCorp(
              title: "데일리",
              corpId: id,
            ),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MatchCardAllList(
              title: "데일리",
              userId: id,
              currentUserType: 'user',
            ),
          ),
        );
      }
    } else {
      Navigator.pushReplacementNamed(context, "/login");
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          _goBack();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: _goBack,
          ),
          title: const Text(
            '검색 방식 선택',
            style: TextStyle(
              color: Colors.black,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
        ),
        body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: 40.h),
                  buildSearchTypeCard(
                    context: context,
                    svgPath: 'assets/icon_img/navigation/nv_map.svg',
                    title: '주변 검색',
                    description: '지도에서 가까운 곳에 있는\n구직자/구인자를 찾아볼 수 있어요.',
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SearchMainPage(
                            currentUserType: widget.currentUserType,
                            initialTabIndex: 0, // 니어 탭
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 40.h),
                  buildSearchTypeCard(
                    context: context,
                    svgPath: 'assets/icon_img/navigation/nv_search.svg',
                    title: '검색하기',
                    description: '조건을 설정해서\n원하는 구직자/구인자를 찾아볼 수 있어요.',
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SearchMainPage(
                            currentUserType: widget.currentUserType,
                            initialTabIndex: 1, // 검색 탭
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

  Widget buildSearchTypeCard({
    required BuildContext context,
    required String svgPath,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    final paintColor = svgPath.contains('map')
        ? const Color(0xFFD1E8D1)
        : const Color(0xFFFBE3E3);

    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              height: 150.h,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: 0.h,
                    left: 0.w,
                    right: 0.w,
                    child: Center(
                      child: SvgPicture.asset(
                        'assets/icon_img/account/paint.svg',
                        width: 300.w,
                        height: 180.h,
                        colorFilter: ColorFilter.mode(paintColor, BlendMode.srcIn),
                      ),
                    ),
                  ),
                  Center(
                    child: SvgPicture.asset(
                      svgPath,
                      width: 120.w,
                      height: 120.h,
                      colorFilter: const ColorFilter.mode(
                        Colors.black87,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              description,
              style: TextStyle(
                fontSize: 16.sp,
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
