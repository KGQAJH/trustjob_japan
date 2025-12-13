//유저 로그인 > 회사 노출

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:ui';
import 'dart:convert';
import 'package:lottie/lottie.dart';
import '../components/big_ads2.dart';
import '../components/ads_company_search.dart';
import '../components/watermarked_image.dart';
import 'package:shared_preferences/shared_preferences.dart'; // corpId 저장소
import '../maching_card/corp/match_card_user.dart';
import '../components/popup/search_filter_job.dart';
import '../components/popup/search_filter_local.dart';
import '../components/popup/search_filter_condition.dart';
import '../components/popup/search_filter_target_info.dart';
import '../components/popup/popup_single_filter.dart'; // 전체 필터용
import '../components/popup/popup_select_job.dart'; // 직종 데이터용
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

class CategoryCorpPage extends StatefulWidget {
  final Function(String)? onSearchChanged;
  final String? initialSearchKeyword;

  const CategoryCorpPage({
    Key? key,
    this.onSearchChanged,
    this.initialSearchKeyword,
  }) : super(key: key);

  @override
  _CategoryCorpPageState createState() => _CategoryCorpPageState();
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

class _CategoryCorpPageState extends State<CategoryCorpPage>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _companyList = [];
  // _selectedFilters: 드롭다운 및 간단한 칩에서 선택한 필터 조건을 저장 (예: {"지역": "서울", "업종": "요식업"})
  Map<String, dynamic> _selectedFilters = {};
  String? _userId;
  // 최초 진입 시에는 검색 전 상태
  bool _hasSearched = false;
  // 무한 스크롤 관련
  int _displayedCount = 5; // 현재 표시된 회사 수
  bool _isLoading = false; // 로딩 상태
  bool _isScrolled = false; // 상/하 스크롤 감지
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadUserId(); // ✅ userId 로드
    
    // 초기 진입 시 전체 회사 목록 로드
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
    
    // 배너형 광고까지 스크롤이 내려가면 추가로 5개를 더 보여줌
    // 광고는 5개째 아래에 있으므로, 광고 위치까지 스크롤하면 추가 로드
    final filtered = _getFilteredCompanyList();
    final hasAd = filtered.length >= 5;
    final adPosition = hasAd ? 5 : -1;
    
    // 광고가 있는 경우: 광고 위치 + 약간의 여유 공간까지 스크롤하면 추가 로드
    // 광고가 없는 경우: 최하단 근처에 도달하면 추가 로드
    final threshold = hasAd 
        ? (_scrollController.position.maxScrollExtent * 0.7) // 광고 위치 근처
        : (_scrollController.position.maxScrollExtent - 200); // 최하단 근처
    
    if (_scrollController.position.pixels >= threshold) {
      _loadMoreCompanies();
    }
  }

  // 추가 회사 로드
  void _loadMoreCompanies() {
    if (_isLoading) return; // 이미 로딩 중이면 무시
    
    final filtered = _getFilteredCompanyList();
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

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userId = prefs.getString('userId');
    });
  }

  /// 쉼표로 구분된 문자열을 파싱하는 헬퍼 함수
  /// "/" 문자가 포함된 직군명도 정확히 파싱 (예: "앱개발,프론트엔드/백엔드,IT기획/PM")
  List<String> _parseCommaSeparatedString(String input) {
    if (input.isEmpty) return [];
    
    final List<String> result = [];
    final List<int> commaIndices = [];
    
    // 모든 쉼표의 위치를 찾기
    for (int i = 0; i < input.length; i++) {
      if (input[i] == ',') {
        commaIndices.add(i);
      }
    }
    
    if (commaIndices.isEmpty) {
      // 쉼표가 없으면 전체를 하나의 항목으로
      final trimmed = input.trim();
      if (trimmed.isNotEmpty) {
        result.add(trimmed);
      }
      return result;
    }
    
    // 첫 번째 항목 (시작부터 첫 번째 쉼표까지)
    int start = 0;
    for (final commaIndex in commaIndices) {
      final item = input.substring(start, commaIndex).trim();
      if (item.isNotEmpty) {
        result.add(item);
      }
      start = commaIndex + 1;
    }
    
    // 마지막 항목 (마지막 쉼표 이후)
    if (start < input.length) {
      final item = input.substring(start).trim();
      if (item.isNotEmpty) {
        result.add(item);
      }
    }
    
    return result;
  }

  String? _corpId; // corpId 변수 추가

  Future<void> _fetchCompanies() async {
    try {
      final response =
          await http.get(Uri.parse('${AppConfig.apiBaseUrl}/allcorp'));

      if (!mounted) return; // ⬅️ 추가! 페이지가 살아있을 때만 진행

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final List<dynamic> data = jsonResponse['data'];
        // corpId 기준으로 중복 제거
        final Map<String, Map<String, dynamic>> uniqueCompanies = {};
        for (final item in data.cast<Map<String, dynamic>>()) {
          final corpId = (item['corpId'] ?? item['corp_id'] ?? '').toString();
          if (corpId.isNotEmpty && !uniqueCompanies.containsKey(corpId)) {
            uniqueCompanies[corpId] = item;
          }
        }
        // 랜덤으로 섞기
        final shuffled = uniqueCompanies.values.toList();
        shuffled.shuffle();
        setState(() {
          _companyList = shuffled;
          // 최초 진입 시에도 목록이 있으면 검색 상태로 전환
          if (!_hasSearched && shuffled.isNotEmpty) {
            _hasSearched = true;
            _displayedCount = 5; // 초기 5개 표시
          }
        });
      } else {
        throw Exception('서버 응답 실패: ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return; // ⬅️ 에러 처리도 동일
      debugPrint('회사 데이터 로딩 실패: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildScrollView();
  }

  Widget _buildScrollView() {
    // 필터링된 회사 목록 가져오기
    final filtered = _getFilteredCompanyList();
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
                child: SizedBox(height: 56.h, child: _buildSortChips()),
                height: 56.h,
                isScrolled: _isScrolled,
              ),
            ),
        // 슬롯형 광고 (상단 - 프리미엄 채용)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(left: 0, right: 0, top: 0, bottom: 0),
            child: AdComponentSearch(corpId: _corpId ?? '', userId: _userId ?? ''),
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
        // 회사 목록
        if (displayedList.isNotEmpty)
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                return _buildCompanyCard(displayedList[index], index);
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
                      fontSize: 16.sp,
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
    final koreanKeys = ['직종', '지역', '경력', '급여', '근무형태', '복지', '규모'];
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
      padding: EdgeInsets.only(left: 8.w, right: 8.w, top: 8.h, bottom: 4.h),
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
                  _buildDropdownChip('채용조건'),
                  _buildDropdownChip('회사 정보'),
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
      return;
    }

    // 필터 결과 처리
    setState(() {
      bool hasChanges = false;
      result.forEach((key, value) {
        // 빈 리스트인 경우 필터 해제
        if (value is List && value.isEmpty) {
          switch (key) {
            case 'job':
            case 'job_filter':
              if (_selectedFilters.containsKey('직종') || _selectedFilters.containsKey('job') || _selectedFilters.containsKey('job_filter')) {
                _selectedFilters.remove('직종');
                _selectedFilters.remove('job');
                _selectedFilters.remove('job_filter');
                hasChanges = true;
              }
              break;
            case 'city':
              if (_selectedFilters.containsKey('지역') || _selectedFilters.containsKey('city')) {
                _selectedFilters.remove('지역');
                _selectedFilters.remove('city');
                hasChanges = true;
              }
              break;
            case 'career':
              if (_selectedFilters.containsKey('경력') || _selectedFilters.containsKey('career')) {
                _selectedFilters.remove('경력');
                _selectedFilters.remove('career');
                hasChanges = true;
              }
              break;
            case 'salary':
              if (_selectedFilters.containsKey('급여') || _selectedFilters.containsKey('salary')) {
                _selectedFilters.remove('급여');
                _selectedFilters.remove('salary');
                hasChanges = true;
              }
              break;
            case 'workType':
              if (_selectedFilters.containsKey('근무형태') || _selectedFilters.containsKey('workType')) {
                _selectedFilters.remove('근무형태');
                _selectedFilters.remove('workType');
                hasChanges = true;
              }
              break;
            case 'benefits':
              if (_selectedFilters.containsKey('복지') || _selectedFilters.containsKey('benefits')) {
                _selectedFilters.remove('복지');
                _selectedFilters.remove('benefits');
                hasChanges = true;
              }
              break;
            case 'employee':
              if (_selectedFilters.containsKey('규모') || _selectedFilters.containsKey('employee')) {
                _selectedFilters.remove('규모');
                _selectedFilters.remove('employee');
                hasChanges = true;
              }
              break;
          }
          return; // 다음 항목으로
        }
        hasChanges = true;
        switch (key) {
          case 'job':
          case 'job_filter':
            _selectedFilters['직종'] = value;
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
          case 'career':
            _selectedFilters['경력'] = value;
            _selectedFilters['career'] = value;
            break;
          case 'salary':
            _selectedFilters['급여'] = value;
            _selectedFilters['salary'] = value;
            break;
          case 'workType':
            _selectedFilters['근무형태'] = value;
            _selectedFilters['workType'] = value;
            break;
          case 'benefits':
            // 복지 항목 저장
            // benefits 키가 있으면 하위 항목만, benefits_all이 있으면 전체 저장
            if (value is Map && value.containsKey('benefits')) {
              _selectedFilters['복지'] = value['benefits'];
              _selectedFilters['benefits'] = value['benefits'];
            } else if (value is Map && value.containsKey('benefits_all')) {
              _selectedFilters['복지'] = value['benefits_all'];
              _selectedFilters['benefits'] = value['benefits'] ?? value['benefits_all'];
            } else {
              _selectedFilters['복지'] = value;
              _selectedFilters['benefits'] = value;
            }
            break;
          case 'holiday':
            if (!_selectedFilters.containsKey('복지')) {
              _selectedFilters['복지'] = [];
            }
            List<dynamic> welfareList = _selectedFilters['복지'] is List
                ? List.from(_selectedFilters['복지'])
                : [];
            if (value is List) {
              welfareList.addAll(value);
            } else {
              welfareList.add(value);
            }
            _selectedFilters['복지'] = welfareList;
            _selectedFilters['benefits'] = welfareList;
            _selectedFilters['holiday'] = value;
            break;
          case 'employee':
            _selectedFilters['규모'] = value;
            _selectedFilters['employee'] = value;
            break;
        }
      });
      if (hasChanges) {
        _hasSearched = true;
        _displayedCount = 5;
      }
    });
    // 필터 변경이 있으면 목록 갱신
    if (result.isNotEmpty) {
      _fetchCompanies();
    }
  }

  // 필터가 선택되었는지 확인
  bool _isFilterSelected(String label) {
    switch (label) {
      case '직종':
        return _selectedFilters.containsKey('업종') || _selectedFilters.containsKey('job');
      case '지역':
        return _selectedFilters.containsKey('지역') || _selectedFilters.containsKey('city');
      case '채용조건':
        return _selectedFilters.containsKey('경력') || _selectedFilters.containsKey('career') ||
               _selectedFilters.containsKey('급여') || _selectedFilters.containsKey('salary') ||
               _selectedFilters.containsKey('근무형태') || _selectedFilters.containsKey('workType');
      case '회사 정보':
        return _selectedFilters.containsKey('복지') || _selectedFilters.containsKey('benefits') || 
               _selectedFilters.containsKey('휴무일') || _selectedFilters.containsKey('holiday') ||
               _selectedFilters.containsKey('규모') || _selectedFilters.containsKey('employee');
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
          // 전체 목록은 이미 로드되어 있으므로 추가 로드 불필요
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
              case '채용조건':
                return SearchFilterCondition(initialValues: _selectedFilters);
              case '회사 정보':
                return SearchFilterTargetInfo(initialValues: _selectedFilters);
              default:
                return Container(); // 지원하지 않는 필터
            }
          },
        );

        // 2) 사용자가 '닫기'만 눌렀거나, 이미 페이지가 dispose 된 경우
        if (result == null || !mounted) return;

        // 3) 영문 키 → 한글 라벨 매핑 후 필터 저장
        setState(() {
          bool hasChanges = false;
          result.forEach((key, value) {
            // 빈 리스트인 경우 필터 해제
            if (value is List && value.isEmpty) {
              switch (key) {
                case 'job':
                case 'job_filter':
                  if (_selectedFilters.containsKey('직종') || _selectedFilters.containsKey('job') || _selectedFilters.containsKey('job_filter')) {
                    _selectedFilters.remove('직종');
                    _selectedFilters.remove('job');
                    _selectedFilters.remove('job_filter');
                    hasChanges = true;
                  }
                  break;
                case 'city':
                  if (_selectedFilters.containsKey('지역') || _selectedFilters.containsKey('city')) {
                    _selectedFilters.remove('지역');
                    _selectedFilters.remove('city');
                    hasChanges = true;
                  }
                  break;
                case 'career':
                  if (_selectedFilters.containsKey('경력') || _selectedFilters.containsKey('career')) {
                    _selectedFilters.remove('경력');
                    _selectedFilters.remove('career');
                    hasChanges = true;
                  }
                  break;
                case 'salary':
                  if (_selectedFilters.containsKey('급여') || _selectedFilters.containsKey('salary')) {
                    _selectedFilters.remove('급여');
                    _selectedFilters.remove('salary');
                    hasChanges = true;
                  }
                  break;
                case 'workType':
                  if (_selectedFilters.containsKey('근무형태') || _selectedFilters.containsKey('workType')) {
                    _selectedFilters.remove('근무형태');
                    _selectedFilters.remove('workType');
                    hasChanges = true;
                  }
                  break;
                case 'benefits':
                  if (_selectedFilters.containsKey('복지') || _selectedFilters.containsKey('benefits')) {
                    _selectedFilters.remove('복지');
                    _selectedFilters.remove('benefits');
                    hasChanges = true;
                  }
                  break;
                case 'employee':
                  if (_selectedFilters.containsKey('규모') || _selectedFilters.containsKey('employee')) {
                    _selectedFilters.remove('규모');
                    _selectedFilters.remove('employee');
                    hasChanges = true;
                  }
                  break;
              }
              return; // 다음 항목으로
            }
            hasChanges = true;
            switch (key) {
              case 'job':
                _selectedFilters['직종'] = value;
                _selectedFilters['job'] = value; // 영문 키도 저장
                break;
              case 'city':
                _selectedFilters['지역'] = value;
                _selectedFilters['city'] = value;
                break;
              case 'career':
                _selectedFilters['경력'] = value;
                _selectedFilters['career'] = value;
                break;
              case 'salary':
                _selectedFilters['급여'] = value;
                _selectedFilters['salary'] = value;
                break;
              case 'workType':
                _selectedFilters['근무형태'] = value;
                _selectedFilters['workType'] = value;
                break;
              case 'benefits':
                // 복지 항목 저장
                // benefits 키가 있으면 하위 항목만, benefits_all이 있으면 전체 저장
                if (value is Map && value.containsKey('benefits')) {
                  _selectedFilters['복지'] = value['benefits'];
                  _selectedFilters['benefits'] = value['benefits'];
                } else if (value is Map && value.containsKey('benefits_all')) {
                  _selectedFilters['복지'] = value['benefits_all'];
                  _selectedFilters['benefits'] = value['benefits'] ?? value['benefits_all'];
                } else {
                  _selectedFilters['복지'] = value;
                  _selectedFilters['benefits'] = value;
                }
                break;
              case 'holiday':
                // 휴무일 항목 저장 (복지와 통합)
                if (!_selectedFilters.containsKey('복지')) {
                  _selectedFilters['복지'] = [];
                }
                List<dynamic> welfareList = _selectedFilters['복지'] is List
                    ? List.from(_selectedFilters['복지'])
                    : [];
                if (value is List) {
                  welfareList.addAll(value);
                } else {
                  welfareList.add(value);
                }
                _selectedFilters['복지'] = welfareList;
                _selectedFilters['benefits'] = welfareList;
                _selectedFilters['holiday'] = value;
                break;
              case 'employee':
                _selectedFilters['규모'] = value;
                _selectedFilters['employee'] = value;
                break;
            }
          });
          if (hasChanges) {
            _hasSearched = true;
            _displayedCount = 5; // 필터 적용 시 표시 개수 초기화
          }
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

  /// 회사 목록 출력: 선택된 필터 조건에 따라 _companyList를 필터링합니다.
  List<Map<String, dynamic>> _getFilteredCompanyList() {
    return _companyList.where((corp) {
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
          /* ----------  검색어  ---------- */
          case 'keyword': // ★ 이름 + 카테고리 + 업종 + 경험까지 통합 검색
            final String name = (corp['corpName'] ?? corp['name'] ?? '')
                .toString()
                .toLowerCase();
            final String category =
                (corp['category'] ?? '').toString().toLowerCase();

            // ★ 업종: jobs 또는 corpJobs 모두 대응
            final dynamic rawJobs = corp['jobs'] ?? corp['corpJobs'];
            List<String> jobs = [];
            if (rawJobs is List) {
              jobs = rawJobs.map((e) => e.toString()).toList();
            } else if (rawJobs is String && rawJobs.trim().isNotEmpty) {
              try {
                final decoded = jsonDecode(rawJobs);
                if (decoded is List) {
                  jobs = decoded.map((e) => e.toString()).toList();
                } else {
                  jobs = [rawJobs];
                }
              } catch (_) {
                jobs = [rawJobs];
              }
            }
            final String jobsText = jobs.map((e) => e.toLowerCase()).join(', ');

            // (선택) 직무 경험 텍스트 포함
            final dynamic expRaw = corp['corpExp'];
            final List<String> expList = expRaw is List
                ? expRaw.map((e) => e.toString()).toList()
                : (expRaw is String && expRaw.isNotEmpty)
                    ? [expRaw]
                    : [];
            final String expText =
                expList.map((e) => e.toLowerCase()).join(', ');

            final String haystack = [name, category, jobsText, expText]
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
              final String addr = (corp['address'] ?? corp['corpAdrees'] ?? corp['corpAddress'] ?? '').toString();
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

          /* ----------  직종  ---------- */
          case 'job_filter':
            // job_filter는 이미 하위 항목만 포함
            // ★ 서버는 corpJobs 로 내려올 수 있음 → 둘 다 지원
            final dynamic raw = corp['jobs'] ?? corp['corpJobs'];
            List<String> corpJobs = [];
            
            // 데이터 파싱 (JSON 배열, 쉼표로 구분된 문자열, 리스트 모두 처리)
            // "/" 문자가 포함된 직군명도 정확히 파싱되도록 개선
            if (raw is String) {
              final trimmedRaw = raw.trim();
              if (trimmedRaw.isEmpty) {
                corpJobs = [];
              } else {
                try {
                  // JSON 배열인지 확인 (예: ["앱개발","프론트엔드/백엔드","IT기획/PM"])
                  final decoded = jsonDecode(trimmedRaw);
                  if (decoded is List) {
                    corpJobs = decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
                  } else {
                    // JSON 객체이거나 다른 형식인 경우, 쉼표로 구분된 문자열로 처리
                    corpJobs = _parseCommaSeparatedString(trimmedRaw);
                  }
                } catch (_) {
                  // JSON 파싱 실패 시 쉼표로 구분된 문자열로 처리
                  corpJobs = _parseCommaSeparatedString(trimmedRaw);
                }
              }
            } else if (raw is List) {
              corpJobs = raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
            } else if (raw != null) {
              // 다른 타입인 경우 문자열로 변환 후 파싱
              corpJobs = _parseCommaSeparatedString(raw.toString().trim());
            }

            // 디버깅: 필터링 로직 확인
            debugPrint('🔍 [직군 필터링] 선택된 직군: $values');
            debugPrint('🔍 [직군 필터링] 회사 직군 데이터 (raw): $raw');
            debugPrint('🔍 [직군 필터링] 회사 직군 목록 (파싱 후): $corpJobs');

            // 사용자가 선택한 직군이 회사의 직군 목록에 포함되어 있으면 통과 (3개 선택 시 각각 매칭되는 회사 모두 노출)
            // 회원가입 시 저장 포맷("대분류 소분류")과 필터 선택값("소분류")이 다를 수 있으므로 contains로 검색
            if (values.isNotEmpty && corpJobs.isNotEmpty) {
              bool hasMatch = false;
              for (final selectedJob in values) {
                final trimmedSelected = selectedJob.trim().toLowerCase();
                // 정확히 일치하거나 포함 관계 확인 (회원가입 포맷과 필터 포맷 차이 처리)
                for (final corpJob in corpJobs) {
                  final trimmedCorpJob = corpJob.trim().toLowerCase();
                  if (trimmedSelected == trimmedCorpJob ||
                      trimmedCorpJob.contains(trimmedSelected) ||
                      trimmedSelected.contains(trimmedCorpJob)) {
                    hasMatch = true;
                    debugPrint('✅ [직군 필터링] 매칭 성공: "$selectedJob" ⊆ "$corpJob"');
                    break;
                  }
                }
                if (hasMatch) break;
              }
              if (!hasMatch) {
                debugPrint('❌ [직군 필터링] 매칭 실패: 선택된 직군 $values, 회사 직군 $corpJobs');
                matches = false;
              }
            } else if (values.isNotEmpty && corpJobs.isEmpty) {
              // 회사에 직군 데이터가 없으면 제외
              debugPrint('❌ [직군 필터링] 회사 직군 데이터 없음');
              matches = false;
            }
            break;
          case 'job':
          case '직종':
          case '업종':
            // job 키는 job_filter가 없을 때만 사용 (하위 항목만 필터링)
            // ★ 서버는 corpJobs 로 내려올 수 있음 → 둘 다 지원
            final dynamic raw = corp['jobs'] ?? corp['corpJobs'];
            List<String> corpJobs = [];

            // 데이터 파싱 (JSON 배열, 쉼표로 구분된 문자열, 리스트 모두 처리)
            // "/" 문자가 포함된 직군명도 정확히 파싱되도록 개선
            if (raw is String) {
              final trimmedRaw = raw.trim();
              if (trimmedRaw.isEmpty) {
                corpJobs = [];
              } else {
                try {
                  // JSON 배열인지 확인 (예: ["앱개발","프론트엔드/백엔드","IT기획/PM"])
                  final decoded = jsonDecode(trimmedRaw);
                  if (decoded is List) {
                    corpJobs = decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
                  } else {
                    // JSON 객체이거나 다른 형식인 경우, 쉼표로 구분된 문자열로 처리
                    corpJobs = _parseCommaSeparatedString(trimmedRaw);
                  }
                } catch (_) {
                  // JSON 파싱 실패 시 쉼표로 구분된 문자열로 처리
                  corpJobs = _parseCommaSeparatedString(trimmedRaw);
                }
              }
            } else if (raw is List) {
              corpJobs = raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
            } else if (raw != null) {
              // 다른 타입인 경우 문자열로 변환 후 파싱
              corpJobs = _parseCommaSeparatedString(raw.toString().trim());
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

            // 사용자가 선택한 직군이 회사의 직군 목록에 포함되어 있으면 통과 (3개 선택 시 각각 매칭되는 회사 모두 노출)
            // 회원가입 시 저장 포맷("대분류 소분류")과 필터 선택값("소분류")이 다를 수 있으므로 contains로 검색
            if (filterValues.isNotEmpty && corpJobs.isNotEmpty) {
              bool hasMatch = false;
              for (final selectedJob in filterValues) {
                final trimmedSelected = selectedJob.trim().toLowerCase();
                // 정확히 일치하거나 포함 관계 확인 (회원가입 포맷과 필터 포맷 차이 처리)
                for (final corpJob in corpJobs) {
                  final trimmedCorpJob = corpJob.trim().toLowerCase();
                  if (trimmedSelected == trimmedCorpJob ||
                      trimmedCorpJob.contains(trimmedSelected) ||
                      trimmedSelected.contains(trimmedCorpJob)) {
                    hasMatch = true;
                    break;
                  }
                }
                if (hasMatch) break;
              }
              if (!hasMatch) {
                matches = false;
              }
            } else if (filterValues.isNotEmpty && corpJobs.isEmpty) {
              // 회사에 직군 데이터가 없으면 제외
              matches = false;
            }
            break;

          /* ----------  경력  ---------- */
          case 'career':
          case '경력':
            {
              final dynamic raw = corp['career'] ?? corp['userCareer'];
              List<String> careers = [];

              if (raw is List) {
                careers = raw.map((e) => e.toString().trim()).toList();
              } else if (raw is String && raw.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(raw);
                  if (decoded is List) {
                    careers = decoded.map((e) => e.toString().trim()).toList();
                  } else {
                    careers = raw.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  careers = raw.split(',').map((e) => e.trim()).toList();
                }
              }

              // 경력 필터링: 선택된 값 중 하나라도 매칭되면 통과
              // "상관 없음"이 선택된 경우 모든 회사 통과
              if (values.contains('상관 없음')) {
                // 모든 회사 통과
              } else if (careers.isEmpty) {
                matches = false;
              } else {
                // 경력 값 매칭 (1년차, 2년차, 3년차 이상 등)
                bool matched = false;
                for (final v in values) {
                  if (careers.contains(v)) {
                    matched = true;
                    break;
                  }
                }
                if (!matched) matches = false;
              }
              break;
            }

          /* ----------  성별  ---------- */
          case 'gender':
          case '성별':
            final int genderVal = corp['gender'] ?? 2; // 0: 남 ‧ 1: 여 ‧ 2: 무관

            // 💡 동의어(대소문자 포함) → Boolean 플래그
            final bool maleSel = values.any(
                (v) => v == '남자' || v == '남성' || v.toLowerCase() == 'male');
            final bool femaleSel = values.any(
                (v) => v == '여자' || v == '여성' || v.toLowerCase() == 'female');
            final bool anySel =
                values.any((v) => v == '무관' || v.toLowerCase() == 'any');

            if ((maleSel && genderVal != 0) ||
                (femaleSel && genderVal != 1) ||
                (anySel && genderVal != 2)) {
              matches = false;
            }
            break;

          /* ----------  국적  ---------- */
          case 'nationality':
          case '국적':
            final int natCode = corp['nationality'] ?? 4; // 0~4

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
              if (ok) break;
            }
            if (!ok) matches = false;
            break;

          /* ----------  근무형태  ---------- */
          case 'workType':
          case '근무형태':
            List<String> workTypes = [];

            /// ↓↓↓ **이 줄만 교체** ↓↓↓
            final dynamic raw = corp['work_types'] ??
                corp['corpWorkTypes'] ??
                corp['workTypes'];

            if (raw is List) {
              workTypes = raw.map((e) => e.toString()).toList();
            } else if (raw is String) {
              try {
                final decoded = jsonDecode(raw); // JSON 배열인가?
                if (decoded is List) {
                  workTypes = decoded.map((e) => e.toString()).toList();
                } else {
                  workTypes = raw.split(',').map((e) => e.trim()).toList();
                }
              } catch (_) {
                workTypes = raw.split(',').map((e) => e.trim()).toList();
              }
            }

            if (!values.any(workTypes.contains)) matches = false;
            break;

          /* ----------  최소근무 기간  ---------- */
          case 'minwork':
          case '최소근무':
            final String periodStr = (corp['period'] ?? '').toString();
            if (!values.any(periodStr.contains)) matches = false;
            break;

          /* ----------  나이  ---------- */
          case 'age':
          case '나이':
            final String ageStr = (corp['ageRange'] ?? '').toString();
            if (!values.any(ageStr.contains)) matches = false;
            break;

          /* ----------  성격  ---------- */
          case 'appealStatus':
          case '성격':
            {
              final dynamic raw = corp['corpAppeal'];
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

              print('[🔍 appealStatus 검사] values=$values / corp=$appeals');
              if (!values.any(appeals.contains)) matches = false;
              break;
            }

          /* ---------- 직무 경력 ---------- */
          case 'jobExperience':
          case '경험':
            {
              final dynamic raw = corp['corpExp'];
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

              print('[🔍 rawVal 검사] values=$values / corp=$rawVal');
              if (!values.any(rawVal.contains)) matches = false;
              break;
            }

          /* ---------- mbti ---------- */
          case 'mbti':
          case '성격유형검사':
            {
              final dynamic raw = corp['corpMbti'];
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

              print('[🔍 mbti 검사] values=$values / corp=$mbtis');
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
            // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
            final String sal = (corp['workPay'] ??
                    corp['pay'] ?? // ← DB 컬럼
                    corp['salary'] ??
                    corp['corpSalary'] ?? // 예비
                    '')
                .toString()
                .toLowerCase()
                .trim();

            // "상관없음"이 선택된 경우 모든 회사 통과
            if (values.contains('상관없음')) {
              // 모든 회사 통과
            } else if (sal.isEmpty) {
              matches = false;
            } else {
              // 급여 필터링: 선택된 값 중 하나라도 매칭되면 통과
              bool matched = false;
              for (final v in values) {
                final vLower = v.toString().toLowerCase().trim();
                if (vLower == '협의') {
                  // "협의"는 "협의", "회사 내규" 등이 포함되면 매칭
                  if (sal.contains('협의') || sal.contains('내규')) {
                    matched = true;
                    break;
                  }
                } else if (vLower == '최저시급 이상') {
                  // "최저시급 이상"은 급여 정보가 있으면 매칭 (협의가 아닌 경우)
                  if (sal.isNotEmpty && !sal.contains('협의') && !sal.contains('내규')) {
                    matched = true;
                    break;
                  }
                } else if (sal.contains(vLower)) {
                  matched = true;
                  break;
                }
              }
              if (!matched) matches = false;
            }
            break;

          /* ---------- 흡연 ---------- */
          case 'smoke':
          case '흡연': // _selectedFilters 표시 라벨
            // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
            final String smoke = (corp['corpSmoke'] ??
                    corp['smoke'] ?? // ← DB 컬럼
                    '')
                .toString()

                // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
                .toLowerCase()
                .trim();

            // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
            if (smoke.isEmpty ||
                !values.any(
                  (v) => smoke.contains(v.toString().toLowerCase().trim()),
                )) {
              matches = false;
            }
            break;

          /* ---------- 음주 ---------- */
          case 'drunk':
          case '음주': // _selectedFilters 표시 라벨
            // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
            final String drink = (corp['corpDrunk'] ??
                    corp['drunk'] ?? // ← DB 컬럼
                    '')
                .toString()

                // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
                .toLowerCase()
                .trim();

            // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
            if (drink.isEmpty ||
                !values.any(
                  (v) => drink.contains(v.toString().toLowerCase().trim()),
                )) {
              matches = false;
            }
            break;

          /* ---------- 종교 ---------- */
          case 'religion':
          case '종교': // _selectedFilters 표시 라벨
            // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
            final String rel = (corp['corpReligion'] ??
                    corp['religion'] ?? // ← DB 컬럼
                    '')
                .toString()

                // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
                .toLowerCase()
                .trim();

            // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
            if (rel.isEmpty ||
                !values.any(
                  (v) => rel.contains(v.toString().toLowerCase().trim()),
                )) {
              matches = false;
            }
            break;

          /* ---------- 특기 ---------- */
          case 'specialty':
          case '특기':
            {
              final dynamic raw = corp['corpSpecialty'];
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

          /* ---------- 직책 ---------- */
          case 'positions':
          case '직책':
            {
              final dynamic raw = corp['workpositions'];
              List<String> position = [];

              if (raw is List) {
                position = raw.map((e) => e.toString()).toList();
              } else if (raw is String && raw.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(raw);
                  if (decoded is List) {
                    position = decoded.map((e) => e.toString()).toList();
                  } else {
                    position = raw.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  position = raw.split(',').map((e) => e.trim()).toList();
                }
              }

              print('[🔍 mbti 검사] values=$values / corp=$position');
              print(
                  '[❓ MBTI 매칭 여부] matched = ${values.any((v) => position.contains(v))}');

              // ❗ 중요: 값이 없거나 비교 실패 시 matches = false 처리
              if (position.isEmpty ||
                  !values.any((v) => position.contains(v))) {
                matches = false;
              }

              break;
            }

          /* ---------- 업무환경 ---------- */
          case 'locations':
          case '업무환경': // _selectedFilters 표시 라벨
            // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
            final String loc = (corp['worklocation'] ??
                    corp['religion'] ?? // ← DB 컬럼
                    '')
                .toString()

                // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
                .toLowerCase()
                .trim();

            // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
            if (loc.isEmpty ||
                !values.any(
                  (v) => loc.contains(v.toString().toLowerCase().trim()),
                )) {
              matches = false;
            }
            break;

          /* ---------- 근무요일 ---------- */
          case 'workday':
          case '근무요일': // _selectedFilters 표시 라벨
            // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
            final String wod = (corp['workdays'] ??
                    corp['workdays'] ?? // ← DB 컬럼
                    '')
                .toString()

                // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
                .toLowerCase()
                .trim();

            // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
            if (wod.isEmpty ||
                !values.any(
                  (v) => wod.contains(v.toString().toLowerCase().trim()),
                )) {
              matches = false;
            }
            break;

          /* ---------- 근무시간 ---------- */
          case 'worktime':
          case '근무시간': // _selectedFilters 표시 라벨
            // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
            final String wot = (corp['worktimes'] ??
                    corp['worktimes'] ?? // ← DB 컬럼
                    '')
                .toString()

                // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
                .toLowerCase()
                .trim();

            // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
            if (wot.isEmpty ||
                !values.any(
                  (v) => wot.contains(v.toString().toLowerCase().trim()),
                )) {
              matches = false;
            }
            break;

          /* ---------- 휴무일 ---------- */
          case 'holiday':
          case '휴무일':
            {
              final dynamic raw = corp['workholidays'];
              List<String> hod = [];

              if (raw is List) {
                hod = raw.map((e) => e.toString()).toList();
              } else if (raw is String && raw.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(raw);
                  if (decoded is List) {
                    hod = decoded.map((e) => e.toString()).toList();
                  } else {
                    hod = raw.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  hod = raw.split(',').map((e) => e.trim()).toList();
                }
              }

              print('[🔍 mbti 검사] values=$values / corp=$hod');
              print(
                  '[❓ MBTI 매칭 여부] matched = ${values.any((v) => hod.contains(v))}');

              // ❗ 중요: 값이 없거나 비교 실패 시 matches = false 처리
              if (hod.isEmpty || !values.any((v) => hod.contains(v))) {
                matches = false;
              }

              break;
            }

          /* ---------- 복지 (휴무일 포함) ---------- */
          case 'benefits':
          case '복지':
            {
              // 복지 데이터 구조 (1_select_info.dart의 138-199 라인 데이터)
              final Map<String, List<String>> welfareData = {
                "급여, 성과": ["인센티브제", "성과급", "연봉 인상제", "명절 상여금", "장기근속 포상", "연말 보너스", "우수사원 포상", "직무능력급", "스톡옵션"],
                "근무 환경": ["휴게공간/카페테리아", "자율복장", "사내식당/구내식당", "휴게실/수면실", "4대 보험"],
                "휴가, 정기 휴일": ["리프레시 휴가", "생일 휴가", "경조사 휴가", "출산/육아 휴가", "가족돌봄 휴가", "장기근속 휴가"],
                "생활, 복지": ["기숙사 제공", "사택 지원", "주거 보조금", "교통비 지원", "자녀 학자금 지원", "통신비 지원", "식대·간식", "차량유지비 지원", "건강검진", "의료비 지원"],
                "교육, 성장": ["직무 교육비 지원", "도서비 지원", "자격증 취득 지원", "외국어 교육", "멘토링 제도", "사내 세미나", "컨퍼런스 참가비 지원", "교육휴가", "리더십 교육", "교육·도서비"],
                "문화, 행사": ["사내 동호회", "생일 파티", "명절 선물", "가족 초청 행사", "사내 행사(송년회, 창립기념일 등)", "문화생활 지원", "영화 관람 지원"],
                "복지 포인트": ["복지 포인트", "자율 복지비", "사내몰 포인트", "선물카드 제공", "복지포인트로 문화/여가 사용", "연 1회 포상 포인트 지급"]
              };
              
              // 모든 하위 항목 추출
              final allSubItems = <String>[];
              welfareData.forEach((category, items) {
                allSubItems.addAll(items);
              });
              
              // 선택된 값 중 하위 항목만 필터링
              final filterValues = values.where((v) => allSubItems.contains(v)).toList();
              
              if (filterValues.isEmpty) {
                // 하위 항목이 없으면 필터링하지 않음
                break;
              }
              
              // 복지 항목
              final dynamic rawBenefits = corp['workbenefits'] ?? corp['workBenefits'] ?? corp['work_benefits'];
              List<String> benefits = [];

              if (rawBenefits is List) {
                benefits = rawBenefits.map((e) => e.toString()).toList();
              } else if (rawBenefits is String && rawBenefits.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(rawBenefits);
                  if (decoded is List) {
                    benefits = decoded.map((e) => e.toString()).toList();
                  } else {
                    benefits = rawBenefits.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  benefits = rawBenefits.split(',').map((e) => e.trim()).toList();
                }
              }

              // 휴무일 항목
              final dynamic rawHolidays = corp['workholidays'] ?? corp['workHolidays'] ?? corp['work_holidays'];
              List<String> holidays = [];

              if (rawHolidays is List) {
                holidays = rawHolidays.map((e) => e.toString()).toList();
              } else if (rawHolidays is String && rawHolidays.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(rawHolidays);
                  if (decoded is List) {
                    holidays = decoded.map((e) => e.toString()).toList();
                  } else {
                    holidays = rawHolidays.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  holidays = rawHolidays.split(',').map((e) => e.trim()).toList();
                }
              }

              // 필터링: 선택된 하위 항목 중 하나라도 매칭되면 통과 (3개 선택 시 각각 매칭되는 회사 모두 노출)
              bool matched = false;
              for (final v in filterValues) {
                // 복지 항목에서 매칭
                if (benefits.contains(v)) {
                  matched = true;
                  break;
                }
                // 휴무일 항목에서 매칭
                if (holidays.contains(v)) {
                  matched = true;
                  break;
                }
              }

              if (!matched) {
                matches = false;
              }

              break;
            }

          /* ---------- 규모 (인원수 기반) ---------- */
          case 'employee':
          case '규모':
          case '직원수':
            {
              // 인원수 문자열에서 숫자 추출
              final String empStr = (corp['corpemployee'] ??
                      corp['employee'] ??
                      '')
                  .toString()
                  .toLowerCase()
                  .trim();

              // 숫자 추출 (예: "100명 이상" → 100, "10명 미만" → 10)
              final RegExp numRegex = RegExp(r'\d+');
              final match = numRegex.firstMatch(empStr);
              final int? empCount = match != null ? int.tryParse(match.group(0)!) : null;

              if (empCount == null) {
                matches = false;
                break;
              }

              // 규모 필터 매칭 (인원수 범위로 변환된 값과 비교)
              bool matched = false;
              for (final v in values) {
                // 인원수 범위 문자열인 경우 (예: "500명 이상", "10명 미만")
                if (v.contains('명')) {
                  final vMatch = numRegex.firstMatch(v);
                  final int? vCount = vMatch != null ? int.tryParse(vMatch.group(0)!) : null;
                  if (vCount != null) {
                    if (v.contains('이상') && empCount >= vCount) {
                      matched = true;
                      break;
                    } else if (v.contains('미만') && empCount < vCount) {
                      matched = true;
                      break;
                    }
                  }
                } else {
                  // 규모 이름인 경우 (예: "대기업", "중소기업")
                  switch (v) {
                    case '대기업':
                      if (empCount >= 500) matched = true;
                      break;
                    case '중견기업':
                      if (empCount >= 300 && empCount < 500) matched = true;
                      break;
                    case '중소기업':
                      if (empCount >= 10 && empCount < 300) matched = true;
                      break;
                    case '스타트업':
                      if (empCount < 30) matched = true;
                      break;
                    case '업체':
                      if (empCount < 10) matched = true;
                      break;
                  }
                }
                if (matched) break;
              }

              if (!matched) {
                matches = false;
              }
              break;
            }

          /* ---------- 연매출 ---------- */
          case 'sales':
          case '연매출': // _selectedFilters 표시 라벨
            // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
            final String sales = (corp['corpsales'] ??
                    corp['sales'] ?? // ← DB 컬럼
                    '')
                .toString()

                // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
                .toLowerCase()
                .trim();

            // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
            if (sales.isEmpty ||
                !values.any(
                  (v) => sales.contains(v.toString().toLowerCase().trim()),
                )) {
              matches = false;
              print('[DEBUG] key=$key values=$values / corp=$sales');
            }
            break;

          /* ----------  기타 키 무시 ---------- */
          default:
            break;
        }

        if (!matches) return; // 더 이상 비교할 필요 없으면 탈출
      });

      /* ----------  2) 계층형 업종 강제 적용 ---------- */
      if (!matches) return false;

      return matches;
    }).toList();
  }

  Widget _buildCompanyCard(Map<String, dynamic> company, int index) {
    final corpId = '${company['corpId'] ?? company['corp_id'] ?? ''}'; // corpId 추출

    final dynamic worktypeRaw =
        company["corpWorkTypes"] ?? company["work_types"]; // ← 한-줄만 교체
    List<String> worktypeList = [];

    if (worktypeRaw is List) {
      worktypeList = worktypeRaw.map((e) => e.toString()).toList();
    } else if (worktypeRaw is String) {
      try {
        final decoded = jsonDecode(worktypeRaw);
        if (decoded is List) {
          worktypeList = decoded.map((e) => e.toString()).toList();
        } else {
          worktypeList = [worktypeRaw];
        }
      } catch (_) {
        worktypeList = [worktypeRaw];
      }
    }
    final String worktypeText = worktypeList.join(", ");

    final List<String> images = (company['corp_images'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    int index = _companyList.indexOf(company); // ✅ currentIndex 지정용
    final newItem = Map<String, dynamic>.from(company);
    newItem['corpId'] = company['corpId']; // ✅ 키 이름 맞춰줌

    String _asText(dynamic v) {
      if (v == null) return '-';
      if (v is List) {
        // 빈 문자열 필터링
        final filtered = v.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
        if (filtered.isEmpty) return '-';
        return filtered.join(', ');
      }
      return v.toString();
    }

    final nameText = company["corpName"] ?? company["name"] ?? "회사명 없음";
    final addrText =
        company["corpAdrees"] ?? company["address"] ?? company["corpAddress"] ?? "-";
    
    // 위치 정보 (원본 주소 그대로 사용)
    final locationText = (addrText != null && addrText != '-' && addrText.isNotEmpty) ? addrText : '';
    
    String _scaleLabel(String raw) {
      if (raw.isEmpty || raw == '-') return '-';
      
      // 규모 값 치환 로직
      final trimmed = raw.trim();
      
      // 쉼표로 구분된 여러 값이 있을 수 있음
      final parts = trimmed.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      
      // 각 부분을 확인하여 치환
      final has500 = parts.any((p) => p.contains('500명 이상'));
      final has300 = parts.any((p) => p.contains('300명 이상'));
      final has30 = parts.any((p) => p.contains('30명 이상'));
      final has50 = parts.any((p) => p.contains('50명 이상'));
      final has100 = parts.any((p) => p.contains('100명 이상') || p.contains('인원 수 100명 이상'));
      final has10Over = parts.any((p) => p.contains('10명 이상'));
      final has10Under = parts.any((p) => p.contains('10명 미만'));
      
      // 우선순위: 대기업 > 중견기업 > 중소기업 > 스타트업 > 업체
      if (has500) {
        return '#대기업';
      }
      
      if (has300) {
        return '#중견기업';
      }
      
      if (has30 || has50 || has100) {
        return '#중소기업';
      }
      
      if (has10Over) {
        return '#스타트업';
      }
      
      if (has10Under) {
        return '#업체';
      }
      
      // 매칭되지 않으면 원본 반환
      return raw;
    }

    String _jobFromTarget(Map<String, dynamic> data) {
      // /allcorp API는 corpJobs 키로 직종을 반환
      final rawJobs = data['corpJobs'] ?? data['jobs'];
      
      if (rawJobs == null) return '-';
      
      List<String> jobList = [];
      
      // JSON 문자열인 경우 파싱
      // "/" 문자가 포함된 직군명도 정확히 파싱되도록 개선
      if (rawJobs is String) {
        final trimmedRaw = rawJobs.trim();
        if (trimmedRaw.isEmpty) {
          jobList = [];
        } else {
          try {
            // JSON 배열인지 확인 (예: ["앱개발","프론트엔드/백엔드","IT기획/PM"])
            final decoded = jsonDecode(trimmedRaw);
            if (decoded is List) {
              jobList = decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
            } else {
              // JSON 객체이거나 다른 형식인 경우, 쉼표로 구분된 문자열로 처리
              jobList = _parseCommaSeparatedString(trimmedRaw);
            }
          } catch (_) {
            // JSON 파싱 실패 시 쉼표로 구분된 문자열로 처리
            jobList = _parseCommaSeparatedString(trimmedRaw);
          }
        }
      } else if (rawJobs is List) {
        // 이미 List인 경우
        jobList = rawJobs.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      } else if (rawJobs.toString().trim().isNotEmpty) {
        jobList = _parseCommaSeparatedString(rawJobs.toString().trim());
      }
      
      // 빈 리스트인 경우
      if (jobList.isEmpty) return '-';
      
      // 원본 데이터 그대로 반환 (모든 직군 표시)
      return jobList.join(', ');
    }

    // /allcorp API는 corpemployee 키로 규모를 반환
    final rawScale = _asText(company["corpemployee"] ?? company["employee"] ?? company["corpEmp"] ?? company["scale"]);
    final scaleText = _scaleLabel(rawScale);
    final jobText = _jobFromTarget(company);
    String _salaryText(String raw) {
      if (raw.isEmpty || raw == '-') return '-';
      
      // JSON 문자열인 경우 파싱 (빈 값 필터링)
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
        } catch (_) {
          // JSON 파싱 실패 시 일반 문자열로 처리
        }
      }
      
      // 쉼표로 구분된 문자열에서 빈 값 제거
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

    final salaryText =
        _salaryText(_asText(company["salary"] ?? company["corpSalary"] ?? company["workPay"]));
    final contractText = worktypeText.isNotEmpty ? worktypeText : "-";

    // 복지 데이터 확인 (work_holidays, work_benefits 각각 null이 아니면 1건씩)
    int welfareCount = 0;

    // work_holidays 확인 (서버: workholidays, workHolidays, work_holidays)
    final holidays = company["workholidays"] ?? company["workHolidays"] ?? company["work_holidays"];
    if (holidays != null && holidays.toString().trim().isNotEmpty &&
        holidays.toString().toLowerCase() != 'null' && holidays.toString() != '[]') {
      welfareCount++;
      debugPrint('🎁 [회사목록 $corpId] work_holidays 있음: $holidays');
    }

    // work_benefits 확인 (서버: workbenefits, workBenefits, work_benefits)
    final benefits = company["workbenefits"] ?? company["workBenefits"] ?? company["work_benefits"];
    if (benefits != null && benefits.toString().trim().isNotEmpty &&
        benefits.toString().toLowerCase() != 'null' && benefits.toString() != '[]') {
      welfareCount++;
      debugPrint('🎁 [회사목록 $corpId] work_benefits 있음: $benefits');
    }

    final welfareText = welfareCount >= 2 ? '#다양한 복지' : '';
    debugPrint('🎁 [회사목록 $corpId] 복지 총 $welfareCount건, 표시: "$welfareText"');

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchUserCardUnified(
              item: newItem,
              userId: _userId ?? '',
              allCorps: _companyList,
              currentIndex: index,
              adType: '',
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
                                      'assets/icon_img/match/no_img_corp.png',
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
                                          'assets/icon_img/match/no_img_corp.png',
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
                                      'assets/icon_img/match/no_img_corp.png',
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
                          ? Image.network(
                              images[0],
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) {
                                  return child;
                                }
                                return ShimmerSkeleton(
                                  width: double.infinity,
                                  height: double.infinity,
                                  borderRadius: BorderRadius.circular(8.r),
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
                                      'assets/icon_img/match/no_img_corp.png',
                                      width: 80.w,
                                      height: 80.h,
                                    ),
                                  ),
                                );
                              },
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
                                  'assets/icon_img/match/no_img_corp.png',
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
                      // 회사명
                      Text(
                        nameText,
                        style: TextStyle(
                          fontSize: 24.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      SizedBox(height: 2.h),
                      // 규모와 복지
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              scaleText,
                              style: TextStyle(
                                fontSize: 16.sp,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          if (welfareText.isNotEmpty) ...[
                            SizedBox(width: 6.w),
                            Flexible(
                              child: Text(
                                welfareText,
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ],
                      ),
                      // 위치 정보
                      if (locationText.isNotEmpty) ...[
                        SizedBox(height: 2.h),
                        Text(
                          locationText,
                          style: TextStyle(
                            fontSize: 16.sp,
                            color: Colors.white,
                          ),
                        ),
                      ],
                      SizedBox(height: 70.h),
                      // 채용 정보 헤더
                      Text(
                        '#채용 정보',
                        style: TextStyle(
                          fontSize: 16.sp,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      // 직군
                      Text(
                        '[직군] $jobText',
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
                        '[형태] $contractText',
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
