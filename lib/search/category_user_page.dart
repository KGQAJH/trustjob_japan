//회사 로그인 > 유저 노출

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';
import 'package:trustjob/components/ads_company.dart';
import '../components/big_ads2.dart';
import '../components/ads_user_search.dart';
import '../components/watermarked_image.dart';
import '../my_profile/corp/profile_corp.dart';
import 'nearmap.dart';
import '../components/bottom_nv.dart';
import '../components/popup/popup_select_job_search.dart';
import 'package:shared_preferences/shared_preferences.dart'; // corpId 저장소
import '../maching_card/user/match_card_corp.dart';
import '../components/popup/search_filter_job.dart';
import '../components/popup/search_filter_local.dart';
import '../components/popup/popup_single_filter.dart'; // 전체 필터용
import '../components/popup/popup_select_job.dart'; // 직종 데이터용
import '../components/popup/search_filter_recruitment.dart'; // 채용정보 필터
import '../components/popup/search_filter_ect.dart'; // 기타 필터
import 'dart:async';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

// 스켈레톤 UI 위젯 (흰색 그라데이션 애니메이션)
class ShimmerSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const ShimmerSkeleton({
    Key? key,
    required this.width,
    required this.height,
    this.borderRadius,
  }) : super(key: key);

  @override
  State<ShimmerSkeleton> createState() => _ShimmerSkeletonState();
}

class _ShimmerSkeletonState extends State<ShimmerSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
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
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
          ),
          child: ClipRRect(
            borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
            child: Stack(
              children: [
                // 배경 (회색)
                Container(
                  width: widget.width,
                  height: widget.height,
                  color: Colors.grey[300],
                ),
                // 흰색 그라데이션이 좌측에서 우측으로 흘러가는 효과
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(
                      (widget.width * 2) * _controller.value - widget.width,
                      0,
                    ),
                    child: Container(
                      width: widget.width * 0.6,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.transparent,
                            Colors.white.withOpacity(0.6),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.5, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class CategoryUserPage extends StatefulWidget {
  final Function(String)? onSearchChanged;
  final String? initialSearchKeyword;

  const CategoryUserPage({
    Key? key,
    this.onSearchChanged,
    this.initialSearchKeyword,
  }) : super(key: key);

  @override
  _CategoryUserPageState createState() => _CategoryUserPageState();
}

class _FilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  _FilterHeaderDelegate({
    required this.child, 
    required this.height,
    required this.isScrolled,
  });
  final Widget child;
  final double height;
  final bool isScrolled;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox(
      height: height,
      child: Material(
        color: Colors.white,
        elevation: overlapsContent ? 2 : 0,
        clipBehavior: Clip.none,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 필터 칩 컨텐츠
            Positioned.fill(
              child: child,
            ),
            // 그라데이션 오버레이 (필터칩 프레임 하단에서 아래로)
            if (isScrolled)
              Positioned(
                bottom: -50.h, // 필터칩 프레임 하단에서 아래로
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
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _FilterHeaderDelegate oldDelegate) {
    return oldDelegate.child != child || 
           oldDelegate.height != height ||
           oldDelegate.isScrolled != isScrolled;
  }
}

class _CategoryUserPageState extends State<CategoryUserPage>
    with SingleTickerProviderStateMixin {
  TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _userList = [];
  // 검색 전 상태 플래그
  bool _hasSearched = false;
  // _selectedFilters: 드롭다운 및 간단한 칩에서 선택한 필터 조건을 저장 (예: {"지역": "서울", "업종": "요식업"})
  Map<String, dynamic> _selectedFilters = {};
  bool _isScrolled = false; // 상/하 스크롤 감지
  final ScrollController _scrollController = ScrollController();
  // 무한 스크롤 관련
  int _displayedCount = 5; // 현재 표시된 유저 수
  bool _isLoading = false; // 로딩 상태

  String _jobCategory = ''; // 대분류
  String _jobSubCategory = ''; // 중분류
  String _jobItem = ''; // 소분류(leaf)
  String? _corpId;
  String? _userId;
  void _onLike(bool isLiked) {
    print('찜 상태: $isLiked'); // 실제 구현 시 서버로 찜 상태 전송 등 처리 가능
  }

  /// ── 키 범주(‘170 이상 ~ 175 미만’ 등) 매칭 함수 ──────────────────
  bool _matchHeight(String rawHeight, List<String> ranges) {
    // 유저 키 → 숫자(double)로 변환
    final hNum = double.tryParse(
        rawHeight.replaceAll(RegExp(r'[^0-9.]'), '')); // '172cm'→172
    if (hNum == null) return false;

    for (final r in ranges) {
      // 숫자만 추출

      // ✔️ 최종: 백슬래시 하나만
      final nums = RegExp(r'\d+')
          .allMatches(r)
          .map((m) => int.parse(m.group(0)!))
          .toList();

      if (r.contains('미만') && nums.length == 1) {
        if (hNum < nums[0]) return true; // '150 미만'
      } else if (r.contains('이상') && !r.contains('미만') && nums.length == 1) {
        if (hNum >= nums[0]) return true; // '180 이상'
      } else if (r.contains('이상') && r.contains('미만') && nums.length == 2) {
        if (hNum >= nums[0] && hNum < nums[1]) return true; // '170 이상 ~ 175 미만'
      }
    }
    return false;
  }

  //  라벨 → PopupSort 섹션 키 매핑
  String? _labelToSection(String label) {
    switch (label) {
      case '업종':
        return 'job';
      case '지역':
        return 'city';
      case '나이':
        return 'workcorpeminfo';
      case '성별':
        return 'workcorpeminfo';
      case '경력':
        return 'workcorpeminfo';
      case '국적':
        return 'workcorpeminfo';
      case '근무형태':
        return 'workType';
      case '최소근무':
        return 'workinput1';
      case '출근날짜':
        return 'workinput1';
      case '경험':
        return 'userkeyword';
      case '성격':
        return 'userkeyword';
      case '성격유형검사':
        return 'userkeyword';
      case '급여':
        return 'workinput1';
      case '흡연':
        return 'workstate2';
      case '음주':
        return 'workstate2';
      case '종교':
        return 'workstate2';
      case '특기':
        return 'usercareer';
      default:
        return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadCorpId(); // ✅ userId 로드
    
    // 초기 진입 시 전체 유저 목록 로드
    _fetchCompanies();
    
    // 스크롤 리스너 추가
    _scrollController.addListener(_onScroll);

    // 초기 검색어가 있으면 검색 실행
    if (widget.initialSearchKeyword != null &&
        widget.initialSearchKeyword!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        handleSearch(widget.initialSearchKeyword!);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // 스크롤 감지하여 무한 스크롤 구현
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    
    final isScrolled = _scrollController.position.pixels > 10;
    if (_isScrolled != isScrolled) {
      setState(() {
        _isScrolled = isScrolled;
      });
    }
    
    // 배너형 광고까지 스크롤이 내려가면 추가로 5개를 더 보여줌
    // 광고는 5개째 아래에 있으므로, 광고 위치까지 스크롤하면 추가 로드
    final filtered = _getFilteredUserList();
    final hasAd = filtered.length >= 5;
    final adPosition = hasAd ? 5 : -1;
    
    // 광고가 있는 경우: 광고 위치 + 약간의 여유 공간까지 스크롤하면 추가 로드
    // 광고가 없는 경우: 최하단 근처에 도달하면 추가 로드
    final threshold = hasAd 
        ? (_scrollController.position.maxScrollExtent * 0.7) // 광고 위치 근처
        : (_scrollController.position.maxScrollExtent - 200); // 최하단 근처
    
    if (_scrollController.position.pixels >= threshold) {
      _loadMoreUsers();
    }
  }

  // 추가 유저 로드
  void _loadMoreUsers() {
    if (_isLoading) return; // 이미 로딩 중이면 무시
    
    final filtered = _getFilteredUserList();
    if (_displayedCount >= filtered.length) return; // 더 이상 로드할 항목이 없으면 무시
    
    setState(() {
      _isLoading = true;
    });
    
    // 1초 후 다음 5개 표시 (로딩 UI 표시 및 과부하 방지를 위한 딜레이)
    Future.delayed(Duration(milliseconds: 1000), () {
      if (mounted) {
        setState(() {
          _displayedCount = (_displayedCount + 5).clamp(0, filtered.length);
          _isLoading = false;
        });
      }
    });
  }

  Future<void> _loadCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _corpId = prefs.getString('corpId') ?? '';
    });
  }

  Future<void> _fetchCompanies() async {
    try {
      final response =
          await http.get(Uri.parse('${AppConfig.apiBaseUrl}/alluser'));

      if (!mounted) return; // ⬅️ 추가! 페이지가 살아있을 때만 진행

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final List<dynamic> data = jsonResponse['data'];
        setState(() {
          _userList = data.cast<Map<String, dynamic>>();
          // 최초 진입 시에도 목록이 있으면 검색 상태로 전환
          if (!_hasSearched && _userList.isNotEmpty) {
            _hasSearched = true;
            _displayedCount = 5; // 초기 5개 표시
          }
        });
      } else {
        throw Exception('서버 응답 실패: ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return; // ⬅️ 에러 처리도 동일
      print('회사 데이터 로딩 실패: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildScrollView();
  }

  Widget _buildScrollView() {
    // 검색 전: 빈 화면 + 안내 문구 (필터칩 포함)
    if (!_hasSearched) {
      return NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.axis == Axis.vertical) {
            final isScrolled = notification.metrics.pixels > 10;
            if (_isScrolled != isScrolled) {
              setState(() {
                _isScrolled = isScrolled;
              });
            }
          }
          return false;
        },
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              floating: false,
              delegate: _FilterHeaderDelegate(
                child: SizedBox(height: 56.h, child: _buildSortChips()),
                height: 56.h,
                isScrolled: _isScrolled,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 0),
                child: const AdComponentUserSearch(userId: '', corpId: ''),
              ),
            ),
            // ✅ 프리미엄 광고 하단 구분선 (골드 그라데이션)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.only(top: 8, bottom: 12),
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Color(0xFFEAB349),
                      Color(0xFFEAB349),
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.15, 0.85, 1.0],
                  ),
                ),
              ),
            ),
            SliverFillRemaining(
              child: Center(
                child: Text(
                  '검색을 진행해 주세요',
                  style: TextStyle(
                      color: Colors.black54,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ),
            // ✅ BigAds 항상 최하단 배치
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: 16.h, bottom: 8.h),
                child: const AdSlider2(horizontalPadding: 0),
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: 20.h)),
          ],
        ),
      );
    }

    final filtered = _getFilteredUserList();
    final displayedList = filtered.take(_displayedCount).toList();
    final hasMore = _displayedCount < filtered.length;

    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            // 수직 스크롤만 감지 (CustomScrollView의 스크롤만)
            if (notification.metrics.axis == Axis.vertical) {
              final isScrolled = notification.metrics.pixels > 10;
              if (_isScrolled != isScrolled) {
                setState(() {
                  _isScrolled = isScrolled;
                });
              }
            }
            return false; // 이벤트 전파 허용
          },
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                floating: false,
                delegate: _FilterHeaderDelegate(
                  child: SizedBox(height: 56, child: _buildSortChips()),
                  height: 56,
                  isScrolled: _isScrolled,
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 0),
                  child: AdComponentUserSearch(userId: _userId ?? '', corpId: _corpId ?? ''),
                ),
              ),
              // ✅ 프리미엄 광고 하단 구분선 (골드 그라데이션)
              SliverToBoxAdapter(
                child: Container(
                  margin: EdgeInsets.only(top: 8.h, bottom: 12.h),
                  height: 2.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Color(0xFFEAB349),
                        Color(0xFFEAB349),
                        Colors.transparent,
                      ],
                      stops: [0.0, 0.15, 0.85, 1.0],
                    ),
                  ),
                ),
              ),
              // 유저 목록
              if (displayedList.isNotEmpty)
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      return _builduserCard(displayedList[index], index);
                    },
                    childCount: displayedList.length,
                  ),
                )
              else if (_hasSearched && filtered.isEmpty)
                SliverToBoxAdapter(
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 40.h),
                    alignment: Alignment.center,
                    child: Text(
                      '검색 결과가 없습니다',
                      style: TextStyle(
                          color: Colors.black54,
                          fontSize: 16,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              // 로딩 UI (더 불러올 항목이 있을 때만 표시)
              if (_isLoading && hasMore)
                SliverToBoxAdapter(
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 30.h),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 100.w,
                            height: 100.h,
                            child: Lottie.asset(
                              'assets/lottie/loading_ui.json',
                              fit: BoxFit.contain,
                            ),
                          ),
                          SizedBox(height: 12.h),
                          Text(
                            '추가 목록을 불러오는 중...',
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              // ✅ BigAds 항상 최하단 배치
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: 16.h, bottom: 8.h),
                  child: const AdSlider2(horizontalPadding: 0),
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: 20.h)),
            ],
          ),
        ),
      ],
    );
  }

  void handleSearch(String keyword) {
    keyword = keyword.trim();
    setState(() {
      if (keyword.isEmpty) {
        _selectedFilters.remove('keyword'); // 공백이면 필터 제거
        // 다른 필터가 없으면 검색 전 상태로 전환
        _hasSearched = _selectedFilters.isNotEmpty;
        if (!_hasSearched) {
          // 필터가 없으면 전체 목록 표시를 위해 _displayedCount 초기화
          _displayedCount = 5;
        }
      } else {
        _selectedFilters['keyword'] = keyword; // 영문 키로 통일
        _hasSearched = true;
        _displayedCount = 5; // 검색 시 표시 개수 초기화
      }
    });
    if (_hasSearched) {
      _fetchCompanies(); // 최초 검색 시점에만 서버에서 목록 로드
    }
    // 콜백 호출
    if (widget.onSearchChanged != null) {
      widget.onSearchChanged!(keyword);
    }
  }

  // 선택된 필터 개수 계산 (한글 키만 카운트하여 중복 방지)
  int get _selectedFilterCount {
    int count = 0;
    // 한글 키만 카운트 (영문 키는 중복이므로 제외)
    final koreanKeys = ['직종', '업종', '지역', '나이', '성별', '최종학력', '경력', '국적', '근무형태', '최소근무', '출근날짜', '경험', '성격', '성격유형검사', '급여', '흡연', '음주', '종교', '특기'];
    for (final key in koreanKeys) {
      final value = _selectedFilters[key];
      if (value != null) {
        if (value is List) {
          if (value.isNotEmpty) count++;
        } else if (value.toString().isNotEmpty) {
          count++;
        }
      }
    }
    return count;
  }

  Widget _buildSortChips() {
    // 필터가 선택되면 '전체' 칩을 숨김
    final bool hasSelectedFilters = _selectedFilterCount > 0;
    
    return Container(
      color: Color(0xFFF5F5F5), // 연한 회색 배경
      child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          // 필터 아이콘 (가장 좌측, 3D 뉴모피즘 스타일)
          if (hasSelectedFilters)
            Container(
              margin: EdgeInsets.only(right: 8),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  GestureDetector(
                    onTap: () {
                      // 필터 아이콘 클릭 시 전체 필터 팝업 열기
                      _showAllFiltersPopup();
                    },
                    child: Container(
                      width: 48.w,
                      height: 48.h,
                      decoration: BoxDecoration(
                        color: Color(0xFFE8E8E8),
                        shape: BoxShape.circle,
                        boxShadow: [
                          // 외곽 어두운 그림자 (오른쪽 아래)
                          BoxShadow(
                            color: Colors.grey.shade400,
                            offset: Offset(4.w, 4.h),
                            blurRadius: 8.r,
                            spreadRadius: 1.w,
                          ),
                          // 외곽 밝은 그림자 (왼쪽 위)
                          BoxShadow(
                            color: Colors.white,
                            offset: Offset(-4.w, -4.h),
                            blurRadius: 8.r,
                            spreadRadius: 1.w,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          Icons.tune,
                          color: Colors.grey[700],
                          size: 24.sp,
                        ),
                      ),
                    ),
                  ),
                  // 필터 개수 배지
                  Positioned(
                    top: -4.h,
                    right: -4.w,
                    child: Container(
                      width: 20.w,
                      height: 20.h,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                        child: Text(
                          '$_selectedFilterCount',
                        textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                          fontSize: 11.sp,
                            fontWeight: FontWeight.bold,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Wrap(
                spacing: 8.w,
                children: [
                  _buildDropdownChip('직종'),
                  _buildDropdownChip('지역'),
                  _buildDropdownChip('채용정보'),
                  _buildDropdownChip('기타'),
                ],
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }

  // 전체 필터 팝업 표시
  void _showAllFiltersPopup() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (_) => PopupSingleFilter(
        filterType: '전체 필터',
        initialValues: _selectedFilters,
      ),
    );

    if (result == null || !mounted) return;

    // 모두 초기화 처리
    if (result.containsKey('_reset') && result['_reset'] == true) {
      setState(() {
        _selectedFilters.clear();
        _hasSearched = false;
        _displayedCount = 5;
      });
      // 초기화 후 전체 목록 다시 로드
      _fetchCompanies();
      return;
    }

    // 필터 결과 처리
    setState(() {
      result.forEach((key, value) {
        // _reset 키는 건너뛰기
        if (key == '_reset') return;
        
        // 빈 리스트인 경우 필터 해제
        if (value is List && value.isEmpty) {
          switch (key) {
            case 'job':
            case 'job_filter':
              _selectedFilters.remove('직종');
              _selectedFilters.remove('업종');
              _selectedFilters.remove('job');
              _selectedFilters.remove('job_filter');
              break;
            case 'city':
              _selectedFilters.remove('지역');
              _selectedFilters.remove('city');
              break;
            case 'gender':
              _selectedFilters.remove('성별');
              _selectedFilters.remove('gender');
              break;
            case 'education':
              _selectedFilters.remove('최종학력');
              _selectedFilters.remove('education');
              break;
            case 'career':
              _selectedFilters.remove('경력');
              _selectedFilters.remove('career');
              break;
            case 'workType':
              _selectedFilters.remove('근무형태');
              _selectedFilters.remove('workType');
              break;
            case 'salary':
              _selectedFilters.remove('급여');
              _selectedFilters.remove('salary');
              break;
            case 'nationality':
              _selectedFilters.remove('국적');
              _selectedFilters.remove('nationality');
              break;
            case 'smoke':
              _selectedFilters.remove('흡연');
              _selectedFilters.remove('smoke');
              break;
            case 'drunk':
              _selectedFilters.remove('음주');
              _selectedFilters.remove('drunk');
              break;
            case 'religion':
              _selectedFilters.remove('종교');
              _selectedFilters.remove('religion');
              break;
          }
          return; // 다음 항목으로
        }
        
        // 유저 검색 필터 키 매핑
        switch (key) {
          case 'job':
          case 'job_filter':
            _selectedFilters['직종'] = value;
            _selectedFilters['업종'] = value;
            _selectedFilters['job'] = value;
            if (key == 'job_filter') {
              _selectedFilters['job_filter'] = value;
            }
            break;
          case 'city':
            _selectedFilters['지역'] = value;
            _selectedFilters['city'] = value;
            break;
          case 'age':
            _selectedFilters['나이'] = value;
            _selectedFilters['age'] = value;
            break;
          case 'gender':
            _selectedFilters['성별'] = value;
            _selectedFilters['gender'] = value;
            break;
          case 'education':
            _selectedFilters['최종학력'] = value;
            _selectedFilters['education'] = value;
            break;
          case 'career':
            _selectedFilters['경력'] = value;
            _selectedFilters['career'] = value;
            break;
          case 'nationality':
            _selectedFilters['국적'] = value;
            _selectedFilters['nationality'] = value;
            break;
          case 'workType':
            _selectedFilters['근무형태'] = value;
            _selectedFilters['workType'] = value;
            break;
          case 'minwork':
            _selectedFilters['최소근무'] = value;
            _selectedFilters['minwork'] = value;
            break;
          case 'jobExperience':
            _selectedFilters['경험'] = value;
            _selectedFilters['jobExperience'] = value;
            break;
          case 'appealStatus':
            _selectedFilters['성격'] = value;
            _selectedFilters['appealStatus'] = value;
            break;
          case 'mbti':
            _selectedFilters['성격유형검사'] = value;
            _selectedFilters['mbti'] = value;
            break;
          case 'salary':
            _selectedFilters['급여'] = value;
            _selectedFilters['salary'] = value;
            break;
          case 'smoke':
            _selectedFilters['흡연'] = value;
            _selectedFilters['smoke'] = value;
            break;
          case 'drunk':
            _selectedFilters['음주'] = value;
            _selectedFilters['drunk'] = value;
            break;
          case 'religion':
            _selectedFilters['종교'] = value;
            _selectedFilters['religion'] = value;
            break;
          case 'specialty':
            _selectedFilters['특기'] = value;
            _selectedFilters['specialty'] = value;
            break;
        }
      });
      _hasSearched = true;
      _displayedCount = 5;
    });
    _fetchCompanies();
  }

  // 필터가 선택되었는지 확인
  bool _isFilterSelected(String label) {
    switch (label) {
      case '직종':
        return _selectedFilters.containsKey('직종') || _selectedFilters.containsKey('업종') || _selectedFilters.containsKey('job');
      case '지역':
        return _selectedFilters.containsKey('지역') || _selectedFilters.containsKey('city');
      case '채용정보':
        return _selectedFilters.containsKey('성별') || _selectedFilters.containsKey('gender') ||
               _selectedFilters.containsKey('최종학력') || _selectedFilters.containsKey('education') ||
               _selectedFilters.containsKey('경력') || _selectedFilters.containsKey('career') ||
               _selectedFilters.containsKey('근무형태') || _selectedFilters.containsKey('workType') ||
               _selectedFilters.containsKey('급여') || _selectedFilters.containsKey('salary') ||
               _selectedFilters.containsKey('국적') || _selectedFilters.containsKey('nationality');
      case '기타':
        return _selectedFilters.containsKey('흡연') || _selectedFilters.containsKey('smoke') ||
               _selectedFilters.containsKey('음주') || _selectedFilters.containsKey('drunk') ||
               _selectedFilters.containsKey('종교') || _selectedFilters.containsKey('religion');
      default:
        return false;
    }
  }

  Widget _buildDropdownChip(String label) {
    final bool isSelected = _isFilterSelected(label);
    
    return GestureDetector(
      onTap: () async {
        await _handleChipTap(label);
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: Color(0xFFE8E8E8),
          borderRadius: BorderRadius.circular(25.r),
          boxShadow: [
            // 외곽 어두운 그림자 (오른쪽 아래)
            BoxShadow(
              color: Colors.grey.shade400,
              offset: Offset(3.w, 3.h),
              blurRadius: 6.r,
              spreadRadius: 1.w,
            ),
            // 외곽 밝은 그림자 (왼쪽 위)
            BoxShadow(
              color: Colors.white,
              offset: Offset(-3.w, -3.h),
              blurRadius: 6.r,
              spreadRadius: 1.w,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
        label,
        style: TextStyle(
                color: isSelected ? Color(0xFFEAB349) : Colors.grey[700],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 14.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleChipTap(String label) async {
        /* ───────────── 전체(초기화) 전용 처리 ───────────── */
        if (label == '전체') {
          setState(() {
            _selectedFilters.clear(); // 모든 필터 해제
            _hasSearched = false; // 검색 전 상태
            _displayedCount = 5; // 표시 개수 초기화
          });
          return; // 팝업 열지 않고 종료
        }
        /* ───────────── 기본(필터) 처리 ───────────── */

        // 1) 단일 필터 팝업을 열고, 결과(Map<String,dynamic>)를 바로 받음
        final result = await showDialog<Map<String, dynamic>>(
          context: context,
          barrierDismissible: false,
          builder: (_) {
            switch (label) {
              case '직종':
                return SearchFilterJob(initialValues: _selectedFilters);
              case '지역':
                return SearchFilterLocal(initialValues: _selectedFilters);
              case '채용정보':
                return SearchFilterRecruitment(initialValues: _selectedFilters);
              case '기타':
                return SearchFilterEct(initialValues: _selectedFilters);
              default:
                return Container(); // 지원하지 않는 필터
            }
          },
        );

        // 2) 사용자가 '닫기'만 눌렀거나, 이미 페이지가 dispose 된 경우
        if (result == null || !mounted) return;

        // 3) 영문 키 → 한글 라벨 매핑 후 필터 저장
        setState(() {
          result.forEach((key, value) {
            // 빈 리스트인 경우 필터 해제
            if (value is List && value.isEmpty) {
              switch (key) {
                case 'job':
                case 'job_filter':
                  _selectedFilters.remove('업종');
                  _selectedFilters.remove('job');
                  _selectedFilters.remove('job_filter');
                  break;
                case 'city':
                  _selectedFilters.remove('지역');
                  _selectedFilters.remove('city');
                  break;
                case 'education':
                  _selectedFilters.remove('최종학력');
                  _selectedFilters.remove('education');
                  break;
                case 'career':
                  _selectedFilters.remove('경력');
                  _selectedFilters.remove('career');
                  break;
                case 'gender':
                  _selectedFilters.remove('성별');
                  _selectedFilters.remove('gender');
                  break;
                case 'nationality':
                  _selectedFilters.remove('국적');
                  _selectedFilters.remove('nationality');
                  break;
                case 'workType':
                  _selectedFilters.remove('근무형태');
                  _selectedFilters.remove('workType');
                  break;
                case 'salary':
                  _selectedFilters.remove('급여');
                  _selectedFilters.remove('salary');
                  break;
                case 'smoke':
                  _selectedFilters.remove('흡연');
                  _selectedFilters.remove('smoke');
                  break;
                case 'drunk':
                  _selectedFilters.remove('음주');
                  _selectedFilters.remove('drunk');
                  break;
                case 'religion':
                  _selectedFilters.remove('종교');
                  _selectedFilters.remove('religion');
                  break;
                case 'benefits':
                  _selectedFilters.remove('복지');
                  _selectedFilters.remove('benefits');
                  break;
                case 'employee':
                  _selectedFilters.remove('규모');
                  _selectedFilters.remove('employee');
                  break;
              }
              return; // 다음 항목으로
            }
            
            switch (key) {
              case 'job':
              case 'job_filter':
                _selectedFilters['업종'] = value;
                _selectedFilters['job'] = value;
                // job_filter가 있으면 그것을 우선 사용 (하위 항목만)
                if (value is Map && value.containsKey('job_filter')) {
                  _selectedFilters['job_filter'] = value['job_filter'];
                } else if (value is Map && value.containsKey('job')) {
                  // job 값에서 하위 항목만 추출
                  final jobData = PopupSelectJob.categorizedItems;
                  final allSubItems = <String>[];
                  jobData.forEach((category, items) {
                    allSubItems.addAll(items);
                  });
                  final jobList = value['job'] is List ? List<String>.from(value['job']) : [value['job'].toString()];
                  final subItemsOnly = jobList.where((v) => allSubItems.contains(v)).toList();
                  if (subItemsOnly.isNotEmpty) {
                    _selectedFilters['job_filter'] = subItemsOnly;
                  }
                }
                break;
              case 'city':
                // 지역 필터는 구 단위로 저장 (하위 항목)
                _selectedFilters['지역'] = value;
                _selectedFilters['city'] = value;
                break;
              case 'age':
                _selectedFilters['나이'] = value;
                _selectedFilters['age'] = value;
                break;
              case 'gender':
                _selectedFilters['성별'] = value;
                _selectedFilters['gender'] = value;
                break;
              case 'education':
                _selectedFilters['최종학력'] = value;
                _selectedFilters['education'] = value;
                break;
              case 'career':
                _selectedFilters['경력'] = value;
                _selectedFilters['career'] = value;
                break;
              case 'nationality':
                _selectedFilters['국적'] = value;
                _selectedFilters['nationality'] = value;
                break;
              case 'workType':
                _selectedFilters['근무형태'] = value;
                _selectedFilters['workType'] = value;
                break;
              case 'minwork':
                _selectedFilters['최소근무'] = value;
                _selectedFilters['minwork'] = value;
                break;
              case 'jobExperience':
                _selectedFilters['경험'] = value;
                _selectedFilters['jobExperience'] = value;
                break;
              case 'appealStatus':
                _selectedFilters['성격'] = value;
                _selectedFilters['appealStatus'] = value;
                break;
              case 'mbti':
                _selectedFilters['성격유형검사'] = value;
                _selectedFilters['mbti'] = value;
                break;
              case 'salary':
                _selectedFilters['급여'] = value;
                _selectedFilters['salary'] = value;
                break;
              case 'smoke':
                _selectedFilters['흡연'] = value;
                _selectedFilters['smoke'] = value;
                break;
              case 'drunk':
                _selectedFilters['음주'] = value;
                _selectedFilters['drunk'] = value;
                break;
              case 'religion':
                _selectedFilters['종교'] = value;
                _selectedFilters['religion'] = value;
                break;
              case 'specialty':
                _selectedFilters['특기'] = value;
                _selectedFilters['specialty'] = value;
                break;
            }
          });
        });
        // 사용자가 필터를 적용했으므로 검색 상태로 전환하고 목록 로드
        setState(() {
          _hasSearched = true;
          _displayedCount = 5; // 필터 적용 시 표시 개수 초기화
        });
        // 필터 변경이 있으면 목록 갱신
        if (result.isNotEmpty) {
          _fetchCompanies();
        }
  }

  /// 회사(또는 유저) 목록 출력: 선택된 필터 조건에 따라 _userList를 필터링
  List<Map<String, dynamic>> _getFilteredUserList() {
    return _userList.where((user) {
      bool matches = true;

      // 1) 단일·다중 값 모두 처리할 수 있게 변환
      _selectedFilters.forEach((key, rawVal) {
        // job_filter가 있으면 job 대신 job_filter 사용
        if (key == 'job' && _selectedFilters.containsKey('job_filter')) {
          return; // job_filter가 있으면 job은 건너뛰기
        }
        
        // → List<String> 으로 통일
        final List<String> values = rawVal is List
            ? List<String>.from(rawVal.map((e) => e.toString()))
            : [rawVal.toString()];

        switch (key) {
          case 'keyword': // ★ 이름  jobs  job_experience( 소개)까지 통합 검색
            final String name = (user['name'] ?? '').toString().toLowerCase();

            // jobs: List 또는 JSON 문자열 대응
            final dynamic jobsRaw = user['jobs'];
            List<String> jobs = [];
            if (jobsRaw is List) {
              jobs = jobsRaw.map((e) => e.toString()).toList();
            } else if (jobsRaw is String && jobsRaw.trim().isNotEmpty) {
              try {
                final decoded = jsonDecode(jobsRaw);
                if (decoded is List) {
                  jobs = decoded.map((e) => e.toString()).toList();
                } else {
                  jobs = [jobsRaw];
                }
              } catch (_) {
                jobs = [jobsRaw];
              }
            }
            final String jobsText = jobs.map((e) => e.toLowerCase()).join(', ');

            // job_experience: List/String 모두 대응
            final dynamic expRaw = user['job_experience'];
            final List<String> expList = expRaw is List
                ? expRaw.map((e) => e.toString()).toList()
                : (expRaw is String && expRaw.isNotEmpty)
                    ? [expRaw]
                    : [];
            final String expText =
                expList.map((e) => e.toLowerCase()).join(', ');

            // (선택) 자기소개 필드 포함
            final String intro =
                (user['self_intro'] ?? '').toString().toLowerCase();

            final String haystack = [name, jobsText, expText, intro]
                .where((s) => s.isNotEmpty)
                .join(' | ');

            if (!values
                .any((v) => haystack.contains(v.toString().toLowerCase()))) {
              matches = false;
            }
            break;

          /* ----------  지역  ---------- */
          case 'city':
          case '지역':
            {
              // 과거 한글 키도 허용
              final String addr = (user['address'] ?? '').toString();
              if (addr.isEmpty) {
                matches = false;
                break;
              }

              // 선택된 지역(구 단위)이 주소에 포함되어 있는지 확인
              bool matched = false;
              for (final v in values) {
                // 값이 구 단위인지 확인 (예: "송파구", "강남구")
                if (v.contains('구') || v.contains('군') || v.contains('시')) {
                  if (addr.contains(v)) {
                    matched = true;
                    break;
                  }
                } else {
                  // 시/도 단위인 경우 앞 2글자로 확인
                  if (addr.length >= 2 && addr.substring(0, 2) == v.substring(0, 2)) {
                    matched = true;
                    break;
                  }
                }
              }
              
              if (!matched) matches = false;
              break;
            }
          /* ----------  업종  ---------- */
          case 'job_filter':
            // job_filter는 이미 하위 항목만 포함
            dynamic jobsRaw = user['jobs'] ?? user['userJobs'] ?? [];
            List<String> corpJobs = [];
            
            if (jobsRaw is String) {
              try {
                final decoded = jsonDecode(jobsRaw);
                if (decoded is List) {
                  corpJobs = decoded.map((e) => e.toString().trim()).toList();
                } else {
                  corpJobs = jobsRaw.split(',').map((e) => e.trim()).toList();
                }
              } catch (_) {
                corpJobs = jobsRaw.split(',').map((e) => e.trim()).toList();
              }
            } else if (jobsRaw is List) {
              corpJobs = jobsRaw.map((e) => e.toString().trim()).toList();
            }

            // 하위 항목끼리 매칭 (정확히 일치하거나 포함 관계 확인)
            if (values.isNotEmpty) {
              bool hasMatch = false;
              for (final filterValue in values) {
                for (final userJob in corpJobs) {
                  // 정확히 일치하거나 포함 관계 확인
                  if (userJob == filterValue || 
                      userJob.toLowerCase().contains(filterValue.toLowerCase()) ||
                      filterValue.toLowerCase().contains(userJob.toLowerCase())) {
                    hasMatch = true;
                    break;
                  }
                }
                if (hasMatch) break;
              }
              if (!hasMatch) matches = false;
            }
            break;
          case 'job':
          case '업종':
          case '직종':
            // job 키는 job_filter가 없을 때만 사용 (하위 항목만 필터링)
            dynamic jobsRaw = user['jobs'] ?? user['userJobs'] ?? [];
            List<String> corpJobs = [];
            
            if (jobsRaw is String) {
              try {
                final decoded = jsonDecode(jobsRaw);
                if (decoded is List) {
                  corpJobs = decoded.map((e) => e.toString().trim()).toList();
                } else {
                  corpJobs = jobsRaw.split(',').map((e) => e.trim()).toList();
                }
              } catch (_) {
                corpJobs = jobsRaw.split(',').map((e) => e.trim()).toList();
              }
            } else if (jobsRaw is List) {
              corpJobs = jobsRaw.map((e) => e.toString().trim()).toList();
            }

            // 필터링은 하위 항목만 사용 (상위 항목 제외)
            // PopupSelectJob의 categorizedItems에서 하위 항목만 추출
            final jobData = PopupSelectJob.categorizedItems;
            final allSubItems = <String>[];
            jobData.forEach((category, items) {
              allSubItems.addAll(items);
            });
            
            // 선택된 값 중 하위 항목만 필터링
            final filterValues = values.where((v) => allSubItems.contains(v)).toList();
            
            // 하위 항목이 하나라도 매칭되면 통과 (3개 선택 시 각각 매칭되는 회사 모두 노출)
            if (filterValues.isNotEmpty) {
              bool hasMatch = false;
              for (final filterValue in filterValues) {
                for (final userJob in corpJobs) {
                  // 정확히 일치하거나 포함 관계 확인
                  if (userJob == filterValue || 
                      userJob.toLowerCase().contains(filterValue.toLowerCase()) ||
                      filterValue.toLowerCase().contains(userJob.toLowerCase())) {
                    hasMatch = true;
                    break;
                  }
                }
                if (hasMatch) break;
              }
              if (!hasMatch) matches = false;
            }
            break;

          /* ----------  성별  ---------- */
          case 'gender':
          case '성별':
            final int genderVal = user['gender'] ?? 2; // 0: 남 ‧ 1: 여 ‧ 2: 무관

            // 💡 동의어(대소문자 포함) → Boolean 플래그
            final bool maleSel = values.any(
                (v) => v == '남자' || v == '남성' || v.toLowerCase() == 'male');
            final bool femaleSel = values.any(
                (v) => v == '여자' || v == '여성' || v.toLowerCase() == 'female');
            final bool anySel =
                values.any((v) => v == '상관없음' || v == '무관' || v.toLowerCase() == 'any');

            // 상관없음 선택 시 모두 통과
            if (anySel) {
              // 모든 성별 통과
            } else if ((maleSel && genderVal != 0) ||
                (femaleSel && genderVal != 1)) {
              matches = false;
            }
            break;

          /* ----------  최종 학력  ---------- */
          case 'education':
          case '최종학력':
            // user_education 테이블에서 최종 학력 확인
            final userEducation = user['user_education'] ?? [];
            String? educationLevel;
            
            if (userEducation is List && userEducation.isNotEmpty) {
              // 가장 최근 학력의 level 필드 확인
              final latestEducation = userEducation[0];
              if (latestEducation is Map) {
                educationLevel = latestEducation['level']?.toString();
              }
            }
            
            bool ok = false;
            for (final v in values) {
              if (v == '상관 없음' || v == '무관') {
                ok = true;
                break;
              }
              
              // 학력 매칭 (필터 옵션: 초졸, 중졸, 고졸, 대졸, 대학원, 검정고시)
              if (educationLevel != null && educationLevel == v) {
                ok = true;
                break;
              }
            }
            if (!ok) matches = false;
            break;

          /* ----------  경력 유무  ---------- */
          case 'career':
          case '경력':
            final int cnt = (user['careerCount'] ?? 0) as int; // ★ 경력 개수

            bool ok = false;
            for (final v in values) {
              if (v == '상관 없음' || v == '무관') {
                ok = true;
                break;
              }
              if (v == '신입' && cnt == 0) {
                ok = true;
                break;
              }
              if (v == '경력 있음' && cnt > 0) {
                ok = true;
                break;
              }
              // 기존 호환성 유지
              if (v == '1번의 회사를 다녔어요' && cnt == 1) ok = true;
              if (v == '2번의 회사를 다녔어요' && cnt == 2) ok = true;
              if (v == '3번의 회사를 다녔어요' && cnt >= 3) ok = true;
              if (v == '신입 입니다.' && cnt == 0) ok = true;
            }
            if (!ok) matches = false;
            break;

          /* ----------  국적  ---------- */
          case 'nationality':
          case '국적':
            final int natCode =
                user['nationality'] ?? 4; // 0~4 (한국·중국·일본·미국·기타)

            bool ok = false;
            for (final v in values) {
              switch (v) {
                case '한국인':
                  ok = natCode == 0;
                  break;
                case '중국인':
                  ok = natCode == 1;
                  break;
                case '일본인':
                  ok = natCode == 2;
                  break;
                case '미국인':
                  ok = natCode == 3;
                  break;
                case '이외 국가':
                  ok = natCode == 4;
                  break;
                case '무관':
                  ok = true;
                  break;
              }
              if (ok) break; // 하나라도 일치하면 통과
            }
            if (!ok) matches = false;
            break;

          /* ----------  근무형태  ---------- */
          case 'workType':
          case '근무형태':
            // 상관없음 처리
            if (values.contains('상관없음')) {
              // 모든 근무형태 통과
            } else {
              // work_types 파싱
              dynamic workTypesRaw = user['work_types'] ?? user['workTypes'] ?? [];
              List<String> workTypes = [];
              
              if (workTypesRaw is List) {
                workTypes = workTypesRaw.map((e) => e.toString().trim()).toList();
              } else if (workTypesRaw is String && workTypesRaw.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(workTypesRaw);
                  if (decoded is List) {
                    workTypes = decoded.map((e) => e.toString().trim()).toList();
                  } else {
                    workTypes = workTypesRaw.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  workTypes = workTypesRaw.split(',').map((e) => e.trim()).toList();
                }
              }
              
              // 필터 값과 유저의 근무형태 매칭
              bool matched = false;
              for (final filterValue in values) {
                for (final userWorkType in workTypes) {
                  if (userWorkType.toLowerCase().contains(filterValue.toLowerCase()) ||
                      filterValue.toLowerCase().contains(userWorkType.toLowerCase())) {
                    matched = true;
                    break;
                  }
                }
                if (matched) break;
              }
              
              if (!matched) matches = false;
            }
            break;

          /* ----------  최소근무 기간  ---------- */
          case 'minwork':
          case '최소근무':
            final String periodStr = (user['period'] ?? '').toString();
            if (!values.any(periodStr.contains)) matches = false;
            break;

          /* ----------  나이  ---------- */
          case 'age':
          case '나이':
            final String ageStr = (user['ageRange'] ?? '').toString();
            if (!values.any(ageStr.contains)) matches = false;
            break;

/* ----------  성격  ---------- */
          case 'appealStatus':
          case '성격':
            {
              final dynamic raw = user['appeal_status'];
              List<String> appeals = [];

              if (raw is List) {
                appeals = raw.map((e) => e.toString().trim()).toList();
              } else if (raw is String && raw.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(raw);
                  if (decoded is List) {
                    appeals = decoded.map((e) => e.toString().trim()).toList();
                  } else {
                    // JSON이 아닌 그냥 쉼표 문자열
                    appeals = raw.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  // JSON 파싱 실패 → 쉼표 문자열 처리
                  appeals = raw.split(',').map((e) => e.trim()).toList();
                }
              }

              print('[🔍 appealStatus 검사] values=$values / user=$appeals');
              if (!values.any(appeals.contains)) matches = false;
              break;
            }

          /* ---------- 직무 경력 ---------- */
          case 'jobExperience':
          case '경험':
            {
              final dynamic raw = user['job_experience'];
              List<String> rawVal = [];

              if (raw is List) {
                rawVal = raw.map((e) => e.toString().trim()).toList();
              } else if (raw is String && raw.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(raw);
                  if (decoded is List) {
                    rawVal = decoded.map((e) => e.toString().trim()).toList();
                  } else {
                    // JSON이 아닌 그냥 쉼표 문자열
                    rawVal = raw.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  // JSON 파싱 실패 → 쉼표 문자열 처리
                  rawVal = raw.split(',').map((e) => e.trim()).toList();
                }
              }

              print('[🔍 rawVal 검사] values=$values / user=$rawVal');
              if (!values.any(rawVal.contains)) matches = false;
              break;
            }

          /* ---------- mbti ---------- */
          case 'mbti':
          case '성격유형검사':
            {
              final dynamic raw = user['mbti'];
              List<String> mbtis = [];

              if (raw is List) {
                mbtis = raw.map((e) => e.toString()).toList();
              } else if (raw is String && raw.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(raw);
                  if (decoded is List) {
                    mbtis = decoded.map((e) => e.toString()).toList();
                  } else {
                    mbtis = raw.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  mbtis = raw.split(',').map((e) => e.trim()).toList();
                }
              }

              print('[🔍 mbti 검사] values=$values / user=$mbtis');
              print(
                  '[❓ MBTI 매칭 여부] matched = ${values.any((v) => mbtis.contains(v))}');

              // ❗ 중요: 값이 없거나 비교 실패 시 matches = false 처리
              if (mbtis.isEmpty || !values.any((v) => mbtis.contains(v))) {
                matches = false;
              }

              break;
            }

          /* ---------- 희망 연봉 ---------- */
          case 'salary':
          case '급여': // _selectedFilters 표시 라벨
            // 상관없음 처리
            if (values.contains('상관없음')) {
              // 모든 급여 통과
            } else {
              // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
              final String sal = (user['expected_salary'] ??
                      user['pay'] ?? // ← DB 컬럼
                      user['salary'] ?? // 예비
                      '')
                  .toString()
                  .toLowerCase()
                  .trim();

              bool matched = false;
              for (final filterValue in values) {
                final filterLower = filterValue.toLowerCase().trim();
                
                if (filterLower == '협의') {
                  // "협의"가 포함되어 있으면 통과
                  if (sal.contains('협의') || sal.contains('negotiable') || sal.isEmpty) {
                    matched = true;
                    break;
                  }
                } else if (filterLower == '최저시급 이상' || filterLower == '최저시급이상') {
                  // "최저시급" 또는 숫자가 포함되어 있으면 통과
                  if (sal.contains('최저시급') || sal.contains('minimum') || 
                      RegExp(r'\d+').hasMatch(sal)) {
                    matched = true;
                    break;
                  }
                } else {
                  // 기타 값은 포함 여부로 체크
                  if (sal.contains(filterLower)) {
                    matched = true;
                    break;
                  }
                }
              }
              
              if (!matched) matches = false;
            }
            break;

          /* ---------- 흡연 ---------- */
          case 'smoke':
          case '흡연': // _selectedFilters 표시 라벨
            // 상관없음 처리
            if (values.contains('상관없음')) {
              // 모든 흡연 상태 통과
            } else {
              // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
              final String smoke = (user['smoke_type'] ??
                      user['smoke'] ?? // ← DB 컬럼
                      '')
                  .toString()
                  .toLowerCase()
                  .trim();

              bool matched = false;
              for (final filterValue in values) {
                final filterLower = filterValue.toLowerCase().trim();
                
                if (filterLower == '흡연') {
                  if (smoke.contains('흡연') || smoke.contains('smoke') || smoke == '1' || smoke == 'true') {
                    matched = true;
                    break;
                  }
                } else if (filterLower == '비흡연') {
                  if (smoke.contains('비흡연') || smoke.contains('non') || smoke == '0' || smoke == 'false' || smoke.isEmpty) {
                    matched = true;
                    break;
                  }
                } else {
                  // 기타 값은 포함 여부로 체크
                  if (smoke.contains(filterLower)) {
                    matched = true;
                    break;
                  }
                }
              }
              
              if (!matched) matches = false;
            }
            break;

          /* ---------- 음주 ---------- */
          case 'drunk':
          case '음주': // _selectedFilters 표시 라벨
            // 상관없음 처리
            if (values.contains('상관없음')) {
              // 모든 음주 상태 통과
            } else {
              // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
              final String drink = (user['drunk_type'] ??
                      user['drunk'] ?? // ← DB 컬럼
                      '')
                  .toString()
                  .toLowerCase()
                  .trim();

              bool matched = false;
              for (final filterValue in values) {
                final filterLower = filterValue.toLowerCase().trim();
                
                if (filterLower == '음주') {
                  if (drink.contains('음주') || drink.contains('drink') || drink == '1' || drink == 'true') {
                    matched = true;
                    break;
                  }
                } else if (filterLower == '금주') {
                  if (drink.contains('금주') || drink.contains('non') || drink == '0' || drink == 'false' || drink.isEmpty) {
                    matched = true;
                    break;
                  }
                } else {
                  // 기타 값은 포함 여부로 체크
                  if (drink.contains(filterLower)) {
                    matched = true;
                    break;
                  }
                }
              }
              
              if (!matched) matches = false;
            }
            break;

          /* ---------- 종교 ---------- */
          case 'religion':
          case '종교': // _selectedFilters 표시 라벨
            // 상관없음 처리
            if (values.contains('상관없음')) {
              // 모든 종교 통과
            } else {
              // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
              final String rel = (user['religion_type'] ??
                      user['religion'] ?? // ← DB 컬럼
                      '')
                  .toString()
                  .toLowerCase()
                  .trim();

              bool matched = false;
              for (final filterValue in values) {
                final filterLower = filterValue.toLowerCase().trim();
                
                // 종교명 정확히 매칭
                if (rel == filterLower || rel.contains(filterLower) || filterLower.contains(rel)) {
                  matched = true;
                  break;
                }
                // 무교 처리
                if (filterLower == '무교' && (rel.isEmpty || rel == '무교' || rel == 'none')) {
                  matched = true;
                  break;
                }
              }
              
              if (!matched) matches = false;
            }
            break;

          /* ---------- 특기 ---------- */
          case 'specialty':
          case '특기':
            {
              final dynamic raw = user['specialty'];
              List<String> specs = [];

              if (raw is List) {
                specs = raw.map((e) => e.toString()).toList();
              } else if (raw is String && raw.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(raw);
                  if (decoded is List) {
                    specs = decoded.map((e) => e.toString()).toList();
                  } else {
                    specs = raw.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  specs = raw.split(',').map((e) => e.trim()).toList();
                }
              }

              print('[🔍 mbti 검사] values=$values / corp=$specs');
              print(
                  '[❓ MBTI 매칭 여부] matched = ${values.any((v) => specs.contains(v))}');

              // ❗ 중요: 값이 없거나 비교 실패 시 matches = false 처리
              if (specs.isEmpty || !values.any((v) => specs.contains(v))) {
                matches = false;
              }

              break;
            }

          /* ----------  기타 키 무시 ---------- */
          default:
            break;
        }

        if (!matches) return; // 더 이상 비교할 필요 없으면 탈출
      });

      return matches;
    }).toList();
  }

  // yyyy-MM-dd → 나이(숫자)
  int _calcAge(String? birth) {
    if (birth == null || birth.isEmpty) return -1;
    final y = int.tryParse(birth.split('-').first) ?? 0;
    return DateTime.now().year - y;
  }

  Widget _builduserCard(Map<String, dynamic> user, int index) {
    // 이름 처리: 첫 글자만 노출, 나머지는 **
    String _formatName(String? name) {
      if (name == null || name.isEmpty) return '이름 없음';
      if (name.length == 1) return '$name＊';
      return '${name[0]}${'＊' * (name.length - 1)}';
    }

    // 나이 계산
    final age = _calcAge(user['birthdate']);
    final nameText = _formatName(user['name'] ?? user['userName']);
    final nameWithAge = age > 0 ? '$nameText($age)' : nameText;

    // 위치 처리: 앞 2글자만 노출 (예: 서울 송파구 → 서울)
    String _formatLocation(String? location) {
      if (location == null || location.isEmpty) return '';
      final trimmed = location.trim();
      if (trimmed.length >= 2) {
        return trimmed.substring(0, 2);
      }
      return trimmed;
    }

    final locationRaw = user['address'] ?? user['region'] ?? '';
    final locationText = _formatLocation(locationRaw);

    // 성별 처리: 남자면 남자만, 여자면 여자만
    int genderValue = user["gender"] ?? 2;
    String genderText = switch (genderValue) {
      0 => "남자",
      1 => "여자",
      _ => "",
    };

    // 국적 처리: 0이면 대한민국, 1이면 외국인
    final int nationalCode = user["nationality"] ?? -1;
    String nationalText = switch (nationalCode) {
      0 => "대한민국",
      1 => "외국인",
      _ => "",
    };

    // 최종 학력 처리: #level(state) 형식
    String educationText = '';
    // 여러 키 확인: user_education, education
    dynamic userEducationRaw = user['user_education'] ?? user['education'] ?? [];
    debugPrint('[카드최종학력] ========== 최종 학력 처리 시작 ==========');
    debugPrint('[카드최종학력] user keys: ${user.keys.toList()}');
    debugPrint('[카드최종학력] user_education: ${user['user_education']} (type: ${user['user_education']?.runtimeType})');
    debugPrint('[카드최종학력] education: ${user['education']} (type: ${user['education']?.runtimeType})');
    debugPrint('[카드최종학력] userEducationRaw: $userEducationRaw (type: ${userEducationRaw.runtimeType})');
    
    if (userEducationRaw is List && userEducationRaw.isNotEmpty) {
      debugPrint('[카드최종학력] userEducationRaw는 List, 길이: ${userEducationRaw.length}');
      final latestEducation = userEducationRaw[0];
      debugPrint('[카드최종학력] latestEducation: $latestEducation (type: ${latestEducation.runtimeType})');
      
      if (latestEducation is Map) {
        final level = latestEducation['level']?.toString() ?? '';
        final state = latestEducation['state']?.toString() ?? '';
        debugPrint('[카드최종학력] level: "$level", state: "$state"');
        
        if (level.isNotEmpty) {
          if (state.isNotEmpty) {
            educationText = '$level($state)';
          } else {
            educationText = level;
          }
          debugPrint('[카드최종학력] 최종 educationText: "$educationText"');
        } else {
          debugPrint('[카드최종학력] ⚠️ level이 비어있음');
        }
      } else {
        debugPrint('[카드최종학력] ⚠️ latestEducation이 Map이 아님');
      }
    } else {
      debugPrint('[카드최종학력] ⚠️ userEducationRaw가 List가 아니거나 비어있음');
    }

    // 직종 처리: 상위 항목 제거, 하위 항목만 표시
    String _jobFromTarget(Map<String, dynamic> data) {
      final rawJobs = data['userJobs'] ?? data['jobs'];
      debugPrint('[카드직종] ========== 직종 처리 시작 ==========');
      debugPrint('[카드직종] rawJobs type: ${rawJobs.runtimeType}, value: $rawJobs');
      
      if (rawJobs == null) {
        debugPrint('[카드직종] rawJobs is null, returning "-"');
        return '-';
      }
      
      List<String> jobList = [];
      if (rawJobs is String) {
        try {
          final decoded = jsonDecode(rawJobs);
          if (decoded is List) {
            jobList = decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
          } else {
            jobList = rawJobs.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          }
        } catch (_) {
          jobList = rawJobs.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        }
      } else if (rawJobs is List) {
        jobList = rawJobs.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      }
      
      debugPrint('[카드직종] 파싱된 jobList: $jobList');
      
      if (jobList.isEmpty) {
        debugPrint('[카드직종] jobList is empty, returning "-"');
        return '-';
      }
      
      // 상위 항목 목록 (PopupSelectJob.categorizedItems의 키 목록)
      final parentCategories = [
        '서비스직', '사무직', '생산/기술직', 'IT/개발', '디자인', '영업/판매',
        '건설/건축', '의료/보건', '교육', '미디어', '전문직', '기타'
      ];
      
      // 각 직종에서 상위 항목 제거 처리
      final List<String> filteredJobs = [];
      for (final job in jobList) {
        debugPrint('[카드직종] 처리 중인 직종: "$job"');
        
        // 1. 정확히 상위 항목과 일치하는 경우 제거
        if (parentCategories.contains(job)) {
          debugPrint('[카드직종] 상위 항목으로 제거: "$job"');
          continue;
        }
        
        // 2. "상위항목 하위항목" 형식인 경우 하위 항목만 추출
        // 예: "IT/개발 웹개발" -> "웹개발"
        bool foundParent = false;
        for (final parent in parentCategories) {
          if (job.startsWith('$parent ')) {
            final childJob = job.substring(parent.length + 1).trim();
            if (childJob.isNotEmpty) {
              debugPrint('[카드직종] "$job" -> "$childJob" (상위 항목 "$parent" 제거)');
              filteredJobs.add(childJob);
              foundParent = true;
              break;
            }
          }
        }
        
        // 3. 상위 항목이 포함되지 않은 경우 그대로 추가
        if (!foundParent) {
          debugPrint('[카드직종] 그대로 추가: "$job"');
          filteredJobs.add(job);
        }
      }
      
      debugPrint('[카드직종] 최종 filteredJobs: $filteredJobs');
      
      if (filteredJobs.isEmpty) {
        debugPrint('[카드직종] filteredJobs is empty, returning "-"');
        return '-';
      }
      
      final result = filteredJobs.join(', ');
      debugPrint('[카드직종] 최종 결과: "$result"');
      return result;
    }

    final jobText = _jobFromTarget(user);

    // 급여 처리
    String _salaryText(String raw) {
      if (raw.isEmpty || raw == '-') return '-';
      final trimmed = raw.trim();
      if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is List) {
            final filtered = decoded.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
            if (filtered.isEmpty) return '-';
            final joined = filtered.join(', ');
            if (joined.contains('협의')) return '회사 내규에 따라 협의';
            return joined;
          }
        } catch (_) {}
      }
      if (trimmed.contains(',')) {
        final parts = trimmed.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        if (parts.isEmpty) return '-';
        final joined = parts.join(', ');
        if (joined.contains('협의')) return '회사 내규에 따라 협의';
        return joined;
      }
      if (trimmed.isEmpty) return '-';
      if (trimmed.contains('협의')) return '회사 내규에 따라 협의';
      return trimmed;
    }

    String _asText(dynamic v) {
      if (v == null) return '-';
      if (v is List) {
        final filtered = v.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
        if (filtered.isEmpty) return '-';
        return filtered.join(', ');
      }
      return v.toString();
    }

    final salaryText = _salaryText(_asText(user['pay'] ?? user['salary']));

    // 근무형태 처리
    final List<dynamic> worktypeList = user["work_types"] ?? [];
    final String worktypeText =
        worktypeList.map((e) => e.toString()).join(", ");

    // 경력 처리: task(company) duration 형식, duration은 년차로 계산
    String _careerText(dynamic careerRaw) {
      debugPrint('[카드경력] ========== 경력 처리 시작 ==========');
      debugPrint('[카드경력] user keys: ${user.keys.toList()}');
      debugPrint('[카드경력] careerRaw: $careerRaw (type: ${careerRaw.runtimeType})');
      debugPrint('[카드경력] user_career: ${user['user_career']} (type: ${user['user_career']?.runtimeType})');
      debugPrint('[카드경력] career: ${user['career']} (type: ${user['career']?.runtimeType})');
      debugPrint('[카드경력] job_experience: ${user['job_experience']} (type: ${user['job_experience']?.runtimeType})');
      debugPrint('[카드경력] careerCount: ${user['careerCount']}');
      
      // 여러 데이터 소스 확인: user_career -> career -> job_experience
      dynamic rawCareer = user['user_career'];
      
      if (rawCareer == null || (rawCareer is List && rawCareer.isEmpty)) {
        debugPrint('[카드경력] user_career가 없거나 비어있음, career 필드 확인');
        rawCareer = user['career'] ?? careerRaw;
      }
      
      if (rawCareer == null || (rawCareer is List && rawCareer.isEmpty)) {
        debugPrint('[카드경력] career도 없거나 비어있음, job_experience 필드 확인');
        rawCareer = user['job_experience'];
      }
      
      debugPrint('[카드경력] 최종 rawCareer type: ${rawCareer.runtimeType}, value: $rawCareer');
      
      if (rawCareer == null) {
        debugPrint('[카드경력] rawCareer is null, returning "-"');
        return '-';
      }
      
      List<Map<String, dynamic>> careerList = [];
      
      if (rawCareer is List) {
        debugPrint('[카드경력] rawCareer는 List 타입, 길이: ${rawCareer.length}');
        careerList = rawCareer.asMap().entries.map((entry) {
          final index = entry.key;
          final e = entry.value;
          debugPrint('[카드경력] List[$index] type: ${e.runtimeType}, value: $e');
          
          if (e is Map) {
            final map = Map<String, dynamic>.from(e);
            debugPrint('[카드경력] List[$index] 파싱 성공: company=${map['company']}, task=${map['task']}, duration=${map['duration']}');
            return map;
          }
          return <String, dynamic>{};
        }).where((e) => e.isNotEmpty).toList();
      } else if (rawCareer is String && rawCareer.trim().isNotEmpty) {
        debugPrint('[카드경력] rawCareer는 String 타입, JSON 파싱 시도');
        try {
          final decoded = jsonDecode(rawCareer);
          debugPrint('[카드경력] JSON 파싱 성공, type: ${decoded.runtimeType}');
          
          if (decoded is List) {
            debugPrint('[카드경력] decoded는 List, 길이: ${decoded.length}');
            careerList = decoded.asMap().entries.map((entry) {
              final index = entry.key;
              final e = entry.value;
              debugPrint('[카드경력] decoded[$index]: $e');
              
              if (e is Map) {
                final map = Map<String, dynamic>.from(e);
                debugPrint('[카드경력] decoded[$index] 파싱 성공: company=${map['company']}, task=${map['task']}, duration=${map['duration']}');
                return map;
              }
              return <String, dynamic>{};
            }).where((e) => e.isNotEmpty).toList();
          } else if (decoded is Map) {
            debugPrint('[카드경력] decoded는 Map (단일 경력 객체)');
            final map = Map<String, dynamic>.from(decoded);
            debugPrint('[카드경력] 단일 경력: company=${map['company']}, task=${map['task']}, duration=${map['duration']}');
            careerList = [map];
          }
        } catch (e) {
          debugPrint('[카드경력] JSON 파싱 실패: $e');
        }
      } else if (rawCareer is Map) {
        debugPrint('[카드경력] rawCareer는 Map 타입 (단일 경력 객체)');
        final map = Map<String, dynamic>.from(rawCareer);
        debugPrint('[카드경력] 단일 경력: company=${map['company']}, task=${map['task']}, duration=${map['duration']}');
        careerList = [map];
      }
      
      debugPrint('[카드경력] ========== 파싱 완료 ==========');
      debugPrint('[카드경력] 파싱된 경력 수: ${careerList.length}');
      if (careerList.isNotEmpty) {
        for (int i = 0; i < careerList.length; i++) {
          debugPrint('[카드경력] 경력[$i]: company=${careerList[i]['company']}, task=${careerList[i]['task']}, duration=${careerList[i]['duration']}');
        }
      } else {
        debugPrint('[카드경력] ⚠️ 경력 리스트가 비어있습니다!');
        return '-';
      }
      
      // 각 경력 항목을 "task(company) duration" 형식으로 변환
      final List<String> formattedCareers = [];
      
      for (int i = 0; i < careerList.length; i++) {
        final career = careerList[i];
        debugPrint('[카드경력] 경력[$i] 처리 시작: $career');
        
        final task = career['task']?.toString() ?? '';
        final company = career['company']?.toString() ?? '';
        final duration = career['duration']?.toString() ?? '';
        
        debugPrint('[카드경력] 경력[$i] task: "$task", company: "$company", duration: "$duration"');
        
        if (task.isEmpty && company.isEmpty) {
          debugPrint('[카드경력] 경력[$i] task와 company가 모두 비어있음, 건너뜀');
          continue;
        }
        
        // duration에서 년차 계산
        String durationText = '';
        if (duration.isNotEmpty && duration != '-') {
          try {
            // "2019-03-02 ~ 재직중" 또는 "2019-03-02 ~ 2023-05-15" 형식 파싱
            final parts = duration.split('~');
            if (parts.length == 2) {
              final startStr = parts[0].trim();
              final endStr = parts[1].trim();
              
              DateTime? startDate;
              DateTime? endDate;
              
              // 시작일 파싱
              try {
                startDate = DateTime.parse(startStr);
              } catch (_) {
                // "2019. 03. 02" 형식도 처리
                try {
                  final formatted = startStr.replaceAll('. ', '-').replaceAll('.', '');
                  startDate = DateTime.parse(formatted);
                } catch (_) {}
              }
              
              // 종료일 파싱 (재직중이면 현재 날짜)
              if (endStr.contains('재직') || endStr.contains('재직중') || endStr.contains('재직 중')) {
                endDate = DateTime.now();
              } else {
                try {
                  endDate = DateTime.parse(endStr);
                } catch (_) {
                  try {
                    final formatted = endStr.replaceAll('. ', '-').replaceAll('.', '');
                    endDate = DateTime.parse(formatted);
                  } catch (_) {}
                }
              }
              
              if (startDate != null && endDate != null) {
                // 년차 계산: 종료일 - 시작일
                final difference = endDate.difference(startDate);
                final totalDays = difference.inDays;
                
                // 년으로 계산 (365일 기준, 반올림)
                final totalYears = (totalDays / 365.0).round();
                
                if (totalYears < 0) {
                  durationText = '0년';
                } else {
                  durationText = '$totalYears년';
                }
              }
            }
          } catch (_) {
            durationText = duration;
          }
        }
        
        // "task(company) duration" 형식으로 조합
        String careerText = '';
        if (task.isNotEmpty && company.isNotEmpty) {
          careerText = '$task($company)';
        } else if (task.isNotEmpty) {
          careerText = task;
        } else if (company.isNotEmpty) {
          careerText = company;
        }
        
        if (durationText.isNotEmpty) {
          careerText = '$careerText $durationText';
        }
        
        if (careerText.isNotEmpty) {
          debugPrint('[카드경력] 경력[$i] 최종 텍스트: "$careerText"');
          formattedCareers.add(careerText);
        } else {
          debugPrint('[카드경력] 경력[$i] careerText가 비어있음, 추가하지 않음');
        }
      }
      
      debugPrint('[카드경력] ========== 최종 결과 ==========');
      debugPrint('[카드경력] formattedCareers: $formattedCareers');
      
      if (formattedCareers.isEmpty) {
        debugPrint('[카드경력] formattedCareers is empty, returning "-"');
        return '-';
      }
      
      final result = formattedCareers.join(', ');
      debugPrint('[카드경력] 최종 결과: "$result"');
      return result;
    }

    final careerText = _careerText(user['user_career'] ?? user['career'] ?? user['job_experience']);
    debugPrint('[카드경력] 최종 careerText: "$careerText"');
    final List<String> images =
        (user['images'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
            [];

    int index = _userList.indexOf(user);

    final raw = (user as Map)['userData'] ?? user;

    final item = Map<String, dynamic>.from(
      (raw as Map).map((k, v) => MapEntry(k.toString(), v)),
    );

    final userId = item['user_id']?.toString() ?? item['id']?.toString() ?? '';
    item['userId'] = userId; // 🔧 이 줄 추가

    final corpId = _corpId ?? '';
    final matchScoreRaw = item['matchScore'];
    final matchScore = matchScoreRaw is Map
        ? Map<String, dynamic>.from(
            matchScoreRaw.map((k, v) => MapEntry(k.toString(), v)))
        : {};
    final summaryText = item['self_intro'] ?? '';
    final corpShortformUrl = item['corpShortformUrl'] ?? '';
    item['userImage1'] = (item['images'] != null &&
            item['images'] is List &&
            item['images'].isNotEmpty)
        ? item['images'][0]
        : null;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchUserCardFromCorp(
              userId: userId, // 🔧 수정된 부분
              corpId: _corpId ?? '', // ✅ 찜 요청 주체인 기업 ID
              userData: item,
              matchScore: item['matchScore'] is Map
                  ? Map<String, dynamic>.from((item['matchScore'] as Map)
                      .map((k, v) => MapEntry(k.toString(), v)))
                  : {},
              allUsers: _userList,
              currentIndex: index,
              summaryText: summaryText,
              item: item,
              onLike: _onLike,
              corpShortformUrl: corpShortformUrl, adType: '', viewerId: '',
            ),
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 320.h,
            child: Stack(
              children: [
                // 블러 처리된 배경 이미지 (2번째 이미지 사용, 없으면 그라데이션)
                Positioned.fill(
                  child: images.length >= 2
                      ? ImageFiltered(
                          imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                          child: Transform.scale(
                            scale: 1.2,
                            child: Image.network(
                              images[1],
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) {
                                  return child;
                                }
                                return ShimmerSkeleton(
                                  width: double.infinity,
                                  height: double.infinity,
                                );
                              },
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Colors.blue.shade200,
                                        Colors.white,
                                      ],
                                    ),
                                  ),
                                  child: Center(
                                    child: Image.asset(
                                      'assets/icon_img/match/no_img_user.png',
                                      width: 200.w,
                                      height: 200.h,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        )
                      : images.isNotEmpty
                          ? ImageFiltered(
                              imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                              child: Transform.scale(
                                scale: 1.2,
                                child: Image.network(
                                  images[0],
                                  fit: BoxFit.cover,
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) {
                                      return child;
                                    }
                                    return ShimmerSkeleton(
                                      width: double.infinity,
                                      height: double.infinity,
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            Colors.blue.shade200,
                                            Colors.white,
                                          ],
                                        ),
                                      ),
                                      child: Center(
                                        child: Image.asset(
                                          'assets/icon_img/match/no_img_user.png',
                                          width: 200,
                                          height: 200,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            )
                          : ImageFiltered(
                              imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                              child: Transform.scale(
                                scale: 1.2,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Colors.blue.shade200,
                                        Colors.white,
                                      ],
                                    ),
                                  ),
                                  child: Center(
                                    child: Image.asset(
                                      'assets/icon_img/match/no_img_user.png',
                                      width: 200.w,
                                      height: 200.h,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                ),
                // 딤드 오버레이 (30%)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.3),
                  ),
                ),
                // 좌측 이미지 (160x250)
                Positioned(
                  left: 24.w,
                  top: 40.h,
                  child: Container(
                    width: 160.w,
                    height: 250.h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 8.r,
                          offset: Offset(0, 4.h),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: images.isNotEmpty
                          ? WatermarkedNetworkImage(
                              imageUrl: images[0],
                              fit: BoxFit.cover,
                              placeholder: ShimmerSkeleton(
                                width: double.infinity,
                                height: double.infinity,
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              errorWidget: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.blue.shade200,
                                      Colors.white,
                                    ],
                                  ),
                                ),
                                child: Center(
                                  child: Image.asset(
                                    'assets/icon_img/match/no_img_user.png',
                                    width: 80.w,
                                    height: 80.h,
                                  ),
                                ),
                              ),
                            )
                          : Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.blue.shade200,
                                    Colors.white,
                                  ],
                                ),
                              ),
                              child: Center(
                                child: Image.asset(
                                  'assets/icon_img/match/no_img_user.png',
                                  width: 80.w,
                                  height: 80.h,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
                // 우측 정보 영역
                Positioned(
                  left: 210.w,
                  right: 24.w,
                  top: 40.h,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 이름(나이)
                      Text(
                        nameWithAge,
                        style: TextStyle(
                          fontSize: 24.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      SizedBox(height: 2.h),
                      // 위치, 성별, 국적
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 4.h,
                        children: [
                          if (locationText.isNotEmpty)
                            Text(
                              '#$locationText',
                              style: TextStyle(
                                fontSize: 16.sp,
                                color: Colors.white,
                              ),
                            ),
                          if (genderText.isNotEmpty)
                            Text(
                              '#$genderText',
                              style: TextStyle(
                                fontSize: 16.sp,
                                color: Colors.white,
                              ),
                            ),
                          if (nationalText.isNotEmpty)
                            Text(
                              '#$nationalText',
                              style: TextStyle(
                                fontSize: 16.sp,
                                color: Colors.white,
                              ),
                            ),
                          if (educationText.isNotEmpty)
                            Text(
                              '#$educationText',
                              style: TextStyle(
                                fontSize: 16.sp,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 20.h),
                      // 채용 조건 헤더
                      Text(
                        '#채용 조건',
                        style: TextStyle(
                          fontSize: 16.sp,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      // 직종
                      Text(
                        '[직종] $jobText',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      // 급여
                      Text(
                        '[급여] $salaryText',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      // 형태
                      Text(
                        '[형태] ${worktypeText.isNotEmpty ? worktypeText : "-"}',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      // 경력
                      Text(
                        '[경력] $careerText',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// jobs 필드를 보기 좋은 문자열로 변환
  String formatJobs(dynamic rawJobs) {
    if (rawJobs == null) return '카테고리 없음';

    // ① 이미 List<String>
    if (rawJobs is List && rawJobs.isNotEmpty) {
      return rawJobs.join(', ');
    }

    // ② 빈 리스트
    if (rawJobs is List && rawJobs.isEmpty) {
      return '카테고리 없음';
    }

    // ③ JSON 문자열일 가능성
    if (rawJobs is String && rawJobs.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJobs);
        if (decoded is List && decoded.isNotEmpty) {
          return decoded.join(', ');
        }
      } catch (_) {
        // 단순 문자열
        return rawJobs;
      }
    }

    return '카테고리 없음';
  }
}

