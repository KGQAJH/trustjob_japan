import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../components/top_navigation_bar_nomal_form_main.dart';
import '../components/bottom_nv.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart';
import '../comunity/notice_detail_page.dart';
import 'package:trustjob/config/app_config.dart';

String get baseUrl => AppConfig.apiBaseUrl;

class InAppNoticAndEvent extends StatefulWidget {
  final String currentUserType;
  final int initialTabIndex; // 초기 탭 인덱스 (0: 공지사항, 1: 이벤트)

  const InAppNoticAndEvent({
    super.key,
    required this.currentUserType,
    this.initialTabIndex = 0, // 기본값: 공지사항 탭
  });

  @override
  State<InAppNoticAndEvent> createState() => _InAppNoticAndEvent();
}

class _InAppNoticAndEvent extends State<InAppNoticAndEvent>
    with SingleTickerProviderStateMixin {
  String? userId;
  String? corpId;
  String userName = '';
  String companyName = '';
  bool isLoading = true;
  String userImageUrl = '';
  List<Map<String, dynamic>> notices = [];
  List<Map<String, dynamic>> events = [];
  String actualUserType = '';

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
    _initializeUserType();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // 사용자 타입 확인 및 초기화
  Future<void> _initializeUserType() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // SharedPreferences에서 userId와 corpId 확인
      userId = prefs.getString('userId');
      corpId = prefs.getString('corpId');

      // 실제 로그인 타입 확인
      if (userId != null && userId!.isNotEmpty) {
        actualUserType = 'user';
      } else if (corpId != null && corpId!.isNotEmpty) {
        actualUserType = 'corp';
      } else {
        // 파라미터로 전달된 currentUserType 사용
        actualUserType = widget.currentUserType;
      }

      // 공지사항 로드
      await _loadNotices();
    } catch (error) {
      actualUserType = widget.currentUserType;
      await _loadNotices();
    }
  }

  // 공지사항 및 이벤트 목록 불러오기
  Future<void> _loadNotices() async {
    try {
      // 공지사항과 이벤트를 각각 로드 (type 파라미터로 user/corp 필터링)
      final noticeResponse = await http.get(
        Uri.parse('$baseUrl/notice-board?type=$actualUserType&category=notice'),
      );
      final eventResponse = await http.get(
        Uri.parse('$baseUrl/notice-board?type=$actualUserType&category=event'),
      );

      List<Map<String, dynamic>> loadedNotices = [];
      List<Map<String, dynamic>> loadedEvents = [];

      // 공지사항 처리
      if (noticeResponse.statusCode == 200) {
        final data = json.decode(noticeResponse.body);
        if (data['success']) {
          loadedNotices = List<Map<String, dynamic>>.from(data['items']);
        }
      }

      // 이벤트 처리
      if (eventResponse.statusCode == 200) {
        final data = json.decode(eventResponse.body);
        if (data['success']) {
          loadedEvents = List<Map<String, dynamic>>.from(data['items']);
        }
      }

      setState(() {
        notices = loadedNotices;
        events = loadedEvents;
        isLoading = false;
      });
    } catch (error) {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        body: Center(
          child: SizedBox(
            width: 100,
            height: 100,
            child: Lottie.asset(
              'assets/lottie/loading_ui.json',
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // 다른 페이지와 동일한 탭 스타일 적용
          TopNavigationBarNomalFormMain(
            title: '공지사항 & 이벤트',
            currentUserType: widget.currentUserType,
            onBack: () => Navigator.pop(context),
            tabs: const [
              Tab(text: '공지사항'),
              Tab(text: '이벤트'),
            ],
            tabController: _tabController,
            isScrolled: false,
          ),
          // 탭 내용
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 공지사항 탭
                _buildListView(notices, '등록된 공지사항이 없습니다.',
                    'assets/daily/notice.webp'),
                // 이벤트 탭
                _buildListView(events, '등록된 이벤트가 없습니다.',
                    'assets/daily/event.webp'),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: 'MY',
        currentUserType: widget.currentUserType,
      ),
    );
  }

  // 공지사항/이벤트 목록 위젯
  Widget _buildListView(
      List<Map<String, dynamic>> items, String emptyMessage, String iconPath) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          emptyMessage,
          style: TextStyle(
            fontSize: 16.sp,
            color: const Color(0xFF9D9D9D),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.only(top: 8.h),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        // 제목을 subtitle로 사용할 수 있도록 첫 줄 추출
        String subtitle = item['content'] != null
            ? (item['content'].split('\n').first.length > 30
                ? '${item['content'].split('\n').first.substring(0, 30)}...'
                : item['content'].split('\n').first)
            : '';

        return Column(
          children: [
            _buildMenuItem(
              context,
              iconPath,
              item['title'] ?? '제목 없음',
              subtitle,
              onTap: () async {
                // 상세 페이지로 이동 (조회수 증가는 API에서 자동 처리)
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => NoticeDetailPage(
                      post: {
                        'id': item['id'],
                        'title': item['title'],
                        'content': item['content'],
                        'created_at': item['created_at'],
                      },
                    ),
                  ),
                );

                // 조회수 증가 API 호출 (백그라운드)
                try {
                  await http.get(
                    Uri.parse('$baseUrl/notice-board/${item['id']}'),
                  );
                } catch (e) {
                  // 조회수 증가 실패 - 무시
                }
              },
            ),
            buildDivider(),
          ],
        );
      },
    );
  }

  Widget buildDivider() {
    return Divider(
      thickness: 0.5,
      height: 1,
      color: const Color(0xFFE0E0E0),
      indent: 20.w,
      endIndent: 20.w,
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    String svgAssetPath,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
        padding: EdgeInsets.all(12.w),
        child: Row(
          children: [
            Container(
              width: 48.w,
              height: 48.h,
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 245, 245, 245),
                borderRadius: BorderRadius.all(Radius.circular(12.r)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(12.r)),
                child: svgAssetPath.toLowerCase().endsWith('.svg')
                    ? SvgPicture.asset(
                        svgAssetPath,
                        width: 48.w,
                        height: 48.h,
                        fit: BoxFit.cover,
                      )
                    : Image.asset(
                        svgAssetPath,
                        width: 48.w,
                        height: 48.h,
                        fit: BoxFit.cover,
                      ),
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF9D9D9D),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
