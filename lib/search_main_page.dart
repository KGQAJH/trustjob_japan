import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'components/top_navigation_bar_nomal_form_main.dart';
import 'components/bottom_nv.dart';
import 'nearmap.dart';
import 'nearmap_corp.dart';
import 'category_user_page.dart';
import 'category_corp_page.dart';

/// 통합 검색 페이지 (니어 + 검색)
/// 상단에 탭이 있고, 하단에는 바텀 네비게이션이 있음
class SearchMainPage extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'
  final int initialTabIndex; // 초기 탭 선택 (0: 니어, 1: 검색)

  const SearchMainPage({
    Key? key,
    required this.currentUserType,
    this.initialTabIndex = 0, // 기본값: 니어 탭
  }) : super(key: key);

  @override
  State<SearchMainPage> createState() => _SearchMainPageState();
}

class _SearchMainPageState extends State<SearchMainPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _currentSearchKeyword = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex, // 초기 탭 설정
    );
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
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '서치',
        currentUserType: widget.currentUserType,
      ),
      body: Column(
        children: [
          // 상단 네비게이션 바 + 탭
          TopNavigationBarNomalFormMain(
            title: '서치',
            currentUserType: widget.currentUserType,
            tabs: const [
              Tab(text: '주변'),
              Tab(text: '검색'),
            ],
            tabController: _tabController,
            isScrolled: false,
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
      // 기업은 유저 검색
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

  /// 검색 수행
  void _performSearch(String keyword) {
    setState(() {
      _currentSearchKeyword = keyword;
    });
  }
}
