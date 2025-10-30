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
import 'components/community_posts.dart';
import 'components/ads_card.dart';
import 'components/search_nearby_button.dart';
import 'components/watermarked_image.dart';
import 'widgets/safe_network_image.dart';
import 'dart:async';
import 'components/ads_company.dart';


const Duration kCacheDuration = Duration(minutes: 1);

class MatchCardAllList extends StatefulWidget {
  final String title;
  final String userId;
  final String currentUserType;

  const MatchCardAllList({
    Key? key,
    required this.title,
    required this.userId,
    required this.currentUserType,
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
    final shuffled = List<Map<String, dynamic>>.from(recommendedList)
      ..shuffle();
    final list10 = shuffled.take(10).toList();
    _cachedRecommendedList = list10;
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


  Future<void> _fetchDataFromServer() async {
    try {
      final url = Uri.parse(
          'https://api.itlab.io.kr/matching_user_corp?userId=${widget.userId}');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final rawList = jsonDecode(response.body) as List<dynamic>;

        setState(() {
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

    String? selectedReason;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(
                '$corpName 신고하기',
                style: const TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<String>(
                    title: const Text('허위 정보', style: TextStyle(fontFamily: 'NotoSansKR')),
                    value: '허위 정보',
                    groupValue: selectedReason,
                    onChanged: (value) {
                      setState(() {
                        selectedReason = value;
                      });
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('부적절한 내용', style: TextStyle(fontFamily: 'NotoSansKR')),
                    value: '부적절한 내용',
                    groupValue: selectedReason,
                    onChanged: (value) {
                      setState(() {
                        selectedReason = value;
                      });
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('스팸', style: TextStyle(fontFamily: 'NotoSansKR')),
                    value: '스팸',
                    groupValue: selectedReason,
                    onChanged: (value) {
                      setState(() {
                        selectedReason = value;
                      });
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('기타', style: TextStyle(fontFamily: 'NotoSansKR')),
                    value: '기타',
                    groupValue: selectedReason,
                    onChanged: (value) {
                      setState(() {
                        selectedReason = value;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    '취소',
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      color: Colors.grey,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: selectedReason == null
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          _submitReport(corpId, selectedReason!);
                        },
                  child: const Text(
                    '신고',
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // 신고 제출
  Future<void> _submitReport(String corpId, String reason) async {
    try {
      final url = Uri.parse('https://api.itlab.io.kr/reports');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'reporter_id': widget.userId,
          'reporter_type': 'user',
          'reported_id': corpId,
          'reported_type': 'corp',
          'reason': reason,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showReportConfirmation();
        setState(() {
          _isReportMode = false;
          _selectedReportCardId = null;
        });
      } else {
        // 서버 응답 메시지 파싱
        try {
          final responseData = jsonDecode(response.body);
          final message = responseData['message'] ?? '신고 제출에 실패했습니다.';
          _showErrorDialog(message);
        } catch (_) {
          _showErrorDialog('신고 제출에 실패했습니다.');
        }
      }
    } catch (e) {
      print('신고 제출 중 오류: $e');
      _showErrorDialog('신고 제출 중 오류가 발생했습니다.');
    }
  }

  // 신고 완료 확인 다이얼로그
  void _showReportConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            '신고 완료',
            style: TextStyle(
              fontFamily: 'NotoSansKR',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            '신고가 접수되었습니다.',
            style: TextStyle(fontFamily: 'NotoSansKR'),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                '확인',
                style: TextStyle(fontFamily: 'NotoSansKR'),
              ),
            ),
          ],
        );
      },
    );
  }

  // 오류 다이얼로그
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            '오류',
            style: TextStyle(
              fontFamily: 'NotoSansKR',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            message,
            style: const TextStyle(fontFamily: 'NotoSansKR'),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                '확인',
                style: TextStyle(fontFamily: 'NotoSansKR'),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    List<Map<String, dynamic>> recommendedList =
        _allData.where((item) => (item['applied'] ?? false) == false).toList();
    List<Map<String, dynamic>> appliedList =
        _allData.where((item) => (item['applied'] ?? false) == true).toList();

    List<Map<String, dynamic>> displayRecommended =
        _getDisplayRecommended(recommendedList);

    final media = MediaQuery.of(context);
    final double navHeight = media.padding.top + 60.h + 24.h; // top padding + title area + tab area

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '데일리',
        currentUserType: widget.currentUserType,
      ),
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
                    padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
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
                        Colors.black.withOpacity(0.15),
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
              child: AdSliderDb(),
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
    final String careerRequirement =
        (item['careerNoPref'] ?? '').toString();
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
        final height = constraints.hasBoundedHeight && constraints.maxHeight.isFinite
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
