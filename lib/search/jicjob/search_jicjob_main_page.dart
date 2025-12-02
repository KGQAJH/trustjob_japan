import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form_main.dart';
import '../../components/bottom_nv.dart';
import 'nearmap_jicjob.dart';
import 'category_jicjob_page.dart';

/// 직잡 검색 메인 페이지 (니어 + 검색)
/// 상단에 탭이 있고, 하단에는 바텀 네비게이션이 있음
class SearchJicjobMainPage extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'
  final int initialTabIndex; // 초기 탭 선택 (0: 니어, 1: 검색)

  const SearchJicjobMainPage({
    Key? key,
    required this.currentUserType,
    this.initialTabIndex = 0, // 기본값: 니어 탭
  }) : super(key: key);

  @override
  State<SearchJicjobMainPage> createState() => _SearchJicjobMainPageState();
}

class _SearchJicjobMainPageState extends State<SearchJicjobMainPage>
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
      initialIndex: widget.initialTabIndex,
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
            title: '직잡 검색',
            currentUserType: widget.currentUserType,
            tabs: const [
              Tab(text: '근처'),
              Tab(text: '직접 검색'),
            ],
            tabController: _tabController,
            isScrolled: false,
            onBack: () => Navigator.of(context).pop(), // ✅ 뒤로가기 버튼 표시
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
                      hintText: '찾고 싶은 직잡 게시글 검색!',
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
                // 첫 번째 탭: 니어 (지도 - 주변 직잡 게시글)
                NearbyJobPostsScreen(currentUserType: widget.currentUserType),

                // 두 번째 탭: 검색 (직잡 게시글 검색)
                CategoryJicjobPage(
                  key: ValueKey(_currentSearchKeyword),
                  initialSearchKeyword: _currentSearchKeyword,
                  currentUserType: widget.currentUserType,
                ),
              ],
            ),
          ),
        ],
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
