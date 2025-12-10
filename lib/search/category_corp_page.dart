//유저 로그인 > 회사 노출

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';
import '../components/big_ads2.dart';
import '../components/ads_company_search.dart';
import '../components/watermarked_image.dart';
import '../my_profile/corp/profile_corp.dart';
import 'nearmap.dart';
import '../components/bottom_nv.dart';
import '../components/popup/popup_select_job_search.dart';
import 'package:shared_preferences/shared_preferences.dart'; // corpId 저장소
import '../maching_card/corp/match_card_user.dart';
import '../components/popup/popup_sort.dart';
import '../components/popup/popup_single_filter.dart';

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

class _CategoryCorpPageState extends State<CategoryCorpPage>
    with SingleTickerProviderStateMixin {
  TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _companyList = [];
  // _selectedFilters: 드롭다운 및 간단한 칩에서 선택한 필터 조건을 저장 (예: {"지역": "서울", "업종": "요식업"})
  Map<String, dynamic> _selectedFilters = {};
  String _jobCategory = ''; // 대분류
  String _jobSubCategory = ''; // 중분류
  String _jobItem = ''; // 소분류(leaf)
  String? _userId;
  // 최초 진입 시에는 검색 전 상태
  bool _hasSearched = false;
  // 무한 스크롤 관련
  int _displayedCount = 5; // 현재 표시된 회사 수
  bool _isLoading = false; // 로딩 상태
  final ScrollController _scrollController = ScrollController();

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

  // + 라벨 → PopupSort 섹션 키 매핑
  String? _labelToSection(String label) {
    switch (label) {
      case '직종':
        return 'job';
      case '지역':
        return 'city';
      case '경력':
        return 'usercareer';
      case '급여':
        return 'workinput1';
      case '근무형태':
        return 'workType';
      case '복지':
        return 'workinput2'; // 복지 + 휴무일 포함
      case '규모':
        return 'corpinfo'; // 인원수 기반
      default:
        return null;
    }
  }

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
    
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      // 최하단 근처에 도달하면 다음 항목 로드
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
    
    // 0.5초 후 다음 5개 표시 (로딩 UI 표시를 위한 딜레이)
    Future.delayed(Duration(milliseconds: 500), () {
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

  Future<void> _fetchCompanies() async {
    try {
      final response =
          await http.get(Uri.parse('https://api.itlab.io.kr/allcorp'));

      if (!mounted) return; // ⬅️ 추가! 페이지가 살아있을 때만 진행

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final List<dynamic> data = jsonResponse['data'];
        setState(() {
          _companyList = data.cast<Map<String, dynamic>>();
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
    final filtered = _getFilteredCompanyList();
    final displayedList = filtered.take(_displayedCount).toList();
    final hasMore = _displayedCount < filtered.length;

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverToBoxAdapter(child: _buildSortChips()),
        SliverToBoxAdapter(child: SizedBox(height: 10)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: const AdComponentSearch(corpId: '', userId: ''),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 10)),
        // 회사 목록
        if (displayedList.isNotEmpty)
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => _buildCompanyCard(displayedList[index], index),
              childCount: displayedList.length,
            ),
          ),
        // 로딩 UI (더 불러올 항목이 있을 때만 표시)
        if (_isLoading && hasMore)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: SizedBox(
                  width: 100,
                  height: 100,
                  child: Lottie.asset(
                    'assets/lottie/loading_ui.json',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        // 검색 전 상태 안내 (필터가 없고 회사 목록이 비어있을 때)
        if (!_hasSearched && _companyList.isEmpty && _selectedFilterCount == 0)
          SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 100,
                    height: 100,
                    child: Lottie.asset(
                      'assets/lottie/loading_ui.json',
                      fit: BoxFit.contain,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    '회사 목록을 불러오는 중...',
                    style: TextStyle(
                        color: Colors.black54,
                        fontSize: 16,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: 10)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
            child: AdSlider2(horizontalPadding: 10),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 20)),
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

  // 선택된 필터 개수 계산
  int get _selectedFilterCount {
    int count = 0;
    _selectedFilters.forEach((key, value) {
      if (key != 'keyword' && value != null) {
        if (value is List) {
          if (value.isNotEmpty) count++;
        } else if (value.toString().isNotEmpty) {
          count++;
        }
      }
    });
    return count;
  }

  Widget _buildSortChips() {
    // 필터가 선택되면 '전체' 칩을 숨김
    final bool hasSelectedFilters = _selectedFilterCount > 0;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          // 필터 아이콘 (가장 좌측, 전체 칩이 있던 위치)
          if (hasSelectedFilters)
            Container(
              margin: EdgeInsets.only(right: 8),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ActionChip(
                    avatar: Icon(
                      Icons.filter_list,
                      color: Color(0xFFEAB349),
                      size: 20,
                    ),
                    label: Text(
                      '필터',
                      style: TextStyle(
                        color: Color(0xFFEAB349),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: Color(0xFFEAB349).withOpacity(0.1),
                    side: BorderSide(
                      color: Color(0xFFEAB349),
                      width: 1,
                    ),
                    onPressed: () {
                      // 필터 아이콘 클릭 시 전체 필터 팝업 열기
                      _showAllFiltersPopup();
                    },
                  ),
                  // 필터 개수 배지
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      child: Center(
                        child: Text(
                          '$_selectedFilterCount',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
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
                  // 전체(초기화) 칩은 필터가 없을 때만 표시
                  if (!hasSelectedFilters)
                    _buildDropdownChip('전체'),
                  _buildDropdownChip('직종'),
                  _buildDropdownChip('지역'),
                  _buildDropdownChip('경력'),
                  _buildDropdownChip('급여'),
                  _buildDropdownChip('근무형태'),
                  _buildDropdownChip('복지'),
                  _buildDropdownChip('규모'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 전체 필터 팝업 표시
  void _showAllFiltersPopup() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopupSort(
        initialSection: null, // 첫 탭 지정 없음
      ),
    );

    if (result == null || !mounted) return;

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
      case '경력':
        return _selectedFilters.containsKey('경력') || _selectedFilters.containsKey('career');
      case '급여':
        return _selectedFilters.containsKey('급여') || _selectedFilters.containsKey('salary');
      case '근무형태':
        return _selectedFilters.containsKey('근무형태') || _selectedFilters.containsKey('workType');
      case '복지':
        return _selectedFilters.containsKey('복지') || _selectedFilters.containsKey('benefits') || 
               _selectedFilters.containsKey('휴무일') || _selectedFilters.containsKey('holiday');
      case '규모':
        return _selectedFilters.containsKey('규모') || _selectedFilters.containsKey('employee');
      default:
        return false;
    }
  }

  Widget _buildDropdownChip(String label) {
    final bool isSelected = _isFilterSelected(label);
    
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.black : Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      backgroundColor: isSelected 
          ? Color(0xFFEAB349) // 노란색
          : Color.fromARGB(255, 234, 179, 73),
      side: BorderSide.none, // ✅ 테두리 제거
      onPressed: () async {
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
      },
    );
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

    String rawWorkPeriod = company["workPeriod"] ?? '';
    List<String> workperiodList = [];
    if (rawWorkPeriod.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(rawWorkPeriod);
        workperiodList = decoded.map((e) => e.toString()).toList();
      } catch (e) {
        workperiodList = [rawWorkPeriod];
      }
    }
    final String workperiodText = workperiodList.join(", ");
    final natCode = company["nationality"] ?? 4;
    final natText = switch (natCode) {
      0 => "한국인",
      1 => "중국인",
      2 => "일본인",
      3 => "미국인",
      4 => "이외 국가",
      _ => "미설정",
    };
    final List<String> images = (company['corp_images'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    int index = _companyList.indexOf(company); // ✅ currentIndex 지정용
    final newItem = Map<String, dynamic>.from(company);
    newItem['corpId'] = company['corpId']; // ✅ 키 이름 맞춰줌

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
        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(0),
          boxShadow: const [
            BoxShadow(
              color: Color.fromARGB(60, 0, 0, 0),
              blurRadius: 15,
              offset: Offset(0, 0),
            ),
          ],
        ),
        child: Column(
          children: [
            // 🔽 상단 이미지 영역
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 왼쪽 큰 이미지
                Expanded(
                  flex: 2,
                  child: Container(
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      color: Colors.grey[300],
                    ),
                    child: images.length > 0
                        ? WatermarkedNetworkImage(
                            imageUrl: images[0],
                            fit: BoxFit.cover,
                            errorWidget: Center(
                              child: Icon(Icons.image_not_supported,
                                  color: Colors.grey[600]),
                            ),
                          )
                        : Center(
                            child: Icon(Icons.image_not_supported,
                                color: Colors.grey[600]),
                          ),
                  ),
                ),
                const SizedBox(width: 8),
                // 오른쪽 작은 이미지 2개
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      Container(
                        height: 96,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          color: Colors.grey[300],
                        ),
                        child: images.length > 1
                            ? WatermarkedNetworkImage(
                                imageUrl: images[1],
                                fit: BoxFit.cover,
                                errorWidget: Center(
                                  child: Icon(Icons.image_not_supported,
                                      size: 24, color: Colors.grey[600]),
                                ),
                              )
                            : Center(
                                child: Icon(Icons.image_not_supported,
                                    size: 24, color: Colors.grey[600]),
                              ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 96,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          color: Colors.grey[300],
                        ),
                        child: images.length > 2
                            ? WatermarkedNetworkImage(
                                imageUrl: images[2],
                                fit: BoxFit.cover,
                                errorWidget: Center(
                                  child: Icon(Icons.image_not_supported,
                                      size: 24, color: Colors.grey[600]),
                                ),
                              )
                            : Center(
                                child: Icon(Icons.image_not_supported,
                                    size: 24, color: Colors.grey[600]),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    company["corpName"] ?? "회사명 없음",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black),
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.score_outlined, color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Text(company["workerAge"] ?? "나이 없음",
                          style: TextStyle(color: Colors.black)),
                      SizedBox(width: 10),
                      Icon(Icons.location_on, color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Text(company["corpAdrees"] ?? "지역 없음",
                          style: TextStyle(color: Colors.black)),
                      SizedBox(width: 10),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.category, color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          company["category"] ?? "카테고리 없음",
                          style: TextStyle(color: Colors.black),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.not_started_outlined,
                          color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          "근무형태: $worktypeText",
                          style: TextStyle(color: Colors.black),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.date_range_outlined,
                          color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          "근무기간: $workperiodText",
                          style: TextStyle(color: Colors.black),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  if ((company['badge'] ?? '').isNotEmpty) ...[
                    SizedBox(height: 8),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        company['badge'],
                        style: TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontFamily: 'NotoSansKR'),
                      ),
                    ),
                  ],
                  SizedBox(height: 12),
                ],
              ),
            ),
          ],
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
