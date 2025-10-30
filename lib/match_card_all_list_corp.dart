// Company login state (shows user list cards in a horizontal carousel)

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trustjob/match_card_corp.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form_main.dart';
import 'package:trustjob/components/bottom_nv.dart';

import 'components/ads_card.dart';
import 'components/ads_user.dart';
import 'components/big_ads.dart';
import 'components/community_posts_corp.dart';
import 'components/search_nearby_button_corp.dart';
import 'components/watermarked_image.dart';
import 'string_list_parser.dart';
import 'widgets/safe_network_image.dart';

const Duration kCacheDuration = Duration(minutes: 1);

class MatchCardAllListCorp extends StatefulWidget {
  const MatchCardAllListCorp({
    super.key,
    required this.title,
    required this.corpId,
  });

  final String title;
  final String corpId;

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

  Future<void> _fetchDataFromServer() async {
    if (_busy) return;
    _busy = true;
    try {
      final url = Uri.parse(
        'https://api.itlab.io.kr/matching_corp_user/company?corpId=${widget.corpId}',
      );
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final rawList = jsonDecode(response.body) as List<dynamic>;
        setState(() {
          _allData = rawList.map((e) => e as Map<String, dynamic>).toList();
          _isLoading = false;
        });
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

    String? selectedReason;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(
                '$userName 신고하기',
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
                          _submitReport(userId, selectedReason!);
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
  Future<void> _submitReport(String userId, String reason) async {
    try {
      final url = Uri.parse('https://api.itlab.io.kr/reports');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'reporter_id': widget.corpId,
          'reporter_type': 'corp',
          'reported_id': userId,
          'reported_type': 'user',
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
      debugPrint('신고 제출 중 오류: $e');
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

    final recommendedList =
        _allData.where((item) => (item['applied'] ?? false) == false).toList();
    final appliedList = _allData
        .where((item) => (item['hasApplied'] ?? false) == true)
        .toList();
    final likedList =
        _allData.where((item) => (item['isLiked'] ?? false) == true).toList();

    final displayRecommended = _getDisplayRecommended(recommendedList);

    final media = MediaQuery.of(context);
    final double navHeight = media.padding.top + 60.h + 24.h; // top padding + title area + tab area

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const BottomNavigationBarWidget(
        selectedMenu: '데일리',
        currentUserType: 'corp',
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
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 16.h),
              child: const AdSliderDb(),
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
            padding: EdgeInsets.only(top: 24.h, bottom: 24.h),
            child: SizedBox(
              height: 520.h,
              child: _MatchCardCarousel(
                items: list,
                itemBuilder: (context, item, index) =>
                    _buildCard(context, item, index),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 16.h),
            child: const AdSliderDb(),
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
                          label: userJobs.trim().isNotEmpty
                              ? userJobs
                              : '정보 없음',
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
