//유저 로그인 > 회사 노출

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_svg/flutter_svg.dart';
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
      case '업종':
        return 'job';
      case '직원수':
        return 'corpinfo';
      case '연매출':
        return 'corpinfo';
      case '지역':
        return 'city';
      case '나이':
        return 'workcorpeminfo';
      case '성별':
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
      case '직책':
        return 'workinput2';
      case '업무환경':
        return 'workinput2';
      case '근무요일':
        return 'workinput2';
      case '근무시간':
        return 'workinput2';
      case '휴무일':
        return 'workinput2';
      case '복지':
        return 'workinput2';

      default:
        return null;
    }
  }

  @override
  void initState() {
    super.initState();
    //_fetchCompanies(); // 초기 데이터 불러오기
    _loadUserId(); // ✅ userId 로드

    // 초기 검색어가 있으면 검색 실행
    if (widget.initialSearchKeyword != null &&
        widget.initialSearchKeyword!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        handleSearch(widget.initialSearchKeyword!);
      });
    }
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
    // 검색 전: 빈 화면 + 안내 문구
    if (!_hasSearched) {
      return CustomScrollView(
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
          SliverFillRemaining(
            child: Center(
              child: Text(
                '검색을 진행해 주세요',
                style: TextStyle(
                    color: Colors.black54,
                    fontSize: 16,
                    fontWeight: FontWeight.w500),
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
        ],
      );
    }

    final filtered = _getFilteredCompanyList();

    return CustomScrollView(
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
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => _buildCompanyCard(filtered[index], index),
            childCount: filtered.length,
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
          _companyList = []; // 빈 화면 유지
        }
      } else {
        _selectedFilters['keyword'] = keyword; // 영문 키로 통일
        _hasSearched = true;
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

  Widget _buildSortChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Wrap(
          spacing: 8,
          children: [
            _buildDropdownChip('초기화'),
            _buildDropdownChip('업종'),
            _buildDropdownChip('직원수'),
            _buildDropdownChip('연매출'),
            _buildDropdownChip('지역'), // + 파라미터 1개로 단순화
            _buildDropdownChip('나이'),
            _buildDropdownChip('성별'),
            _buildDropdownChip('국적'),
            _buildDropdownChip('근무형태'),
            _buildDropdownChip('최소근무'),
            _buildDropdownChip('출근날짜'),
            _buildDropdownChip('출근날짜'),
            _buildDropdownChip('경험'),
            _buildDropdownChip('성격'),
            _buildDropdownChip('성격유형검사'),
            _buildDropdownChip('급여'),
            _buildDropdownChip('흡연'),
            _buildDropdownChip('음주'),
            _buildDropdownChip('종교'),
            _buildDropdownChip('특기'),
            _buildDropdownChip('직책'),
            _buildDropdownChip('업무환경'),
            _buildDropdownChip('근무요일'),
            _buildDropdownChip('근무시간'),
            _buildDropdownChip('휴무일'),
            _buildDropdownChip('복지'),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownChip(String label) {
    return ActionChip(
      label: Text(
        label,
        style: const TextStyle(color: Colors.white),
      ),
      backgroundColor: Color.fromARGB(255, 234, 179, 73),
      side: BorderSide.none, // ✅ 테두리 제거
      onPressed: () async {
        /* ───────────── 초기화 전용 처리 ───────────── */
        if (label == '초기화') {
          setState(() {
            _selectedFilters.clear(); // 모든 필터 해제
            _hasSearched = false; // 검색 전 상태
            _companyList = []; // 빈 화면 유지
          });
          // 초기화는 즉시 목록을 불러오지 않음
          return; // 팝업 열지 않고 종료
        }
        /* ───────────── 기본(필터) 처리 ───────────── */

        // 1) 팝업을 열고, 결과(Map<String,dynamic>)를 바로 받음
        final result = await showDialog<Map<String, dynamic>>(
          context: context,
          barrierDismissible: false,
          builder: (_) => PopupSort(
            initialSection: _labelToSection(label), // ← 첫 탭 지정
          ),
        );

        // 2) 사용자가 '닫기'만 눌렀거나, 이미 페이지가 dispose 된 경우
        if (result == null || !mounted) return;

        // 3) 영문 키 → 한글 라벨 매핑 후 필터 저장
        setState(() {
          result.forEach((key, value) {
            switch (key) {
              case 'workType':
                _selectedFilters['근무형태'] = value;
                break;
              case 'city':
                _selectedFilters['지역'] = value;
                break;
              case 'job':
                _selectedFilters['업종'] = value;
                break;
              case 'employee':
                _selectedFilters['직원수'] = value;
                break;
              case 'sales':
                _selectedFilters['연매출'] = value;
                break;
              case 'gender':
                _selectedFilters['성별'] = value;
                break;
              case 'nationality':
                _selectedFilters['국적'] = value;
                break;
              case 'minwork':
                _selectedFilters['최소근무'] = value;
                break;
              case 'age':
                _selectedFilters['나이'] = value;
                break;
              case 'jobExperience':
                _selectedFilters['경험'] = value;
                break;
              case 'appealStatus':
                _selectedFilters['성격'] = value;
                break;
              case 'mbti':
                _selectedFilters['성격유형검사'] = value;
                break;
              case 'salary':
                _selectedFilters['급여'] = value;
                break;
              case 'smoke':
                _selectedFilters['흡연'] = value;
                break;
              case 'drunk':
                _selectedFilters['음주'] = value;
                break;
              case 'religion':
                _selectedFilters['종교'] = value;
                break;
              case 'specialty':
                _selectedFilters['특기'] = value;
                break;

              case 'positions':
                _selectedFilters['직책'] = value;
                break;
              case 'locations':
                _selectedFilters['업무환경'] = value;
                break;
              case 'workday':
                _selectedFilters['근무요일'] = value;
                break;
              case 'worktime':
                _selectedFilters['근무시간'] = value;
                break;
              case 'holiday':
                _selectedFilters['휴무일'] = value;
                break;
              case 'benefits':
                _selectedFilters['복지'] = value;
                break;
            }
          });
        });
        // 사용자가 필터를 적용했으므로 검색 상태로 전환하고 목록 로드
        setState(() {
          _hasSearched = true;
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

          /* ----------  업종  ---------- */
          case 'job':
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

          /* ---------- 복지 ---------- */
          case 'benefits':
          case '복지':
            {
              final dynamic raw = corp['workbenefits'];
              List<String> benefit = [];

              if (raw is List) {
                benefit = raw.map((e) => e.toString()).toList();
              } else if (raw is String && raw.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(raw);
                  if (decoded is List) {
                    benefit = decoded.map((e) => e.toString()).toList();
                  } else {
                    benefit = raw.split(',').map((e) => e.trim()).toList();
                  }
                } catch (_) {
                  benefit = raw.split(',').map((e) => e.trim()).toList();
                }
              }

              print('[🔍 mbti 검사] values=$values / corp=$benefit');
              print(
                  '[❓ MBTI 매칭 여부] matched = ${values.any((v) => benefit.contains(v))}');

              // ❗ 중요: 값이 없거나 비교 실패 시 matches = false 처리
              if (benefit.isEmpty || !values.any((v) => benefit.contains(v))) {
                matches = false;
              }

              break;
            }

          /* ---------- 직원수 ---------- */
          case 'employee':
          case '직원수': // _selectedFilters 표시 라벨
            // DB·API에서 올 수 있는 모든 이름을 한 번에 처리
            final String emp = (corp['corpemployee'] ??
                    corp['employee'] ?? // ← DB 컬럼
                    '')
                .toString()

                // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
                .toLowerCase()
                .trim();

            // 값이 없거나, 선택된 급여 범주와 일치하지 않으면 제외
            if (emp.isEmpty ||
                !values.any(
                  (v) => emp.contains(v.toString().toLowerCase().trim()),
                )) {
              matches = false;
              print('[DEBUG] key=$key values=$values / corp=$emp');
            }
            break;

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
