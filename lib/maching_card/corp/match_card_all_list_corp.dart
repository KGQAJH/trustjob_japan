// Company login state (shows user list cards in a horizontal carousel)

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trustjob/maching_card/user/match_card_corp.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form_main.dart';
import 'package:trustjob/components/bottom_nv.dart';

import '../../components/ads_card.dart';
import '../../components/ads_user.dart';
import '../../components/big_ads.dart';
import '../../components/community_posts_corp.dart';
import '../../components/search_nearby_button_corp.dart';
import '../../components/watermarked_image.dart';
import '../../string_list_parser.dart';
import '../../widgets/safe_network_image.dart';
import '../../widgets/report_dialog.dart';
import '../../cash/SubscriptionPage.dart'; // ✅ 구독 페이지 import

const Duration kCacheDuration = Duration(hours: 12);

class MatchCardAllListCorp extends StatefulWidget {
  const MatchCardAllListCorp({
    super.key,
    required this.title,
    required this.corpId,
    this.showBottomNav = true, // ✅ 기본값은 true (기존 동작 유지)
  });

  final String title;
  final String corpId;
  final bool showBottomNav; // ✅ 바텀 네비게이션바 표시 여부

  @override
  State<MatchCardAllListCorp> createState() => _MatchCardAllListCorpState();
}

class _MatchCardAllListCorpState extends State<MatchCardAllListCorp>
    with SingleTickerProviderStateMixin {
  DateTime? _cacheTime;
  List<Map<String, dynamic>> _cachedRecommendedList = [];
  late SharedPreferences _prefs;
  late TabController _tabController;
  bool _busy = false;

  List<Map<String, dynamic>> _allData = [];
  bool _isLoading = true;
  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  // 신고 모드 관련 상태
  bool _isReportMode = false;
  String? _selectedReportCardId;

  // ✅ 카드 섞기 관련 상태
  bool _isShuffling = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        if (_cacheTime == null ||
            DateTime.now().difference(_cacheTime!) >= kCacheDuration) {
          _fetchDataFromServer();
        }
      }
    });

    _scrollController.addListener(_handleScroll);

    _initialize();
    _fetchDataFromServer();
  }

  void _handleScroll() {
    if (_scrollController.hasClients) {
      final bool scrolled = _scrollController.offset > 10;
      if (scrolled != _isScrolled) {
        setState(() {
          _isScrolled = scrolled;
        });
      }
    }
  }

  Future<void> _initialize() async {
    _prefs = await SharedPreferences.getInstance();

    final cachedTimestamp = _prefs.getInt('cache_time_${widget.corpId}');
    if (cachedTimestamp != null) {
      _cacheTime = DateTime.fromMillisecondsSinceEpoch(cachedTimestamp);
      final cachedJson = _prefs.getString('cache_list_${widget.corpId}');
      if (cachedJson != null) {
        final decoded =
            (jsonDecode(cachedJson) as List).cast<Map<String, dynamic>>();
        _cachedRecommendedList = decoded;
      }
    }

    await _fetchDataFromServer();
  }

  void _onLikeChanged(String userId, bool isLiked) {
    setState(() {
      final index =
          _allData.indexWhere((item) => item['userId'].toString() == userId);
      if (index != -1) {
        _allData[index]['isLiked'] = isLiked;
      }

      final cacheIndex = _cachedRecommendedList
          .indexWhere((item) => item['userId'].toString() == userId);
      if (cacheIndex != -1) {
        _cachedRecommendedList[cacheIndex]['isLiked'] = isLiked;
      }
    });
  }

  List<Map<String, dynamic>> _getDisplayRecommended(
      List<Map<String, dynamic>> recommendedList) {
    debugPrint('[CORP MATCH] 🎯 _getDisplayRecommended called');
    debugPrint('[CORP MATCH]    Input list: ${recommendedList.length} items');

    // ✅ 캐시가 비어있으면 무시하고 새로 생성
    if (_cacheTime != null &&
        DateTime.now().difference(_cacheTime!) < kCacheDuration &&
        _cachedRecommendedList.isNotEmpty) {
      debugPrint(
          '[CORP MATCH]    ⚡ Using cached list: ${_cachedRecommendedList.length} items');
      return _cachedRecommendedList;
    }

    _cacheTime = DateTime.now();
    debugPrint('[CORP MATCH]    🔄 Refreshing display list');

    // 24시간 이내 보여진 카드 ID 목록 가져오기
    final shownCardsJson = _prefs.getString('shown_cards_${widget.corpId}');
    Map<String, int> shownCards = {};
    if (shownCardsJson != null) {
      try {
        final decoded = jsonDecode(shownCardsJson) as Map<String, dynamic>;
        shownCards = decoded.map((key, value) => MapEntry(key, value as int));
      } catch (_) {}
    }
    debugPrint('[CORP MATCH]    Previously shown: ${shownCards.length} cards');

    // 24시간 지난 카드 제거
    final now = DateTime.now().millisecondsSinceEpoch;
    shownCards.removeWhere((key, timestamp) {
      return now - timestamp > 24 * 60 * 60 * 1000; // 24시간
    });

    // 24시간 이내 보여지지 않은 카드 필터링
    final availableCards = recommendedList.where((item) {
      final userId = item['userId']?.toString() ?? '';
      return !shownCards.containsKey(userId);
    }).toList();

    debugPrint(
        '[CORP MATCH]    Available (not shown in 24h): ${availableCards.length} cards');

    // 필터링 후 카드가 5개 미만이면 전체 카드 사용
    final cardsToShuffle =
        availableCards.length >= 5 ? availableCards : recommendedList;

    debugPrint('[CORP MATCH]    Cards to shuffle: ${cardsToShuffle.length}');

    final shuffled = List<Map<String, dynamic>>.from(cardsToShuffle)..shuffle();
    final list10 = shuffled.take(5).toList();

    debugPrint('[CORP MATCH]    ✅ Final display list: ${list10.length} items');

    _cachedRecommendedList = list10;

    // 선택된 카드를 보여진 카드 목록에 추가
    for (var card in list10) {
      final userId = card['userId']?.toString() ?? '';
      if (userId.isNotEmpty) {
        shownCards[userId] = now;
      }
    }

    // 보여진 카드 목록 저장
    _prefs.setString(
      'shown_cards_${widget.corpId}',
      jsonEncode(shownCards),
    );

    _prefs.setInt(
      'cache_time_${widget.corpId}',
      _cacheTime!.millisecondsSinceEpoch,
    );
    _prefs.setString(
      'cache_list_${widget.corpId}',
      jsonEncode(_cachedRecommendedList),
    );

    return _cachedRecommendedList;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchDataFromServer({bool reset = false}) async {
    if (_busy) return;
    _busy = true;
    try {
      final resetParam = reset ? '&reset=true' : '';
      final url = Uri.parse(
        'https://api.itlab.io.kr/matching_corp_user/company?corpId=${widget.corpId}$resetParam',
      );
      debugPrint('[CORP MATCH] 🔍 Fetching URL: $url');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final rawList = jsonDecode(response.body) as List<dynamic>;
        debugPrint('[CORP MATCH] ✅ Received ${rawList.length} users');
        setState(() {
          _allData = rawList.map((e) => e as Map<String, dynamic>).toList();
          _isLoading = false;
        });

        debugPrint('[CORP MATCH] 📊 Total data: ${_allData.length}');
        if (_allData.isNotEmpty) {
          final firstItem = _allData.first;
          debugPrint(
              '[CORP MATCH] First item applied: ${firstItem['applied']}');
        }

        // ✅ 빈 리스트일 경우 자동으로 reset하여 다시 시도
        if (_allData.isEmpty && !reset) {
          debugPrint('📝 모든 항목을 다 봤습니다. 처음부터 다시 시작합니다.');
          _busy = false; // 재귀 호출 전 플래그 해제
          await _fetchDataFromServer(reset: true);
          return;
        }
      } else {
        debugPrint('Failed to load match list: ${response.statusCode}');
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('Error fetching match list: $e');
      setState(() => _isLoading = false);
    } finally {
      _busy = false;
    }
  }

  // 신고 다이얼로그 표시
  void _showReportDialog(Map<String, dynamic> item) {
    final userId = item['userId']?.toString() ?? '';
    final userName = item['userName1']?.toString() ?? '유저';

    ReportDialog.show(
      context: context,
      reporterId: widget.corpId,
      reporterType: 'corp',
      reportedId: userId,
      reportedType: 'user',
      reportedName: userName,
      onReportComplete: () {
        setState(() {
          _isReportMode = false;
          _selectedReportCardId = null;
        });
      },
    );
  }

  // ✅ 씨앗 잔액 조회
  Future<int> _getSeedBalance() async {
    try {
      debugPrint('💰 [카드섞기] 씨앗 조회 시작: corpId=${widget.corpId}');
      final response = await http.get(
        Uri.parse('https://api.itlab.io.kr/purchase/corp/total_balance?corp_id=${widget.corpId}'),
      );
      debugPrint('💰 [카드섞기] 서버 응답: ${response.statusCode}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('💰 [카드섞기] 응답 데이터: $data');
        final balance = int.tryParse(data['balance'].toString()) ?? 0;
        debugPrint('💰 [카드섞기] 잔액: $balance');
        return balance;
      }
    } catch (e) {
      debugPrint('❌ [카드섞기] 씨앗 잔액 조회 실패: $e');
    }
    return 0;
  }

  // ✅ 씨앗 차감
  Future<bool> _deductSeeds(int amount) async {
    try {
      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/purchase/corp/use'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'corp_id': widget.corpId,
          'use_quantity': amount,
          'use_type': 'card_shuffle',
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['success'] == true;
      }
    } catch (e) {
      debugPrint('씨앗 차감 실패: $e');
    }
    return false;
  }

  // ✅ 카드 섞기 팝업
  void _showShufflePopup() async {
    final balance = await _getSeedBalance();

    if (balance < 100) {
      // 씨앗이 부족한 경우
      _showNoSeedPopup();
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Text(
          '카드 섞기',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            fontFamily: 'NotoSansKR',
          ),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '카드를 섞어 다시 추천을 받아볼까요?\n100씨앗을 소모합니다',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              '보유 씨앗: $balance',
              style: TextStyle(
                fontSize: 12.sp,
                fontFamily: 'NotoSansKR',
                color: Color(0xFFEAB349),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              '닫기',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.grey,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _executeCardShuffle();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFEAB349),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              '카드섞기',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ 씨앗 부족 팝업
  void _showNoSeedPopup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Text(
          '씨앗 부족',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            fontFamily: 'NotoSansKR',
          ),
          textAlign: TextAlign.center,
        ),
        content: Text(
          '씨앗이 없어 카드 섞기를 할 수 없어요\n씨앗을 구매해 볼까요?',
          style: TextStyle(
            fontSize: 14.sp,
            fontFamily: 'NotoSansKR',
            color: Colors.grey[700],
          ),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              '닫기',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.grey,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SubscriptionPage(
                    corpId: widget.corpId,
                    userId: '',
                    currentUserType: 'corp',
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFEAB349),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              '씨앗 구매',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ 카드 섞기 실행
  Future<void> _executeCardShuffle() async {
    // 씨앗 차감
    final success = await _deductSeeds(100);
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('씨앗 차감에 실패했습니다. 다시 시도해주세요.')),
      );
      return;
    }

    // 셔플 애니메이션 시작
    setState(() {
      _isShuffling = true;
    });

    // 24시간 내 보여진 카드 목록 초기화 (새로운 카드를 받기 위해)
    final shownCardsJson = _prefs.getString('shown_cards_${widget.corpId}');
    Map<String, int> shownCards = {};
    if (shownCardsJson != null) {
      try {
        final decoded = jsonDecode(shownCardsJson) as Map<String, dynamic>;
        shownCards = decoded.map((key, value) => MapEntry(key, value as int));
      } catch (_) {}
    }

    // 캐시 초기화
    _cacheTime = null;
    _cachedRecommendedList.clear();
    await _prefs.remove('cache_time_${widget.corpId}');
    await _prefs.remove('cache_list_${widget.corpId}');

    // 잠시 대기 (애니메이션 효과)
    await Future.delayed(Duration(milliseconds: 800));

    // 새 데이터 로드 (shuffle=true 파라미터로 새 카드 요청)
    await _fetchDataFromServer(reset: true);

    // 셔플 애니메이션 종료
    setState(() {
      _isShuffling = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('새로운 추천 카드가 준비되었습니다!'),
        backgroundColor: Color(0xFFEAB349),
      ),
    );
  }

  // ✅ 셔플 애니메이션 위젯
  Widget _buildShuffleAnimation() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 120.w,
            height: 120.w,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 카드 애니메이션 효과
                ...List.generate(3, (index) {
                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: Duration(milliseconds: 500 + (index * 100)),
                    curve: Curves.easeInOut,
                    builder: (context, value, child) {
                      final angle = math.sin(value * math.pi * 4) * 0.15;
                      final offset = math.sin(value * math.pi * 2) * 20;
                      return Transform.translate(
                        offset: Offset(
                          offset * (index - 1),
                          math.cos(value * math.pi * 2) * 10,
                        ),
                        child: Transform.rotate(
                          angle: angle * (index - 1),
                          child: Container(
                            width: 80.w,
                            height: 110.h,
                            decoration: BoxDecoration(
                              color: Color(0xFFEAB349).withOpacity(0.9 - (index * 0.2)),
                              borderRadius: BorderRadius.circular(12.r),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                Icons.person,
                                size: 32.sp,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }),
              ],
            ),
          ),
          SizedBox(height: 24.h),
          Text(
            '카드를 섞고 있습니다...',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              color: Color(0xFFEAB349),
              fontFamily: 'NotoSansKR',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: SizedBox(
            width: 60,
            height: 60,
            child: Lottie.asset(
              'assets/lottie/loading_ui.json',
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

    final recommendedList =
        _allData.where((item) => (item['applied'] ?? 1) == 0).toList();
    final appliedList = _allData
        .where((item) => (item['hasApplied'] ?? false) == true)
        .toList();
    final likedList =
        _allData.where((item) => (item['isLiked'] ?? false) == true).toList();

    debugPrint('[CORP MATCH] 📋 Filter results:');
    debugPrint('[CORP MATCH]    Total: ${_allData.length}');
    debugPrint('[CORP MATCH]    Recommended: ${recommendedList.length}');
    debugPrint('[CORP MATCH]    Applied: ${appliedList.length}');
    debugPrint('[CORP MATCH]    Liked: ${likedList.length}');

    final displayRecommended = _getDisplayRecommended(recommendedList);

    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding +
        40.h +
        30.h; // dynamicTopPadding + title area + tab area

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: widget.showBottomNav
          ? const BottomNavigationBarWidget(
              selectedMenu: '데일리',
              currentUserType: 'corp',
            )
          : null, // ✅ MainContainer에서 사용 시 바텀바 숨김
      body: Stack(
        children: [
          // 스크롤 컨텐츠 (네비게이션 높이만큼 padding 추가)
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                // 신고 모드 배너
                if (_isReportMode)
                  Container(
                    width: double.infinity,
                    padding:
                        EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
                    color: Colors.orange.shade100,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '신고할 카드를 선택해주세요',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _isReportMode = false;
                              _selectedReportCardId = null;
                            });
                          },
                          child: Text(
                            '취소',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSection(displayRecommended, '추천할 항목이 없습니다'),
                      _buildSection(appliedList, '지원 리스트가 없습니다'),
                      _buildSection(likedList, '찜 목록이 없습니다'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 그라데이션 오버레이 (스크롤 시에만 표시)
          if (_isScrolled)
            Positioned(
              top: navHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFEAB349).withOpacity(0.15),
                        Colors.white.withOpacity(0.0),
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
              title: widget.title,
              currentUserType: widget.corpId,
              onReportModeChanged: (bool enabled) {
                setState(() {
                  _isReportMode = enabled;
                  _selectedReportCardId = null;
                });
              },
              tabs: const [
                Tab(text: '오늘의 추천!'),
                Tab(text: '지원 리스트'),
                Tab(text: '찜 목록'),
              ],
              tabController: _tabController,
              isScrolled: _isScrolled,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(List<Map<String, dynamic>> list, String emptyMessage) {
    if (list.isEmpty) {
      // 빈 상태일 때도 하단 광고 컴포넌트 표시
      return CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: 400.h,
              child: Center(
                child: Text(
                  emptyMessage,
                  style: TextStyle(
                    fontSize: 16.sp,
                    color: Colors.grey,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 0.w, vertical: 16.h),
              child: const AdSliderDb(horizontalPadding: 10),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: const CommunityPostsCorp(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: const AdComponentUser(
                userId: '',
                corpId: '',
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: const SearchNearbyButtonCorp(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: const CardAds(),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: 40.h)),
        ],
      );
    }

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 8.h, bottom: 12.h),
            child: Column(
              children: [
                // ✅ 다음 카드 추천까지 남은 시간
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _NextRefreshTimerCorp(cacheTime: _cacheTime),
                    ],
                  ),
                ),
                SizedBox(height: 4.h),
                // 캐러셀 (셔플 애니메이션 적용)
                SizedBox(
                  height: 520.h,
                  child: AnimatedSwitcher(
                    duration: Duration(milliseconds: 300),
                    child: _isShuffling
                        ? _buildShuffleAnimation()
                        : _MatchCardCarousel(
                            items: list,
                            itemBuilder: (context, item, index) =>
                                _buildCard(context, item, index),
                          ),
                  ),
                ),
                SizedBox(height: 16.h),
                // ✅ 카드 섞기 버튼 (하단 가운데, 하이라이트 효과)
                _ShuffleButtonCorp(
                  isShuffling: _isShuffling,
                  onTap: _showShufflePopup,
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 0.w, vertical: 16.h),
            child: const AdSliderDb(horizontalPadding: 10),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: const CommunityPostsCorp(),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: const AdComponentUser(
              userId: '',
              corpId: '',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: const SearchNearbyButtonCorp(),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: const CardAds(),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 40.h)),
      ],
    );
  }

  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
  ) {
    return GestureDetector(
      onTap: () async {
        // 신고 모드일 경우 신고 다이얼로그 표시
        if (_isReportMode) {
          _showReportDialog(item);
          return;
        }

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchUserCardFromCorp(
              userId: item['userId'].toString(),
              corpId: widget.corpId,
              userData: item,
              matchScore: item['matchScore'],
              isLiked: item['isLiked'] ?? false,
              summaryText: item['summary'] ?? 'AI 요약 없음',
              allUsers: _allData,
              currentIndex: index,
              item: {},
              corpShortformUrl: item['corpShortformUrl'],
              onLike: (bool liked) {
                _onLikeChanged(item['userId'].toString(), liked);
              },
              adType: '',
              viewerId: '',
            ),
          ),
        );
      },
      child: ColorFiltered(
        colorFilter: _isReportMode
            ? ColorFilter.mode(
                Colors.orange.withOpacity(0.3),
                BlendMode.srcATop,
              )
            : const ColorFilter.mode(
                Colors.transparent,
                BlendMode.dst,
              ),
        child: _buildActualCard(item),
      ),
    );
  }

  Widget _buildActualCard(Map<String, dynamic> item) {
    String ageFrom(String iso) {
      try {
        final parsed = DateTime.parse(iso);
        final now = DateTime.now();
        var age = now.year - parsed.year;
        if (now.month < parsed.month ||
            (now.month == parsed.month && now.day < parsed.day)) {
          age--;
        }
        return '$age세';
      } catch (_) {
        return '';
      }
    }

    String shortRegion(String full) {
      final parts = full.split(RegExp(r'\s+'));
      return parts.length >= 2 ? '${parts[0]} ${parts[1]}' : full;
    }

    final String userName = (item['userName1'] ?? '').toString();
    final String birthdate = (item['birthdate'] ?? '').toString();
    final String age = ageFrom(birthdate);
    final String region = shortRegion((item['address'] ?? '').toString());

    String career = (item['career'] ?? '').toString();
    final dynamic rawCareerCount = item['careerCount'];
    final int? careerCount =
        rawCareerCount is num ? rawCareerCount.toInt() : null;
    if (career.trim().isEmpty && careerCount != null) {
      career = careerCount > 0 ? '있음' : '없음';
    }

    final List<String> jobs = parseStringList(item['userJobs']);
    final String userJobs = jobs.join(', ');
    final String userWorkTypes = (item['userWorkTypes'] ?? '').toString();
    final String? userImage = item['userImage']?.toString();
    final bool isLiked = item['isLiked'] == true;

    final borderRadius = BorderRadius.circular(28);
    final textShadows = [
      Shadow(
        color: Colors.black.withOpacity(0.42),
        offset: const Offset(0, 1),
        blurRadius: 6,
      ),
      Shadow(
        color: Colors.black.withOpacity(0.24),
        offset: const Offset(0, 2),
        blurRadius: 11,
      ),
    ];

    final List<String> infoTexts = [];
    final String displayAge = age.isNotEmpty ? age : birthdate;
    if (displayAge.trim().isNotEmpty) infoTexts.add('나이: $displayAge');
    if (region.trim().isNotEmpty) infoTexts.add('지역: $region');
    if (userWorkTypes.trim().isNotEmpty) {
      infoTexts.add('근로 형태: $userWorkTypes');
    }

    final bool hasCareerFlag = career.trim().isNotEmpty || careerCount != null;
    final bool isExperienced = (careerCount != null && careerCount > 0) ||
        career.contains('있') ||
        career.contains('유');
    if (hasCareerFlag) {
      infoTexts.add('경력: ${isExperienced ? '있음' : '없음'}');
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _UserCardBackground(imageUrl: userImage),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.0),
                    Colors.black.withOpacity(0.15),
                    Colors.black.withOpacity(0.3),
                  ],
                ),
              ),
            ),
            if (isLiked)
              Positioned(
                top: 24.w,
                right: 24.w,
                child: Icon(
                  Icons.favorite,
                  color: Colors.red,
                  size: 32.sp,
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            Positioned(
              left: 24.w,
              right: 24.w,
              bottom: 32.h,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    userName.isEmpty ? '이름' : userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 30.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontFamily: 'NotoSansKR',
                      shadows: textShadows,
                    ),
                  ),
                  if (infoTexts.isNotEmpty) ...[
                    SizedBox(height: 16.h),
                    ...infoTexts.map(
                      (text) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            fontFamily: 'NotoSansKR',
                            shadows: textShadows,
                          ),
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: 26.h),
                  Row(
                    children: [
                      Expanded(
                        child: _PrimaryActionChip(
                          icon: Icons.work_outline,
                          label:
                              userJobs.trim().isNotEmpty ? userJobs : '정보 없음',
                        ),
                      ),
                      SizedBox(width: 20.w),
                      const _MagnifierButton(),
                    ],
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

class _CareerBadge extends StatelessWidget {
  const _CareerBadge({required this.label, required this.isPositive});

  final String label;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    final Color baseColor =
        isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(999.r),
        border: Border.all(color: baseColor.withValues(alpha: 0.6), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          fontFamily: 'NotoSansKR',
        ),
      ),
    );
  }
}

class _UserCardBackground extends StatelessWidget {
  const _UserCardBackground({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return WatermarkedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: Container(color: Colors.black12),
        errorWidget: Image.asset(
          'assets/icon_img/match/no_img_user.png',
          fit: BoxFit.cover,
        ),
      );
    }
    return Image.asset(
      'assets/icon_img/match/no_img_user.png',
      fit: BoxFit.cover,
    );
  }
}

class _MatchCardCarousel extends StatefulWidget {
  const _MatchCardCarousel({
    required this.items,
    required this.itemBuilder,
  });

  final List<Map<String, dynamic>> items;
  final Widget Function(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
  ) itemBuilder;

  @override
  State<_MatchCardCarousel> createState() => _MatchCardCarouselState();
}

class _MatchCardCarouselState extends State<_MatchCardCarousel> {
  late final PageController _controller;
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.88);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(int index) {
    if (index < 0 || index >= widget.items.length) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: widget.items.length,
          onPageChanged: (index) => setState(() => _current = index),
          itemBuilder: (context, index) {
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              child: widget.itemBuilder(context, widget.items[index], index),
            );
          },
        ),
        if (widget.items.length > 1)
          Positioned(
            left: 0,
            child: _CarouselArrow(
              icon: Icons.chevron_left,
              enabled: _current > 0,
              onTap: () => _animateTo(_current - 1),
            ),
          ),
        if (widget.items.length > 1)
          Positioned(
            right: 0,
            child: _CarouselArrow(
              icon: Icons.chevron_right,
              enabled: _current < widget.items.length - 1,
              onTap: () => _animateTo(_current + 1),
            ),
          ),
      ],
    );
  }
}

class _CarouselArrow extends StatelessWidget {
  const _CarouselArrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 0.85 : 0.3,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
          decoration: enabled
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color.fromARGB(60, 0, 0, 0),
                      blurRadius: 8.r,
                      offset: Offset(0, 2),
                    ),
                  ],
                )
              : const BoxDecoration(),
          child: Icon(icon, color: Colors.white70, size: 30.sp),
        ),
      ),
    );
  }
}

class _PrimaryActionChip extends StatelessWidget {
  const _PrimaryActionChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(80, 0, 0, 0),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 20.sp,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MagnifierButton extends StatelessWidget {
  const _MagnifierButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color.fromARGB(77, 0, 0, 0),
            blurRadius: 20,
            offset: Offset(0, 0),
          ),
        ],
      ),
      child: Icon(
        Icons.search,
        color: Colors.white,
        size: 32.sp,
      ),
    );
  }
}

// ✅ 다음 카드 추천까지 남은 시간 타이머
class _NextRefreshTimerCorp extends StatefulWidget {
  const _NextRefreshTimerCorp({required this.cacheTime});

  final DateTime? cacheTime;

  @override
  State<_NextRefreshTimerCorp> createState() => _NextRefreshTimerCorpState();
}

class _NextRefreshTimerCorpState extends State<_NextRefreshTimerCorp> {
  late Stream<int> _timerStream;

  @override
  void initState() {
    super.initState();
    _timerStream = Stream.periodic(const Duration(minutes: 1), (i) => i);
  }

  String _formatRemainingTime() {
    if (widget.cacheTime == null) return '새로고침 대기중';

    final expireTime = widget.cacheTime!.add(kCacheDuration);
    final remaining = expireTime.difference(DateTime.now());

    if (remaining.isNegative) return '새로운 추천 준비됨';

    final hours = remaining.inHours;
    final minutes = remaining.inMinutes % 60;

    if (hours > 0) {
      return '$hours시간 ${minutes}분 후 새로운 추천';
    } else if (minutes > 0) {
      return '$minutes분 후 새로운 추천';
    } else {
      return '곧 새로운 추천';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _timerStream,
      builder: (context, snapshot) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.access_time_rounded,
              size: 11.sp,
              color: Colors.grey[500],
            ),
            SizedBox(width: 4.w),
            Text(
              _formatRemainingTime(),
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w400,
                color: Colors.grey[500],
                fontFamily: 'NotoSansKR',
              ),
            ),
          ],
        );
      },
    );
  }
}

// ✅ 카드 섞기 버튼 (하이라이트 애니메이션 효과)
class _ShuffleButtonCorp extends StatefulWidget {
  const _ShuffleButtonCorp({
    required this.isShuffling,
    required this.onTap,
  });

  final bool isShuffling;
  final VoidCallback onTap;

  @override
  State<_ShuffleButtonCorp> createState() => _ShuffleButtonCorpState();
}

class _ShuffleButtonCorpState extends State<_ShuffleButtonCorp>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 0.3, end: 0.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: widget.isShuffling ? 1.0 : _scaleAnimation.value,
          child: GestureDetector(
            onTap: widget.isShuffling ? null : widget.onTap,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 28.w,
                vertical: 14.h,
              ),
              decoration: BoxDecoration(
                gradient: widget.isShuffling
                    ? null
                    : LinearGradient(
                        colors: [
                          Color(0xFFFFD700),
                          Color(0xFFEAB349),
                          Color(0xFFFF8C00),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                color: widget.isShuffling ? Colors.grey[300] : null,
                borderRadius: BorderRadius.circular(30.r),
                boxShadow: widget.isShuffling
                    ? null
                    : [
                        BoxShadow(
                          color: Color(0xFFEAB349)
                              .withOpacity(_glowAnimation.value),
                          blurRadius: 20,
                          spreadRadius: 2,
                          offset: Offset(0, 4),
                        ),
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shuffle_rounded,
                    size: 22.sp,
                    color: Colors.white,
                  ),
                  SizedBox(width: 10.w),
                  Text(
                    '카드 섞기',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontFamily: 'NotoSansKR',
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 2.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      '100',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
