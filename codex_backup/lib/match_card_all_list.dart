//?占쏙옙? 濡쒓렇???占쏀깭 (?占쎌궗 由ъ뒪???占쎌텧)

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/match_card_user.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form_main.dart';
import 'package:trustjob/components/bottom_nv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'string_list_parser.dart';
import 'components/big_ads.dart'; // AdSlider import
import 'components/community_posts.dart'; // 占??占쎈줈 異뷂옙?
import 'components/ads_card.dart'; // 占??占쎈줈 異뷂옙?
import 'components/search_nearby_button.dart';
import 'dart:async'; // ??Timer ?占쎌슜
import 'components/ads_company.dart';

// 媛깆떊?占쎄컙 蹂占?/
const Duration kCacheDuration = Duration(minutes: 1);

/// ??"?占쎌씪占? ?占쎌씠吏
class MatchCardAllList extends StatefulWidget {
  // 湲곗〈: final List<Map<String, dynamic>> data; ?占쎄굅
  final String title;
  final String userId;
  final String currentUserType; // ??異뷂옙?

  const MatchCardAllList({
    Key? key,
    required this.title,
    required this.userId,
    required this.currentUserType, // ??異뷂옙?
  }) : super(key: key);

  @override
  _MatchCardAllListState createState() => _MatchCardAllListState();
}

class _MatchCardAllListState extends State<MatchCardAllList>
    with SingleTickerProviderStateMixin {
  // ?占?占?占??占쎈떒??異뷂옙???罹먯떆 愿??蹂???占?占?占?
  DateTime? _cacheTime;
  List<Map<String, dynamic>> _cachedRecommendedList = [];

  late SharedPreferences _prefs; // ?占쏙옙 異뷂옙?

  late TabController _tabController;

  /// ?占쏙옙 ?占쎈쾭?占쎌꽌 媛?占쎌삩 留ㅼ묶 ?占쎌씠?占쏙옙? ?占?占쏀븷 由ъ뒪??
  List<Map<String, dynamic>> _allData = [];

  /// ?占쏙옙 濡쒕뵫 占??占쏙옙?
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    // ???占쎈뜳??鍮꾧탳: '吏?占쏀븳 湲곗뾽'(index 1)???占쎈쭔 ?占쎈줈怨좎묠
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        // 罹먯떆媛 ?占쎄굅?? 罹먯떆媛 留뚮즺?占쎌쓣 ?占쎈쭔 ?占쎈쾭 ?占쎌텧
        if (_cacheTime == null ||
            DateTime.now().difference(_cacheTime!) >= kCacheDuration) {
          _fetchDataFromServer();
        }
      }
    });

    _initAsync(); // ?占쏙옙 SharedPreferences  ?占쎈쾭 ?占쎌떆 濡쒕뱶

    _fetchDataFromServer();
  }

// _initAsync ?占쏙옙? ?占쎌젙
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

    // 罹먯떆 留뚮즺 ?占쎈쭔 ?占쎈쾭 ?占쎌씠??遺덈윭?占쎄린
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
    // 1) ?占쏙옙? List ??寃쎌슦
    if (value is List) return value.join(', ');
    // 2) 臾몄옄?占쎌씤??JSON 諛곗뿴 ?占쏀깭
    if (value is String && value.trim().startsWith('[')) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is List) return decoded.join(', ');
      } catch (_) {}
    }
    // 3) ?占쎈컲 肄ㅻ쭏 援щ텇 臾몄옄??
    if (value is String) return value;
    return value.toString();
  }

  // ?占?占?占??占쎈∼占?異뷂옙???罹먯떆 諛섑솚 硫붿꽌???占?占?占?
  List<Map<String, dynamic>> _getDisplayRecommended(
      List<Map<String, dynamic>> recommendedList) {
    // 1) 罹먯떆 ?占쏀슚 湲곌컙 ?占쎌씠占?湲곗〈 罹먯떆 洹몌옙?占?
    if (_cacheTime != null &&
        DateTime.now().difference(_cacheTime!) < kCacheDuration) {
      return _cachedRecommendedList;
    }

    // 2) 罹먯떆 留뚮즺 ?占쎌뿉占??占쎈줈 媛깆떊
    _cacheTime = DateTime.now();

    // 2-1) 10占??占쎈뜡 異붿텧
    final shuffled = List<Map<String, dynamic>>.from(recommendedList)
      ..shuffle();
    final list10 = shuffled.take(10).toList();

    // ??釉붾씪?占쎈뱶 遺꾨━/蹂댁옣 ?占쎌씠 洹몌옙?占??占쎌슜
    _cachedRecommendedList = list10;

    // 3) 媛깆떊??罹먯떆?占??占?占쎌뒪?占쏀봽占?SharedPreferences???占??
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
    super.dispose();
  }

  void _onApplyChanged(String corpId, bool applied) {
    setState(() {
      // (1) _allData 媛깆떊
      _allData = _allData.map((item) {
        if (item['corpId'].toString() == corpId) {
          return {...item, 'applied': applied};
        }
        return item;
      }).toList();

      // (2) _cachedRecommendedList??媛숈씠 媛깆떊
      _cachedRecommendedList = _cachedRecommendedList.map((item) {
        if (item['corpId'].toString() == corpId) {
          return {...item, 'applied': applied};
        }
        return item;
      }).toList();
    });
  }

  /// (A) ?占쎈쾭?占쎌꽌 留ㅼ묶 ?占쎌씠??遺덈윭?占쎈뒗 ?占쎌닔
  Future<void> _fetchDataFromServer() async {
    try {
      // ?占쎌떆 API ??留ㅼ묶 ?占쎌씠?? matching_user_corp?userId=xxx
      final url = Uri.parse(
          'http://15.165.253.125:3000/matching_user_corp?userId=${widget.userId}');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final rawList = jsonDecode(response.body) as List<dynamic>;

        setState(() {
          // List<dynamic> ??List<Map<String,dynamic>> 蹂??
          _allData = rawList.map((e) => e as Map<String, dynamic>).toList();
          _isLoading = false;
        });
      } else {
        print("?占쎈쾭 ?占쎈떟 ?占쎈윭: ${response.statusCode}");
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print("?占쎌씠??遺덈윭?占쎈뒗 占??占쎈쪟 諛쒖깮: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// matchScore.total ?占쎌쟾 異붿텧 ?占쎌닔
  int _extractTotalScore(dynamic matchScore) {
    if (matchScore is int) {
      return matchScore;
    } else if (matchScore is Map<String, dynamic>) {
      return matchScore['total'] ?? 0;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    // (1) 濡쒕뵫 以묒씠占?濡쒕뵫 ?占쎈㈃ ?占쎌떆
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // ?占쎌젙 (紐⑤뱺 異붿쿇 湲곗뾽 ?占??
    List<Map<String, dynamic>> recommendedList =
        _allData.where((item) => (item['applied'] ?? false) == false).toList();
    List<Map<String, dynamic>> appliedList =
        _allData.where((item) => (item['applied'] ?? false) == true).toList();

    // 罹먯떆 ?占쎈뒗 ???占쎈뜡 10占?由ъ뒪??
    List<Map<String, dynamic>> displayRecommended =
        _getDisplayRecommended(recommendedList);

    // (3) ?占쎌젣 ?占쎌씠吏 ?占쎈뜑占?
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '메인',
        currentUserType: widget.currentUserType, // 'corp' ?占쎈뒗 'user'
      ),
      body: Column(
        children: [
          // ?占쎈떒 怨좎젙 占?
          const SizedBox(height: 30),
          // ?占쎈떒 ?占쎈ぉ(Info 踰꾩쟾 ?占쏙옙?)
          TopNavigationBarNomalFormMain(
            title: widget.title,
            currentUserType: widget.currentUserType,
          ),
          // ??占쏙옙
          Container(
            color: Colors.white, // ??占쏙옙 ??諛곌꼍
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.black, // ???占쏀깮 ??諛묒쨪 ?占쎌긽
              tabs: const [
                Tab(text: "異붿쿇諛쏉옙? 湲곗뾽"),
                Tab(text: "吏?占쏀븳 湲곗뾽"),
              ],
            ),
          ),

          // ??占쏙옙 占?
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 占?踰덉㎏ ?? 異붿쿇諛쏉옙? 湲곗뾽
                _buildGridView(displayRecommended,
                    blind:
                        false), // 異붿쿇(釉붾씪?占쎈뱶 紐⑤뱶)                // ??踰덉㎏ ?? 吏?占쏀븳 湲곗뾽
                _gridOrEmpty(appliedList, blind: false), // 吏??
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 移대뱶 由ъ뒪?占쏙옙? 鍮꾩뼱 ?占쎌쓣 ??"?占쎌쓬" ?占쎌떆
  Widget _buildCarouselContent(List<Map<String, dynamic>> dataList) {
    final visibleItems = dataList.take(6).toList();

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
      return const Center(
        child: Text(
          '현재 지원한 기업이 없습니다. 기업을 찾아보세요.',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
      );
    }
    return _buildGridView(list, blind: blind);
  }

  /// 데이터 리스트를 캐러셀로 보여주는 본문 위젯
  Widget _buildGridView(List<Map<String, dynamic>> dataList,
      {required bool blind}) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 24.h, bottom: 24.h),
            child: SizedBox(
              height: 520.h,
              child: _buildCarouselContent(dataList),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            child: AdSliderDb(),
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
            child: const CommunityPosts(),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: const CardAds(),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: const SearchNearbyButton(),
          ),
        ),
      ],
    );
  }

  /// 占??占쎌씠?占쎌쓣 移대뱶占??占쎈뜑占?(?占쎈낯 ?占쎌씪)
  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index, {
    required bool isBest,
    required String id,
  }) {
    return GestureDetector(
      onTap: () async {
        // 諛붾줈 ?占쎌꽭 吏꾩엯 (釉붾씪?占쎈뱶 ?占쎌젣/?占???占쎌쓬)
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
      child: _buildActualCard(item),
    );
  }

  Widget _buildActualCard(Map<String, dynamic> item) {
    final String corpName = (item['corpName'] ?? '모집 직무: ').toString();
    final String corpAddress = (item['corpAdrees'] ?? '모집 직무: ').toString();
    final String benefits = (item['workbenefits'] ?? '모집 직무: ').toString();
    final String workTypes = (item['corpWorkTypes'] ?? '모집 직무: ').toString();
    final String pay = (item['workPay'] ?? '모집 직무: ').toString();
    final String careerRequirement =
        (item['careerNoPref'] ?? '모집 직무: ').toString();
    final String intro = (item['corpSelfIntro'] ?? '모집 직무: ').toString();
    final bool isApplied = item['applied'] == true;
    final String imageUrl = (item['corpImage1'] ?? '모집 직무: ').toString();
    final String corpJobs = formatDynamicList(item['corpJobs']);
    final bool isVerified = item['verified'] == true ||
        item['corpCert'] == true ||
        item['certified'] == true;

    final infoPairs = <MapEntry<String, String>>[
      MapEntry('주소', corpAddress),
      MapEntry('복지', benefits),
      MapEntry('근무 형태', workTypes),
      MapEntry('급여', pay),
      MapEntry('경력 요건', careerRequirement),
    ]
        .where((entry) =>
            entry.value.trim().isNotEmpty && entry.value.trim() != '-')
        .toList();

    final List<String> infoTexts =
        infoPairs.map((entry) => '${entry.key}: ${entry.value}').toList();

    final String primaryDetail =
        corpJobs.trim().isNotEmpty ? '모집 직무: $corpJobs' : '모집 직무 정보를 확인하세요';

    final borderRadius = BorderRadius.circular(28);
    final textShadows = [
      Shadow(
          color: Colors.black.withOpacity(0.6),
          offset: const Offset(0, 1.5),
          blurRadius: 4),
      Shadow(
          color: Colors.black.withOpacity(0.28),
          offset: const Offset(0, 4),
          blurRadius: 12),
    ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withOpacity(0.45),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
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
                    Colors.black.withOpacity(0.03),
                    Colors.black.withOpacity(0.28),
                    Colors.black.withOpacity(0.6),
                  ],
                ),
              ),
            ),
            if (isApplied)
              const Positioned(
                top: 24,
                right: 24,
                child: _StatusBadge(label: '지원 완료'),
              ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 32,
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
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFamily: 'NotoSansKR',
                            shadows: textShadows,
                          ),
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.verified_rounded,
                          size: 20.sp,
                          color: const Color(0xFF4FC3F7),
                        ),
                      ],
                    ],
                  ),
                  if (infoTexts.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    ...infoTexts.map(
                      (text) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            fontFamily: 'NotoSansKR',
                            shadows: textShadows,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (intro.trim().isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      intro.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.sp,
                        color: Colors.white,
                        height: 1.4,
                        fontFamily: 'NotoSansKR',
                        shadows: textShadows,
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Expanded(
                        child: _PrimaryActionChip(
                          icon: Icons.work_outline,
                          label: primaryDetail,
                        ),
                      ),
                      const SizedBox(width: 20),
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

/// ?占쎈떒 怨좎젙 占?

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
    return Stack(
      alignment: Alignment.center,
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: widget.items.length,
          onPageChanged: (index) => setState(() => _current = index),
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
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
        opacity: enabled ? 1 : 0.3,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: enabled
              ? const BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Color.fromARGB(120, 0, 0, 0),
                      blurRadius: 16,
                      offset: Offset(0, 8),
                    ),
                  ],
                )
              : const BoxDecoration(),
          child: Icon(icon, color: Colors.white, size: 30),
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
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(color: Colors.black12);
        },
        errorBuilder: (_, __, ___) => Image.asset(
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(24),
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
            color: Colors.black87,
            size: 20,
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
                color: Colors.black87,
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
      padding: const EdgeInsets.all(4),
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color.fromARGB(140, 0, 0, 0),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: const Icon(
        Icons.search,
        color: Colors.white,
        size: 32,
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
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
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
                  Colors.black.withOpacity(0.03),
                  Colors.black.withOpacity(0.22),
                  Colors.black.withOpacity(0.5),
                ],
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 32,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const _SkeletonBar(width: 200, height: 20),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    _SkeletonBar(width: 150, height: 16),
                    _SkeletonBar(width: 130, height: 16),
                    _SkeletonBar(width: 165, height: 16),
                    _SkeletonBar(width: 140, height: 16),
                  ],
                ),
                const SizedBox(height: 16),
                const _SkeletonBar(width: 220, height: 16),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    const Icon(
                      Icons.search,
                      color: Colors.white54,
                      size: 30,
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
        borderRadius: BorderRadius.circular(12),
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
