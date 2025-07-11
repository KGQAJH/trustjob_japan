//유저 로그인 > 회사 노출

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_navigation_bar_nomal_form_search.dart';
import 'components/search_card.dart';
import 'profile_corp.dart';
import 'nearmap.dart';
import 'components/bottom_nv.dart';
import 'info_page_corp.dart';
import 'popup/popup_select_job_search.dart';
import 'package:shared_preferences/shared_preferences.dart'; // corpId 저장소
import 'match_card_user.dart';
import 'popup/popup_sort.dart';

class CategoryCorpPage extends StatefulWidget {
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

  // + 라벨 → PopupSort 섹션 키 매핑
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

      default:
        return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchCompanies(); // 초기 데이터 불러오기
    _loadUserId(); // ✅ userId 로드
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
          await http.get(Uri.parse('http://15.165.253.125:3000/allcorp'));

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
    return Scaffold(
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '검색',
        currentUserType: 'user',
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          SizedBox(height: 30),
          TopNavigationBarNomalForm(
            title: '검색',
            onSearchChanged: (value) => _handleSearch(value),
            onSearchSubmitted: (value) => _handleSearch(value),
          ),
          _buildSortChips(),
          SizedBox(height: 10),
          BigAdsCarousel(),
          SizedBox(height: 10),
          Expanded(child: _buildCompanyList()),
        ],
      ),
    );
  }

  void _handleSearch(String keyword) {
    setState(() {
      keyword = keyword.trim();
      if (keyword.isEmpty) {
        _selectedFilters.remove('keyword'); // 공백이면 필터 제거
      } else {
        _selectedFilters['keyword'] = keyword; // 영문 키로 통일
      }
    });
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
            _buildDropdownChip('지역'), // + 파라미터 1개로 단순화
            _buildDropdownChip('나이'),
            _buildDropdownChip('성별'),
            _buildDropdownChip('경력'),
            _buildDropdownChip('국적'),
            _buildDropdownChip('근무형태'),
            _buildDropdownChip('최소근무'),
            _buildDropdownChip('출근날짜'),
            _buildDropdownChip('출근날짜'),
            _buildDropdownChip('경험'),
            _buildDropdownChip('성격'),
            _buildDropdownChip('성격유형검사'),
            _buildDropdownChip('급여'),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownChip(String label) {
    return ActionChip(
      label: Text(label),
      onPressed: () async {
        /* ───────────── 초기화 전용 처리 ───────────── */
        if (label == '초기화') {
          setState(() => _selectedFilters.clear()); // 모든 필터 해제
          _fetchCompanies(); // 리스트 새로고침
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
              case 'gender':
                _selectedFilters['성별'] = value;
                break;
              case 'career':
                _selectedFilters['경력'] = value;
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
            }
          });
        });

        // 4) 필터 적용 후 리스트를 다시 불러옴
        _fetchCompanies();
      },
    );
  }

  /// 회사 목록 출력: 선택된 필터 조건에 따라 _companyList를 필터링합니다.
  Widget _buildCompanyList() {
    final List<Map<String, dynamic>> filtered = _companyList.where((corp) {
      bool matches = true;

      // 1) 단일·다중 값 모두 처리할 수 있게 변환
      _selectedFilters.forEach((key, rawVal) {
        // → List<String> 으로 통일
        final List<String> values = rawVal is List
            ? List<String>.from(rawVal.map((e) => e.toString()))
            : [rawVal.toString()];

        switch (key) {
          /* ----------  검색어  ---------- */
          case 'keyword': // (예) {'keyword':'홍길동'}
            final name = (corp['name'] ?? '').toString().toLowerCase();
            if (!values.any((v) => name.contains(v.toLowerCase())))
              matches = false;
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
            final List<String> corpJobs = (corp['jobs'] is String)
                ? List<String>.from(jsonDecode(corp['jobs']))
                : List<String>.from(corp['jobs'] ?? []);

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

          /* ----------  경력  ---------- */
          case 'career':
          case '경력':
            final int careerVal = corp['careerNoPref'] ?? 2; // 0:신입 1:경력 2:무관
            if ((values.contains('신입') && careerVal != 0) ||
                (values.contains('경력') && careerVal != 1) ||
                (values.contains('무관') && careerVal != 2)) {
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

    // 실제 UI는 아래 리스트를 사용
    return ListView.builder(
      itemCount: filtered.length,
      itemBuilder: (_, i) => _buildCompanyCard(filtered[i]),
    );
  }

  Widget _buildCompanyCard(Map<String, dynamic> company) {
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
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade200,
              blurRadius: 6,
              spreadRadius: 1,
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
                      image: DecorationImage(
                        image: NetworkImage(
                          images.length > 0
                              ? images[0]
                              : 'https://via.placeholder.com/400',
                        ),
                        fit: BoxFit.cover,
                      ),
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
                          image: DecorationImage(
                            image: NetworkImage(
                              images.length > 1
                                  ? images[1]
                                  : 'https://via.placeholder.com/400',
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 96,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          image: DecorationImage(
                            image: NetworkImage(
                              images.length > 2
                                  ? images[2]
                                  : 'https://via.placeholder.com/400',
                            ),
                            fit: BoxFit.cover,
                          ),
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
                      Text(company["category"] ?? "카테고리 없음",
                          style: TextStyle(color: Colors.black)),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.not_started_outlined,
                          color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Text("근무형태: $worktypeText",
                          style: TextStyle(color: Colors.black)),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.date_range_outlined,
                          color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Text("근무기간: $workperiodText",
                          style: TextStyle(color: Colors.black)),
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
                        style: TextStyle(color: Colors.red, fontSize: 12),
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
