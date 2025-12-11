//유저 로그인 > 회사 노출

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:ui';
import 'dart:convert';
import 'package:lottie/lottie.dart';
import '../components/big_ads2.dart';
import '../components/ads_company_search.dart';
import '../components/watermarked_image.dart';
import 'package:shared_preferences/shared_preferences.dart'; // corpId 저장소
import '../maching_card/corp/match_card_user.dart';
import '../components/popup/popup_single_filter.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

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
                bottom: -50, // 필터칩 프레임 하단에서 아래로
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    height: 50,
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

  String? _corpId; // corpId 변수 추가

  Future<void> _fetchCompanies() async {
    try {
      final response =
          await http.get(Uri.parse('${AppConfig.apiBaseUrl}/allcorp'));

      if (!mounted) return; // ⬅️ 추가! 페이지가 살아있을 때만 진행

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final List<dynamic> data = jsonResponse['data'];
        // 랜덤으로 섞기
        final shuffled = List<Map<String, dynamic>>.from(data.cast<Map<String, dynamic>>());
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
    // 5개째 항목 아래에 배너형 광고 배치
    final adIndex = displayedList.length >= 5 ? 5 : -1;
    final totalCount = displayedList.length + (adIndex != -1 ? 1 : 0);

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
            SliverToBoxAdapter(child: SizedBox(height: 10)),
        // 슬롯형 광고 (상단)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: AdComponentSearch(corpId: _corpId ?? '', userId: _userId ?? ''),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 10)),
        // 회사 목록
        if (displayedList.isNotEmpty)
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (adIndex != -1 && index == adIndex) {
                  // 배너형 광고 (5개째 항목 아래)
                  return const AdSlider2(horizontalPadding: 0);
                }
                final dataIndex =
                    (adIndex != -1 && index > adIndex) ? index - 1 : index;
                return _buildCompanyCard(displayedList[dataIndex], dataIndex);
              },
              childCount: totalCount,
            ),
          )
        else if (_hasSearched && filtered.isEmpty)
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 40),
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
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: Lottie.asset(
                        'assets/lottie/loading_ui.json',
                        fit: BoxFit.contain,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      '추가 목록을 불러오는 중...',
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: 20)),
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
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Color(0xFFE8E8E8),
                        shape: BoxShape.circle,
                        boxShadow: [
                          // 외곽 어두운 그림자 (오른쪽 아래)
                          BoxShadow(
                            color: Colors.grey.shade400,
                            offset: Offset(4, 4),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                          // 외곽 밝은 그림자 (왼쪽 위)
                          BoxShadow(
                            color: Colors.white,
                            offset: Offset(-4, -4),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          Icons.tune,
                          color: Colors.grey[700],
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                  // 필터 개수 배지
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      width: 20,
                      height: 20,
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
                          fontSize: 11,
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
                spacing: 8,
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
      result.forEach((key, value) {
        switch (key) {
          case 'job':
            _selectedFilters['직종'] = value;
            _selectedFilters['job'] = value;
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
            _selectedFilters['복지'] = value;
            _selectedFilters['benefits'] = value;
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
      _hasSearched = true;
      _displayedCount = 5;
    });
    _fetchCompanies();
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
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Color(0xFFE8E8E8),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            // 외곽 어두운 그림자 (오른쪽 아래)
            BoxShadow(
              color: Colors.grey.shade400,
              offset: Offset(3, 3),
              blurRadius: 6,
              spreadRadius: 1,
            ),
            // 외곽 밝은 그림자 (왼쪽 위)
            BoxShadow(
              color: Colors.white,
              offset: Offset(-3, -3),
              blurRadius: 6,
              spreadRadius: 1,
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
                fontSize: 14,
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
          builder: (_) => PopupSingleFilter(
            filterType: label,
            initialValues: _selectedFilters,
          ),
        );

        // 2) 사용자가 '닫기'만 눌렀거나, 이미 페이지가 dispose 된 경우
        if (result == null || !mounted) return;

        // 3) 영문 키 → 한글 라벨 매핑 후 필터 저장
        setState(() {
          result.forEach((key, value) {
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
                _selectedFilters['복지'] = value;
                _selectedFilters['benefits'] = value;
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
        });
        // 사용자가 필터를 적용했으므로 검색 상태로 전환하고 목록 로드
        setState(() {
          _hasSearched = true;
          _displayedCount = 5; // 필터 적용 시 표시 개수 초기화
        });
        _fetchCompanies();
  }

  /// 회사 목록 출력: 선택된 필터 조건에 따라 _companyList를 필터링합니다.
  List<Map<String, dynamic>> _getFilteredCompanyList() {
    return _companyList.where((corp) {
      bool matches = true;

      // 1) 단일·다중 값 모두 처리할 수 있게 변환
      _selectedFilters.forEach((key, rawVal) {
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
              final String addr = (corp['address'] ?? '').toString();
              if (addr.length < 2) {
                matches = false;
                break;
              }

              final String city2 = addr.substring(0, 2);
              if (!values.contains(city2)) matches = false;
              break;
            }

          /* ----------  직종  ---------- */
          case 'job':
          case '직종':
          case '업종':
            // ★ 서버는 corpJobs 로 내려올 수 있음 → 둘 다 지원
            final dynamic raw = corp['jobs'] ?? corp['corpJobs'];
            final List<String> corpJobs = (raw is String)
                ? List<String>.from(jsonDecode(raw))
                : List<String>.from(raw ?? []);

            if (values.isNotEmpty && !values.any(corpJobs.contains)) {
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

              if (careers.isEmpty || !values.any(careers.contains)) {
                matches = false;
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
                    corp['salary'] ?? // 예비
                    '')
                .toString()

                // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
                .toLowerCase()
                .trim();

            // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
            if (sal.isEmpty ||
                !values.any(
                  (v) => sal.contains(v.toString().toLowerCase().trim()),
                )) {
              matches = false;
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
              // 복지 항목
              final dynamic rawBenefits = corp['workbenefits'];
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
              final dynamic rawHolidays = corp['workholidays'];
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

              // "정기휴무일 있음" 체크
              bool hasRegularHoliday = holidays.isNotEmpty;

              // 복지 + 휴무일 통합 리스트
              List<String> allWelfare = List.from(benefits);
              if (hasRegularHoliday) {
                allWelfare.add('정기휴무일 있음');
              }

              // 필터링: 선택된 값 중 하나라도 매칭되면 통과
              bool matched = false;
              for (final v in values) {
                // "정기휴무일 있음"은 휴무일이 있으면 매칭
                if (v == '정기휴무일 있음') {
                  if (hasRegularHoliday) {
                    matched = true;
                    break;
                  }
                } 
                // 일반 복지 항목은 benefits 리스트에서 매칭
                else if (benefits.contains(v)) {
                  matched = true;
                  break;
                }
                // 휴무일 항목은 holidays 리스트에서 매칭
                else if (holidays.contains(v)) {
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
      if (rawJobs is String) {
        try {
          final decoded = jsonDecode(rawJobs);
          if (decoded is List) {
            jobList = decoded.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
          } else if (decoded.toString().trim().isNotEmpty) {
            jobList = [decoded.toString()];
          }
        } catch (_) {
          // JSON 파싱 실패 시 쉼표로 구분된 문자열로 처리
          if (rawJobs.trim().isNotEmpty) {
            jobList = rawJobs.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          }
        }
      } else if (rawJobs is List) {
        // 이미 List인 경우
        jobList = rawJobs.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
      } else if (rawJobs.toString().trim().isNotEmpty) {
        jobList = [rawJobs.toString()];
      }
      
      // 빈 리스트인 경우
      if (jobList.isEmpty) return '-';
      
      // 텍스트와 쉼표만으로 구성된 문자열 반환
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
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color.fromARGB(40, 0, 0, 0),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const double imageHeight = 220; // 이미지 높이
              const double panelMaxHeight = 200; // 패널 최대 높이
              // 이미지 + 패널 높이 합산하여 Stack의 유한 높이 보장
              final double totalHeight = imageHeight + panelMaxHeight;
              return Stack(
          children: [
                  SizedBox(
                    width: double.infinity,
                    height: totalHeight, // 이미지 + 패널 영역 높이
                    child: images.isNotEmpty
                        ? WatermarkedNetworkImage(
                            imageUrl: images[0],
                            fit: BoxFit.cover,
                            errorWidget: Container(
                              color: Colors.grey[800],
                              alignment: Alignment.center,
                              child: Image.asset(
                                'assets/icon_img/match/no_img_corp.png',
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(Icons.image_not_supported,
                                      color: Colors.grey[400]);
                                },
                              ),
                            ),
                          )
                        : Container(
                            color: Colors.grey[800],
                            alignment: Alignment.center,
                            child: Image.asset(
                              'assets/icon_img/match/no_img_corp.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return Icon(Icons.image_not_supported,
                                    color: Colors.grey[400]);
                              },
                            ),
                          ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: imageHeight, // 이미지 하단부터 시작
                    child: SizedBox(
                      height: panelMaxHeight,
                      width: double.infinity,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          children: [
                            // 블러 레이어 (글래스와 동일 크기)
                            Positioned.fill(
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                                child: Container(
                                  color: Colors.white.withOpacity(0.08),
                                ),
                              ),
                            ),
                            // 글래스 패널
                            Positioned.fill(
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.35),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.grey.shade700,
                                      width: 1.2,
                                    ),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Colors.white.withOpacity(0.35),
                                        Colors.white.withOpacity(0.18),
                                        Colors.white.withOpacity(0.35),
                                      ],
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              nameText,
                                              style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                              textAlign: TextAlign.left,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            scaleText,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        addrText,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Colors.white,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 10),
                                      const Text(
                                        '#채용 정보',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            '[직군] ',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              jobText,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                color: Colors.white,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            '[급여] ',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              salaryText,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                color: Colors.white,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            '[형태] ',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              contractText,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                color: Colors.white,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ],
              );
            },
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
