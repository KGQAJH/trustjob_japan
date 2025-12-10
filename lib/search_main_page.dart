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
            'https://api.itlab.io.kr/purchase/corp/check_purchase?corp_id=$corpId&usage_type=검색 열기'),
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
      print('검색 접근 권한 확인 오류: $e');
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
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavigationBarWidget(
              selectedMenu: '서치',
              currentUserType: widget.currentUserType,
            )
          : null,
      body: Column(
        children: [
          // 상단 네비게이션 바 + 탭
          TopNavigationBarNomalFormMain(
            title: '서치',
            currentUserType: widget.currentUserType,
            tabs: const [
              Tab(text: '근처'),
              Tab(text: '직접 검색'),
            ],
            tabController: _tabController,
            isScrolled: false,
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

          // 검색 입력창 (검색 탭에서만 표시)
          AnimatedBuilder(
            animation: _tabController,
            builder: (context, child) {
              // 검색 탭(index 1)일 때만 검색창 표시
              if (_tabController.index == 1) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Colors.white,
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: '찾고 싶은 직종 입력!',
                      hintStyle: const TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF4F6FA),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.search, color: Colors.grey),
                        onPressed: () {
                          _performSearch(_searchController.text);
                        },
                      ),
                    ),
                    onSubmitted: (value) {
                      _performSearch(value);
                    },
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),

          // 탭뷰 컨텐츠
          Expanded(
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
            width: 100,
            height: 100,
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
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            const Text(
              '검색 기능이 잠겨있습니다',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                '필요한 인재를 직접 찾아보세요\n검색 열기 구매 시 7일간 무제한 검색 가능',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 32),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 48,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                '검색 열기 구매하기',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color.fromARGB(255, 234, 179, 73),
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
