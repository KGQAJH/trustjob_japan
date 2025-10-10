import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'components/top_navigation_bar_nomal_form_main.dart';
import 'components/bottom_nv.dart';
import 'daily_job_match_user.dart';
import 'daily_job_match_corp.dart';
import 'match_history_page.dart';

/// 매칭 메인 페이지 (매칭 + 히스토리)
/// 상단에 탭이 있고, 하단에는 바텀 네비게이션이 있음
class MatchMainPage extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'

  const MatchMainPage({
    Key? key,
    required this.currentUserType,
  }) : super(key: key);

  @override
  State<MatchMainPage> createState() => _MatchMainPageState();
}

class _MatchMainPageState extends State<MatchMainPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? userId;
  String? corpId;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadUserInfo();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userId = prefs.getString('userId');
      corpId = prefs.getString('corpId');
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '매칭',
        currentUserType: widget.currentUserType,
      ),
      body: Column(
        children: [
          // 상단 네비게이션 바 + 탭
          TopNavigationBarNomalFormMain(
            title: '매칭',
            currentUserType: widget.currentUserType,
            tabs: const [
              Tab(text: '매칭'),
              Tab(text: '히스토리'),
            ],
            tabController: _tabController,
            isScrolled: false,
          ),

          // 탭뷰 컨텐츠
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 첫 번째 탭: 매칭
                _buildMatchTab(),

                // 두 번째 탭: 히스토리
                _buildHistoryTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 매칭 탭
  Widget _buildMatchTab() {
    if (widget.currentUserType == 'corp') {
      if (corpId == null || corpId!.isEmpty) {
        return const Center(
          child: Text('로그인 정보를 찾을 수 없습니다.'),
        );
      }
      return DailyJobMatchCorp(corpId: corpId!);
    } else {
      if (userId == null || userId!.isEmpty) {
        return const Center(
          child: Text('로그인 정보를 찾을 수 없습니다.'),
        );
      }
      return DailyJobMatchUser(userId: userId!);
    }
  }

  /// 히스토리 탭
  Widget _buildHistoryTab() {
    return MatchHistoryPage(currentUserType: widget.currentUserType);
  }
}
