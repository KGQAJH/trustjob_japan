import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_navigation_bar_nomal_form_search.dart';
import 'components/ads_company.dart';
import 'profile_corp.dart';
import 'nearmap.dart';
import 'components/bottom_navigation_bar.dart';
import 'info_page_corp.dart';
import 'popup/popup_select_job_search.dart';
import 'package:shared_preferences/shared_preferences.dart'; // corpId 저장소
import 'match_card_user.dart';

class CategoryCorpPage extends StatefulWidget {
  @override
  _CategoryCorpPageState createState() => _CategoryCorpPageState();
}

class _CategoryCorpPageState extends State<CategoryCorpPage>
    with SingleTickerProviderStateMixin {
  TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _companyList = [];
  // _selectedFilters: 드롭다운 및 간단한 칩에서 선택한 필터 조건을 저장 (예: {"지역": "서울", "업종": "요식업"})
  Map<String, String> _selectedFilters = {};

  String _jobCategory = ''; // 대분류
  String _jobSubCategory = ''; // 중분류
  String _jobItem = ''; // 소분류(leaf)
  String? _userId;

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
          await http.get(Uri.parse('http://43.203.226.194:3000/allcorp'));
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
      print('회사 데이터 로딩 실패: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '검색',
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
          AdComponent(),
          SizedBox(height: 10),
          Expanded(child: _buildCompanyList()),
        ],
      ),
    );
  }

  void _handleSearch(String keyword) {
    setState(() {
      _selectedFilters['검색어'] = keyword;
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
            _buildSimpleChip('초기화'),
            _buildSimpleChip('내 주변'),
            GestureDetector(
              onTap: () async {
                final result = await showDialog<Map<String, String>>(
                  context: context,
                  builder: (_) => PopupSelectJobSearch(),
                );
                if (result != null) {
                  setState(() {
                    _jobCategory = result['category']!;
                    _jobSubCategory = result['sub']!;
                    _jobItem = result['item']!;
                  });
                }
              },
              child: Container(
                constraints: const BoxConstraints(minWidth: 80, maxWidth: 120),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.purple,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _jobItem.isNotEmpty
                      ? '업종: $_jobItem'
                      : _jobSubCategory.isNotEmpty
                          ? '업종: $_jobSubCategory'
                          : _jobCategory.isNotEmpty
                              ? '업종: $_jobCategory'
                              : '업종',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
            _buildDropdownChip('지역', [
              '서울',
              '경기',
              '인천',
              '강원',
              '대전',
              '세종',
              '충남',
              '충북',
              '부산',
              '울산',
              '경남',
              '경북',
              '대구',
              '광주',
              '전남',
              '전북',
              '제주도'
            ]),
            _buildDropdownChip(
                '나이', ['10대', '20대', '30대', '40대', '50대', '60대']),
            _buildDropdownChip('성별', ['남자', '여자', '상관없음']),
            _buildDropdownChip('경력', ['신입', '경력', '상관없음']),
            _buildDropdownChip('국적', ['내국인', '외국인', '상관없음']),
            _buildDropdownChip('근무형태', ['정규직', '계약직', '파견직', '알바', '인턴']),
            _buildDropdownChip(
                '최소근무', ['1개월', '2개월', '3개월', '4개월', '5개월', '6개월 이상']),
            _buildDropdownChip('출근날짜', ['오늘', '내일', '이번 주', '다음 주']),
          ],
        ),
      ),
    );
  }

  Widget _buildSimpleChip(String label) {
    final isSelected = _selectedFilters[label] == label;

    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: GestureDetector(
        onTap: () {
          if (label == '내 주변') {
            Navigator.pushNamed(context, '/nearmap');
          } else if (label == '초기화') {
            // 🔄 초기화: 필터 비우기
            setState(() {
              _selectedFilters.clear();
              _selectedFilters.remove('검색어');
              // 3) 계층형 업종 변수 초기화
              _jobCategory = '';
              _jobSubCategory = '';
              _jobItem = '';
            });
          } else {
            setState(() {
              if (isSelected) {
                _selectedFilters.remove(label);
              } else {
                if (isSelected)
                  _selectedFilters.remove(label);
                else
                  _selectedFilters[label] = label;
              }
            });
          }
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.purple,
            borderRadius: BorderRadius.circular(20),
          ),
          child: label == '초기화'
              ? const Icon(Icons.refresh,
                  color: Colors.white, size: 20) // ⬅ 아이콘만 표시
              : Text(
                  label,
                  style: const TextStyle(color: Colors.white),
                ),
        ),
      ),
    );
  }

  Widget _buildDropdownChip(String label, List<String> options) {
    final isSelected = _selectedFilters.containsKey(label);
    final selectedText =
        isSelected ? "$label: ${_selectedFilters[label]}" : label;

    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: PopupMenuButton<String>(
        onSelected: (String selectedValue) {
          setState(() {
            _selectedFilters[label] = selectedValue;
          });
        },
        itemBuilder: (BuildContext context) {
          return options.map((option) {
            return PopupMenuItem<String>(
              value: option,
              child: Text(
                "$label: $option",
                style: const TextStyle(color: Colors.white),
              ),
            );
          }).toList();
        },
        color: Colors.purple,
        offset: const Offset(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Container(
          // ✅ 버튼 폭을 SimpleChip과 맞춤
          constraints: const BoxConstraints(minWidth: 80, maxWidth: 120),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.purple,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            selectedText,
            overflow: TextOverflow.ellipsis, // ✅ 길어질 경우 말줄임표
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }

  /// 회사 목록 출력: 선택된 필터 조건에 따라 _companyList를 필터링합니다.
  Widget _buildCompanyList() {
    // 필터링: 예시로 "지역", "업종", "성별" 조건을 적용합니다.
    List<Map<String, dynamic>> filteredCompanies =
        _companyList.where((company) {
      bool matches = true;
      _selectedFilters.forEach((filterKey, filterValue) {
        switch (filterKey) {
          case '검색어':
            final corpName = company["corpName"] ?? "";
            if (!corpName.toLowerCase().contains(filterValue.toLowerCase())) {
              matches = false;
            }
            break;
          case '지역':
            final addr = (company["corpAdrees"] ?? '').toString();
            // 필터값이 주소에 포함되어 있지 않으면 제외
            if (!addr.contains(filterValue)) matches = false;
            break;
          case '업종':
            final List<dynamic> corpJobs = (company['corpJobs'] is String)
                ? jsonDecode(company['corpJobs'])
                : company['corpJobs'] ?? [];

            if (_jobItem.isNotEmpty) {
              if (!corpJobs.contains(_jobItem)) matches = false;
            } else if (_jobSubCategory.isNotEmpty) {
              // PopupSelectJob.categorizedItems 로 변경
              final items = PopupSelectJobSearch
                  .categorizedItems[_jobCategory]![_jobSubCategory]!;
              if (!corpJobs.any((job) => items.contains(job))) matches = false;
            } else if (_jobCategory.isNotEmpty) {
              final subMap =
                  PopupSelectJobSearch.categorizedItems[_jobCategory]!;
              final allItems = subMap.values.expand((l) => l).toList();
              if (!corpJobs.any((job) => allItems.contains(job)))
                matches = false;
            }
            break;
          case '성별':
            // DB의 gender_no_pref: 0 = 남자, 1 = 여자, 2 = 상관없음
            // 만약 gender_no_pref가 null이면 상관없음(2)으로 처리
            int genderValue = company["genderNoPref"] ?? 2;
            if (filterValue == '남자' && genderValue != 0)
              matches = false;
            else if (filterValue == '여자' && genderValue != 1)
              matches = false;
            else if (filterValue == '상관없음' && genderValue != 2) matches = false;
            break;
          case '경력':
            // DB의 gender_no_pref: 0 = 신입, 1 = 경력, 2 = 상관없음
            // 만약 gender_no_pref가 null이면 상관없음(2)으로 처리
            int careerValue = company["careerNoPref"] ?? 2;
            if (filterValue == '신입' && careerValue != 0)
              matches = false;
            else if (filterValue == '경력' && careerValue != 1)
              matches = false;
            else if (filterValue == '상관없음' && careerValue != 2) matches = false;
            break;
          case '국적':
            // DB의 gender_no_pref: 0 = 신입, 1 = 경력, 2 = 상관없음
            // 만약 gender_no_pref가 null이면 상관없음(2)으로 처리
            int nationalValue = company["nationalityNoPref"] ?? 2;
            if (filterValue == '국내' && nationalValue != 0)
              matches = false;
            else if (filterValue == '국외' && nationalValue != 1)
              matches = false;
            else if (filterValue == '상관없음' && nationalValue != 2)
              matches = false;
            break;
          case '근무형태':
            // DB에서 corpWorkTypes가 배열로 저장되어 있다고 가정 (예: ["정규직", "알바"])
            final List<dynamic> worktypeList = company["corpWorkTypes"] ?? [];
            final List<String> worktypeStrList =
                worktypeList.map((e) => e.toString()).toList();
            // 해당 필터 옵션이 리스트에 포함되어 있지 않으면 제외
            if (filterValue == '알바' && !worktypeList.contains('알바'))
              matches = false;
            else if (filterValue == '정규직' && !worktypeStrList.contains('정규직'))
              matches = false;
            else if (filterValue == '계약직' && !worktypeStrList.contains('계약직'))
              matches = false;
            else if (filterValue == '파견직' && !worktypeStrList.contains('파견직'))
              matches = false;
            else if (filterValue == '인턴' && !worktypeStrList.contains('인턴'))
              matches = false;
            break;
          case '최소근무':
            String rawWorkPeriod = company["workPeriod"] ?? '';
            List<String> workperiodList = [];

            if (rawWorkPeriod.isNotEmpty) {
              try {
                // 만약 JSON 형태라면 이 부분이 성공
                final List<dynamic> decoded = jsonDecode(rawWorkPeriod);
                workperiodList = decoded.map((e) => e.toString()).toList();
              } catch (e) {
                // JSON이 아닌 일반 문자열이면 그대로 리스트에 담는다
                workperiodList = [rawWorkPeriod];
              }
            }

            final String workperiodText = workperiodList.join(", ");
            // 해당 필터 옵션이 리스트에 포함되어 있지 않으면 제외
            if (filterValue == '1개월' && !rawWorkPeriod.contains('1개월'))
              matches = false;
            else if (filterValue == '2개월' && !rawWorkPeriod.contains('2개월'))
              matches = false;
            else if (filterValue == '3개월' && !rawWorkPeriod.contains('3개월'))
              matches = false;
            else if (filterValue == '4개월' && !rawWorkPeriod.contains('4개월'))
              matches = false;
            else if (filterValue == '5개월' && !rawWorkPeriod.contains('5개월'))
              matches = false;
            else if (filterValue == '6개월 이상' &&
                !rawWorkPeriod.contains('6개월 이상')) matches = false;
            break;

          case '나이':
            String rawWorkerAge = company["workerAge"] ?? '';
            List<String> workerageList = [];

            if (rawWorkerAge.isNotEmpty) {
              try {
                // 만약 JSON 형태라면 이 부분이 성공
                final List<dynamic> decoded = jsonDecode(rawWorkerAge);
                workerageList = decoded.map((e) => e.toString()).toList();
              } catch (e) {
                // JSON이 아닌 일반 문자열이면 그대로 리스트에 담는다
                workerageList = [rawWorkerAge];
              }
            }

            final String workerageText = workerageList.join(", ");
            // 해당 필터 옵션이 리스트에 포함되어 있지 않으면 제외
            if (filterValue == '10대' && !rawWorkerAge.contains('10대'))
              matches = false;
            else if (filterValue == '20대' && !rawWorkerAge.contains('20대'))
              matches = false;
            else if (filterValue == '30대' && !rawWorkerAge.contains('30대'))
              matches = false;
            else if (filterValue == '40대' && !rawWorkerAge.contains('40대'))
              matches = false;
            else if (filterValue == '50대' && !rawWorkerAge.contains('50대'))
              matches = false;
            else if (filterValue == '60대' && !rawWorkerAge.contains('60대'))
              matches = false;
            break;

          // 필요에 따라 다른 필터 조건을 추가할 수 있음.
          default:
            break;
        }
      });
      if (!matches) return false;

      // 2) 계층형 '업종' 필터 강제 적용
      if (_jobCategory.isNotEmpty) {
        final List<dynamic> corpJobs = (company['corpJobs'] is String)
            ? jsonDecode(company['corpJobs'])
            : company['corpJobs'] ?? [];

        // 2-1) 소분류(item) 선택
        if (_jobItem.isNotEmpty) {
          if (!corpJobs.contains(_jobItem)) return false;

          // 2-2) 중분류(sub) 선택
        } else if (_jobSubCategory.isNotEmpty) {
          final items = PopupSelectJobSearch
              .categorizedItems[_jobCategory]![_jobSubCategory]!;
          if (!corpJobs.any((job) => items.contains(job))) return false;

          // 2-3) 대분류(category)만 선택
        } else {
          final allItems = PopupSelectJobSearch
              .categorizedItems[_jobCategory]!.values
              .expand((l) => l)
              .toList();
          if (!corpJobs.any((job) => allItems.contains(job))) return false;
        }
      }

      return true;
    }).toList();

    // 3) 위에서 만든 filteredCompanies 를 사용
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: filteredCompanies.length,
      itemBuilder: (context, index) =>
          _buildCompanyCard(filteredCompanies[index]),
    );
  }

  Widget _buildCompanyCard(Map<String, dynamic> company) {
    final int genderValue = company["genderNoPref"] ?? 2;
    String genderText = switch (genderValue) {
      0 => "남자",
      1 => "여자",
      _ => "상관없음",
    };

    final int careerValue = company["careerNoPref"] ?? 2;
    String careerText = switch (careerValue) {
      0 => "신입",
      1 => "경력",
      _ => "상관없음",
    };

    final int nationalValue = company["nationalityNoPref"] ?? 2;
    String nationalText = switch (nationalValue) {
      0 => "국내",
      1 => "국외",
      _ => "상관없음",
    };

    final List<dynamic> worktypeList = company["corpWorkTypes"] ?? [];
    final String worktypeText =
        worktypeList.map((e) => e.toString()).join(", ");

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
    final List<String> images = (company['corp_images'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    int index = _companyList.indexOf(company); // ✅ currentIndex 지정용
    final newItem = Map<String, dynamic>.from(company);
    newItem['corpId'] = company['corp_id']; // ✅ 키 이름 맞춰줌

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
                      Icon(Icons.category, color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Text(company["category"] ?? "카테고리 없음",
                          style: TextStyle(color: Colors.black)),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.person, color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Text("성별: $genderText",
                          style: TextStyle(color: Colors.black)),
                      SizedBox(width: 10),
                      Icon(Icons.work, color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Text("경력: $careerText",
                          style: TextStyle(color: Colors.black)),
                      SizedBox(width: 10),
                      Icon(Icons.local_airport_outlined,
                          color: Colors.blue, size: 16),
                      SizedBox(width: 4),
                      Text("국적: $nationalText",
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
}
