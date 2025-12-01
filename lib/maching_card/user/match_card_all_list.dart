//?占쏙옙? 濡쒓렇???占쏀깭 (?占쎌궗 由ъ뒪???占쎌텧)

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math;
import 'package:lottie/lottie.dart';
import 'package:trustjob/maching_card/corp/match_card_user.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form_main.dart';
import 'package:trustjob/components/bottom_nv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../string_list_parser.dart';
import '../../components/big_ads.dart'; // AdSlider import
import '../../components/community_posts.dart';
import '../../components/ads_card.dart';
import '../../components/search_nearby_button.dart';
import '../../components/watermarked_image.dart';
import '../../widgets/safe_network_image.dart';
import 'dart:async';
import '../../components/ads_company.dart';
import '../../widgets/report_dialog.dart';
import '../../cash/SubscriptionPageUser.dart'; // ✅ 구독 페이지 import

const Duration kCacheDuration = Duration(hours: 12);

class MatchCardAllList extends StatefulWidget {
  final String title;
  final String userId;
  final String currentUserType;
  final bool showBottomNav; // ✅ 바텀 네비게이션바 표시 여부

  const MatchCardAllList({
    Key? key,
    required this.title,
    required this.userId,
    required this.currentUserType,
    this.showBottomNav = true, // ✅ 기본값은 true (기존 동작 유지)
  }) : super(key: key);

  @override
  _MatchCardAllListState createState() => _MatchCardAllListState();
}

class _MatchCardAllListState extends State<MatchCardAllList>
    with SingleTickerProviderStateMixin {
  DateTime? _cacheTime;
  List<Map<String, dynamic>> _cachedRecommendedList = [];
  late SharedPreferences _prefs;
  late TabController _tabController;
  List<Map<String, dynamic>> _allData = [];
  bool _isLoading = true;
  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  // 신고 모드 관련 상태
  bool _isReportMode = false;
  String? _selectedReportCardId;

  // ✅ 카드 섞기 관련 상태
  bool _isShuffling = false;
  final GlobalKey<_MatchCardCarouselState> _carouselKey = GlobalKey();

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        if (_cacheTime == null ||
            DateTime.now().difference(_cacheTime!) >= kCacheDuration) {
          _fetchDataFromServer();
        }
      }
    });

    _scrollController.addListener(_handleScroll);

    _initAsync();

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

  Future<void> _initAsync() async {
    _prefs = await SharedPreferences.getInstance();

    final ts = _prefs.getInt('cache_time_${widget.userId}');
    if (ts != null) {
      _cacheTime = DateTime.fromMillisecondsSinceEpoch(ts);
      final jsonList = _prefs.getString('cache_list_${widget.userId}');
      if (jsonList != null) {
        _cachedRecommendedList =
            (jsonDecode(jsonList) as List).cast<Map<String, dynamic>>();
      }
    }

    if (_cacheTime == null ||
        DateTime.now().difference(_cacheTime!) >= kCacheDuration) {
      await _fetchDataFromServer();
    }

    setState(() {
      _isLoading = false;
    });
  }

  String formatDynamicList(dynamic value) {
    if (value == null) return "-";
    if (value is List) return value.join(', ');
    if (value is String && value.trim().startsWith('[')) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is List) return decoded.join(', ');
      } catch (_) {}
    }
    if (value is String) return value;
    return value.toString();
  }

  List<Map<String, dynamic>> _getDisplayRecommended(
      List<Map<String, dynamic>> recommendedList) {
    if (_cacheTime != null &&
        DateTime.now().difference(_cacheTime!) < kCacheDuration) {
      return _cachedRecommendedList;
    }

    _cacheTime = DateTime.now();

    // 24시간 이내 보여진 카드 ID 목록 가져오기
    final shownCardsJson = _prefs.getString('shown_cards_${widget.userId}');
    Map<String, int> shownCards = {};
    if (shownCardsJson != null) {
      try {
        final decoded = jsonDecode(shownCardsJson) as Map<String, dynamic>;
        shownCards = decoded.map((key, value) => MapEntry(key, value as int));
      } catch (_) {}
    }

    // 24시간 지난 카드 제거
    final now = DateTime.now().millisecondsSinceEpoch;
    shownCards.removeWhere((key, timestamp) {
      return now - timestamp > 24 * 60 * 60 * 1000; // 24시간
    });

    // 24시간 이내 보여지지 않은 카드 필터링
    final availableCards = recommendedList.where((item) {
      final corpId = item['corpId']?.toString() ?? '';
      return !shownCards.containsKey(corpId);
    }).toList();

    // 필터링 후 카드가 5개 미만이면 전체 카드 사용
    final cardsToShuffle =
        availableCards.length >= 5 ? availableCards : recommendedList;

    final shuffled = List<Map<String, dynamic>>.from(cardsToShuffle)..shuffle();
    final list10 = shuffled.take(5).toList();
    _cachedRecommendedList = list10;

    // 선택된 카드를 보여진 카드 목록에 추가
    for (var card in list10) {
      final corpId = card['corpId']?.toString() ?? '';
      if (corpId.isNotEmpty) {
        shownCards[corpId] = now;
      }
    }

    // 보여진 카드 목록 저장
    _prefs.setString(
      'shown_cards_${widget.userId}',
      jsonEncode(shownCards),
    );

    _prefs.setInt(
        'cache_time_${widget.userId}', _cacheTime!.millisecondsSinceEpoch);
    _prefs.setString(
      'cache_list_${widget.userId}',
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

  void _onApplyChanged(String corpId, bool applied) {
    setState(() {
      _allData = _allData.map((item) {
        if (item['corpId'].toString() == corpId) {
          return {...item, 'applied': applied};
        }
        return item;
      }).toList();
      _cachedRecommendedList = _cachedRecommendedList.map((item) {
        if (item['corpId'].toString() == corpId) {
          return {...item, 'applied': applied};
        }
        return item;
      }).toList();
    });
  }

  Future<void> _fetchDataFromServer({bool reset = false}) async {
    try {
      final resetParam = reset ? '&reset=true' : '';
      final url = Uri.parse(
          'https://api.itlab.io.kr/matching_user_corp?userId=${widget.userId}$resetParam');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final rawList = jsonDecode(response.body) as List<dynamic>;

        setState(() {
          _allData = rawList.map((e) => e as Map<String, dynamic>).toList();
          _isLoading = false;
        });

        // 빈 리스트를 받았고 reset이 아직 시도되지 않았다면 reset으로 재시도
        if (_allData.isEmpty && !reset) {
          print('📝 모든 항목을 다 봤습니다. 처음부터 다시 시작합니다.');
          await _fetchDataFromServer(reset: true);
        }
      } else {
        print("매칭 데이터 로드 실패: ${response.statusCode}");
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print("데이터 불러오는 중 예외 발생: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  int _extractTotalScore(dynamic matchScore) {
    if (matchScore is int) {
      return matchScore;
    } else if (matchScore is Map<String, dynamic>) {
      return matchScore['total'] ?? 0;
    }
    return 0;
  }

  // 신고 다이얼로그 표시
  void _showReportDialog(Map<String, dynamic> item) {
    final corpId = item['corpId']?.toString() ?? '';
    final corpName = item['corpName']?.toString() ?? '기업';

    ReportDialog.show(
      context: context,
      reporterId: widget.userId,
      reporterType: 'user',
      reportedId: corpId,
      reportedType: 'corp',
      reportedName: corpName,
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
      debugPrint('💰 [카드섞기] 씨앗 조회 시작: userId=${widget.userId}');
      final response = await http.get(
        Uri.parse('https://api.itlab.io.kr/purchase/user/total_balance?user_id=${widget.userId}'),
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
        Uri.parse('https://api.itlab.io.kr/purchase/user/use'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': widget.userId,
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
                  builder: (context) => SubscriptionPageUser(
                    userId: widget.userId,
                    corpId: '',
                    currentUserType: 'user',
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
    final shownCardsJson = _prefs.getString('shown_cards_${widget.userId}');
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
    await _prefs.remove('cache_time_${widget.userId}');
    await _prefs.remove('cache_list_${widget.userId}');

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
                                Icons.business,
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

    List<Map<String, dynamic>> recommendedList =
        _allData.where((item) => (item['applied'] ?? false) == false).toList();
    List<Map<String, dynamic>> appliedList =
        _allData.where((item) => (item['applied'] ?? false) == true).toList();

    List<Map<String, dynamic>> displayRecommended =
        _getDisplayRecommended(recommendedList);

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
          ? BottomNavigationBarWidget(
              selectedMenu: '데일리',
              currentUserType: widget.currentUserType,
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
                      _buildGridView(displayRecommended, blind: false),
                      _gridOrEmpty(appliedList, blind: false),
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
              currentUserType: widget.currentUserType,
              onReportModeChanged: (bool enabled) {
                setState(() {
                  _isReportMode = enabled;
                  _selectedReportCardId = null;
                });
              },
              tabs: const [
                Tab(text: "오늘의 추천!"),
                Tab(text: "지원 리스트"),
              ],
              tabController: _tabController,
              isScrolled: _isScrolled,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarouselContent(List<Map<String, dynamic>> dataList) {
    final visibleItems = dataList.take(5).toList();

    if (_isLoading) {
      return const _MatchCardSkeleton();
    }

    if (visibleItems.isEmpty) {
      return const _MatchCardEmpty();
    }

    return _MatchCardCarousel(
      items: visibleItems,
      itemBuilder: (context, item, index) {
        final id = item['corpId']?.toString() ?? index.toString();
        return _buildCard(
          context,
          item,
          index,
          isBest: false,
          id: id,
        );
      },
    );
  }

  Widget _gridOrEmpty(List<Map<String, dynamic>> list, {required bool blind}) {
    if (list.isEmpty) {
      if (_isLoading) {
        return _buildGridView(list, blind: blind);
      }
      // 빈 상태일 때도 하단 광고 컴포넌트 표시
      return CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: 400,
              child: Center(
                child: Text(
                  '지원 리스트가 없습니다',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 16),
              child: AdSliderDb(horizontalPadding: 10),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: const CommunityPosts(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: const AdComponent(
                corpId: '',
                userId: '',
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: const SearchNearbyButton(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: const CardAds(),
            ),
          ),
        ],
      );
    }
    return _buildGridView(list, blind: blind);
  }

  /// 데이터 리스트를 캐러셀로 보여주는 본문 위젯
  Widget _buildGridView(List<Map<String, dynamic>> dataList,
      {required bool blind}) {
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
                      _NextRefreshTimer(cacheTime: _cacheTime),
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
                        : _buildCarouselContent(dataList),
                  ),
                ),
                SizedBox(height: 16.h),
                // ✅ 카드 섞기 버튼 (하단 가운데, 하이라이트 효과)
                _ShuffleButton(
                  isShuffling: _isShuffling,
                  onTap: _showShufflePopup,
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 16),
            child: AdSliderDb(horizontalPadding: 10),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: const CommunityPosts(),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: const AdComponent(
              corpId: '',
              userId: '',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: const SearchNearbyButton(),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: const CardAds(),
          ),
        ),
      ],
    );
  }

  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index, {
    required bool isBest,
    required String id,
  }) {
    final corpId = item['corpId']?.toString() ?? '';

    return GestureDetector(
      onTap: () async {
        // 신고 모드일 경우 신고 다이얼로그 표시
        if (_isReportMode) {
          _showReportDialog(item);
          return;
        }

        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardUnified(
              item: item,
              userId: widget.userId,
              allCorps: _allData,
              currentIndex: index,
              onApplyChanged: _onApplyChanged,
              adType: '',
            ),
          ),
        );

        if (result == true) {
          _fetchDataFromServer();
        }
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
    final String corpName = (item['corpName'] ?? '').toString();
    final String corpAddress = (item['corpAdrees'] ?? '').toString();
    final String workTypes = (item['corpWorkTypes'] ?? '').toString();
    final String pay = (item['workPay'] ?? '').toString();
    final String careerRequirement = (item['careerNoPref'] ?? '').toString();
    final bool isApplied = item['applied'] == true;
    final String imageUrl = (item['corpImage1'] ?? '').toString();
    final String corpJobs = formatDynamicList(item['corpJobs']);
    final bool isVerified = item['verified'] == true ||
        item['corpCert'] == true ||
        item['certified'] == true;

    final infoPairs = <MapEntry<String, String>>[
      MapEntry('주소', corpAddress),
      MapEntry('형태', workTypes),
      MapEntry('급여', pay),
      MapEntry('조건', careerRequirement),
    ]
        .where((entry) =>
            entry.value.trim().isNotEmpty && entry.value.trim() != '-')
        .toList();

    final List<String> infoTexts =
        infoPairs.map((entry) => '${entry.key}: ${entry.value}').toList();

    final String primaryDetail =
        corpJobs.trim().isNotEmpty ? '$corpJobs' : '모집 직무 정보를 확인하세요';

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

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _CardBackground(imageUrl: imageUrl),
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
            if (isApplied)
              Positioned(
                top: 24.w,
                right: 24.w,
                child: _StatusBadge(label: '지원 완료'),
              ),
            Positioned(
              left: 24.w,
              right: 24.w,
              bottom: 32.h,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          corpName,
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
                      ),
                      if (isVerified) ...[
                        SizedBox(width: 6.w),
                        Icon(
                          Icons.verified_rounded,
                          size: 20.sp,
                          color: const Color(0xFF4FC3F7),
                        ),
                      ],
                    ],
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
                          label: primaryDetail,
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

class _MatchCardCarousel extends StatefulWidget {
  const _MatchCardCarousel({required this.items, required this.itemBuilder});

  final List<Map<String, dynamic>> items;
  final Widget Function(
      BuildContext context, Map<String, dynamic> item, int index) itemBuilder;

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
    return LayoutBuilder(
      builder: (context, constraints) {
        final height =
            constraints.hasBoundedHeight && constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : 320.h;

        return SizedBox(
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PageView.builder(
                controller: _controller,
                itemCount: widget.items.length,
                onPageChanged: (index) => setState(() => _current = index),
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child:
                        widget.itemBuilder(context, widget.items[index], index),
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
          ),
        );
      },
    );
  }
}

class _CarouselArrow extends StatelessWidget {
  const _CarouselArrow(
      {required this.icon, required this.enabled, required this.onTap});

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

class _CardBackground extends StatelessWidget {
  const _CardBackground({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isNotEmpty) {
      return WatermarkedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        placeholder: Container(color: Colors.black12),
        errorWidget: Image.asset(
          'assets/icon_img/match/no_img_corp.png',
          fit: BoxFit.cover,
        ),
      );
    }
    return Image.asset(
      'assets/icon_img/match/no_img_corp.png',
      fit: BoxFit.cover,
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: Colors.black,
          fontFamily: 'NotoSansKR',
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

class _MatchCardSkeleton extends StatelessWidget {
  const _MatchCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 1,
      itemBuilder: (_, __) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: _SkeletonCard(),
        );
      },
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: Colors.black12),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.0),
                  Colors.black.withOpacity(0.14),
                  Colors.black.withOpacity(0.3),
                ],
              ),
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
                _SkeletonBar(width: 200.w, height: 20.h),
                SizedBox(height: 14.h),
                Wrap(
                  spacing: 8.r,
                  runSpacing: 8.r,
                  children: [
                    _SkeletonBar(width: 150.w, height: 16.h),
                    _SkeletonBar(width: 130.w, height: 16.h),
                    _SkeletonBar(width: 165.w, height: 16.h),
                    _SkeletonBar(width: 140.w, height: 16.h),
                  ],
                ),
                SizedBox(height: 16.h),
                _SkeletonBar(width: 220.w, height: 16.h),
                SizedBox(height: 24.h),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 46.h,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                      ),
                    ),
                    SizedBox(width: 20.w),
                    Icon(
                      Icons.search,
                      color: Colors.white54,
                      size: 30.sp,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.35),
        borderRadius: BorderRadius.circular(12.r),
      ),
    );
  }
}

class _MatchCardEmpty extends StatelessWidget {
  const _MatchCardEmpty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '표시할 카드가 없습니다.',
        style: TextStyle(
          fontSize: 14.sp,
          color: Colors.black54,
          fontFamily: 'NotoSansKR',
        ),
      ),
    );
  }
}

// ✅ 다음 카드 추천까지 남은 시간 타이머
class _NextRefreshTimer extends StatefulWidget {
  const _NextRefreshTimer({required this.cacheTime});

  final DateTime? cacheTime;

  @override
  State<_NextRefreshTimer> createState() => _NextRefreshTimerState();
}

class _NextRefreshTimerState extends State<_NextRefreshTimer> {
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
class _ShuffleButton extends StatefulWidget {
  const _ShuffleButton({
    required this.isShuffling,
    required this.onTap,
  });

  final bool isShuffling;
  final VoidCallback onTap;

  @override
  State<_ShuffleButton> createState() => _ShuffleButtonState();
}

class _ShuffleButtonState extends State<_ShuffleButton>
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
