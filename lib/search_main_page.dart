import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'components/top_navigation_bar_nomal_form_main.dart';
import 'components/bottom_nv.dart';
import 'search/nearmap.dart';
import 'search/nearmap_corp.dart';
import 'search/category_user_page.dart';
import 'search/category_corp_page.dart';
import 'cash/SubscriptionPage.dart';
import 'cash/SubscriptionPageUser.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

/// 통합 검색 페이지 (니어 + 검색)
/// 상단에 탭이 있고, 하단에는 바텀 네비게이션이 있음
class SearchMainPage extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'
  final int initialTabIndex; // 초기 탭 선택 (0: 니어, 1: 검색)
  final bool showBottomNav; // 바텀 네비게이션 표시 여부

  const SearchMainPage({
    Key? key,
    required this.currentUserType,
    this.initialTabIndex = 0, // 기본값: 니어 탭
    this.showBottomNav = true, // 기본값: true (하위 호환성)
  }) : super(key: key);

  @override
  State<SearchMainPage> createState() => _SearchMainPageState();
}

class _SearchMainPageState extends State<SearchMainPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _currentSearchKeyword = '';
  bool _hasSearchUnlock = false;
  bool _isCheckingAccess = true;
  String? _corpId;
  String? _userId;
  bool _hasText = false; // 텍스트 입력 여부 추적
  bool _isScrolled = false; // 스크롤 상태 추적

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex, // 초기 탭 설정
    );
    if (widget.currentUserType == 'corp') {
      _checkSearchAccess();
    } else {
      _isCheckingAccess = false;
      _loadUserInfo();
    }
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (mounted) {
      setState(() {
        _userId = userId;
      });
    }
  }

  Future<void> _checkSearchAccess() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final corpId = prefs.getString('corpId');
      final userId = prefs.getString('userId');

      if (corpId == null || corpId.isEmpty) {
        setState(() {
          _isCheckingAccess = false;
          _hasSearchUnlock = false;
        });
        return;
      }

      setState(() {
        _corpId = corpId;
        _userId = userId;
      });

      final response = await http.get(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/purchase/corp/check_purchase?corp_id=$corpId&usage_type=검색 열기'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _hasSearchUnlock = data['purchased'] ?? false;
            _isCheckingAccess = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _hasSearchUnlock = false;
            _isCheckingAccess = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasSearchUnlock = false;
          _isCheckingAccess = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding +
        40.h +
        30.h; // dynamicTopPadding + title area + tab area
    final double searchBarHeight = 48.h; // 검색창 높이 (padding top 8.h + TextField 약 40.h)

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavigationBarWidget(
              selectedMenu: '서치',
              currentUserType: widget.currentUserType,
            )
          : null,
      body: Stack(
        children: [
          // 스크롤 컨텐츠
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                // 검색 입력창 (검색 탭에서만 표시)
                AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, child) {
                    // 검색 탭(index 1)일 때만 검색창 표시
                    if (_tabController.index == 1) {
                      return Container(
                        padding:
                            EdgeInsets.only(left: 16.w, right: 16.w, top: 8.h, bottom: 8.h),
                        color: Colors.white,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20.r),
                          child: StatefulBuilder(
                            builder: (context, setStateLocal) {
                              // 현재 텍스트 상태 확인
                              final hasText = _searchController.text.isNotEmpty;
                              
                              return TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: '직종, 회사명 입력으로 검색!',
                                  hintStyle: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14.sp,
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFFF4F6FA),
                                  border: InputBorder.none, // 검은색 밑줄 제거
                                  enabledBorder: InputBorder.none, // 활성화 시 밑줄 제거
                                  focusedBorder: InputBorder.none, // 포커스 시 밑줄 제거
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 14.w,
                                    vertical: 10.h,
                                  ),
                                  prefixIcon: const Icon(Icons.search, color: Colors.grey), // 돋보기 아이콘을 왼쪽으로
                                  suffixIcon: hasText
                                      ? IconButton(
                                          icon: Container(
                                            width: 20.w,
                                            height: 20.h,
                                            decoration: const BoxDecoration(
                                              color: Colors.grey,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              Icons.close,
                                              color: Colors.white,
                                              size: 14.sp,
                                            ),
                                          ),
                                          onPressed: () {
                                            _searchController.clear();
                                            _performSearch('');
                                            setState(() {
                                              _hasText = false;
                                            });
                                            setStateLocal(() {}); // 로컬 상태 업데이트
                                          },
                                        )
                                      : null,
                                ),
                                onChanged: (value) {
                                  setState(() {
                                    _hasText = value.isNotEmpty;
                                  });
                                  setStateLocal(() {}); // 로컬 상태 업데이트
                                },
                                onSubmitted: (value) {
                                  _performSearch(value);
                                },
                              );
                            },
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
                // 탭뷰 컨텐츠 (스크롤 감지)
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification is ScrollUpdateNotification) {
                        // 수직 스크롤만 감지 (axis가 vertical인 경우만)
                        if (notification.metrics.axis == Axis.vertical) {
                          final bool scrolled = notification.metrics.pixels > 10;
                          if (scrolled != _isScrolled) {
                            setState(() {
                              _isScrolled = scrolled;
                            });
                          }
                        }
                      }
                      return false;
                    },
                    child: TabBarView(
                      controller: _tabController,
                      physics:
                          const NeverScrollableScrollPhysics(), // 탭 스와이프 비활성화 (지도 제스처 충돌 방지)
                      children: [
                        // 첫 번째 탭: 니어 (지도)
                        _buildNearTab(),

                        // 두 번째 탭: 검색 (카테고리)
                        _buildSearchTab(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 그라데이션 오버레이 (필터칩 프레임 하단에만 표시)
          if (_isScrolled && _tabController.index == 1)
            Positioned(
              top: navHeight + searchBarHeight + 57.4.h, // navHeight + searchBarHeight + 필터칩 프레임 높이(44.h, job_post_list.dart와 동일)
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.3, 1.0], // 부드러운 전환을 위한 stops 추가
                      colors: [
                        const Color(0xFFEAB349).withOpacity(0.3), // 노란색 그라데이션
                        const Color(0xFFEAB349).withOpacity(0.15),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 네비게이션 바 (최상단에 덮어씌우기)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalFormMain(
              title: '서치',
              currentUserType: widget.currentUserType,
              tabs: const [
                Tab(text: '근처'),
                Tab(text: '직접 검색'),
              ],
              tabController: _tabController,
              isScrolled: _isScrolled,
              onShop: () {
                // 상점 페이지로 이동
                if (widget.currentUserType == 'user') {
                  Navigator.pushNamed(
                    context,
                    '/SubscriptionPageUser',
                    arguments: {
                      'userId': _userId ?? '',
                      'corpId': _corpId ?? '',
                      'currentUserType': 'user',
                    },
                  );
                } else {
                  Navigator.pushNamed(
                    context,
                    '/SubscriptionPage',
                    arguments: {
                      'userId': _userId ?? '',
                      'corpId': _corpId ?? '',
                      'currentUserType': 'corp',
                    },
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 니어 탭 (지도 뷰)
  Widget _buildNearTab() {
    if (widget.currentUserType == 'corp') {
      return NearbyUserScreen(currentUserType: 'corp');
    } else {
      return NearbyCorpsScreen(currentUserType: 'user');
    }
  }

  /// 검색 탭 (카테고리 뷰)
  Widget _buildSearchTab() {
    if (widget.currentUserType == 'corp') {
      // 기업은 유저 검색 - 검색 열기 구매 확인
      if (_isCheckingAccess) {
        return Center(
          child: SizedBox(
            width: 100.w,
            height: 100.h,
            child: Lottie.asset(
              'assets/lottie/loading_ui.json',
              fit: BoxFit.contain,
            ),
          ),
        );
      }

      if (!_hasSearchUnlock) {
        return _buildSearchLockScreen();
      }

      return CategoryUserPage(
        key: ValueKey(_currentSearchKeyword),
        initialSearchKeyword: _currentSearchKeyword,
      );
    } else {
      // 유저는 기업 검색
      return CategoryCorpPage(
        key: ValueKey(_currentSearchKeyword),
        initialSearchKeyword: _currentSearchKeyword,
      );
    }
  }

  /// 검색 잠금 화면
  Widget _buildSearchLockScreen() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline,
              size: 80.sp,
              color: Colors.grey[400],
            ),
            SizedBox(height: 24.h),
            Text(
              '검색 기능이 잠겨있습니다',
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 12.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 48.w),
              child: Text(
                '필요한 인재를 직접 찾아보세요\n검색 열기 구매 시 7일간 무제한 검색 가능',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.grey[600],
                  height: 1.5,
                ),
              ),
            ),
            SizedBox(height: 32.h),
            ElevatedButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                final corpId = prefs.getString('corpId') ?? '';
                final userId = prefs.getString('userId') ?? '';

                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SubscriptionPage(
                      userId: userId,
                      corpId: corpId,
                      currentUserType: 'corp',
                    ),
                  ),
                );

                // 캐시샵에서 돌아온 후 다시 확인
                if (result == true || result == null) {
                  _checkSearchAccess();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: 48.w,
                  vertical: 16.h,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Text(
                '검색 열기 구매하기',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: const Color.fromARGB(255, 234, 179, 73),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 검색 수행
  void _performSearch(String keyword) {
    setState(() {
      _currentSearchKeyword = keyword;
    });
  }
}
