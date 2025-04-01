import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/ads_company.dart';

class CategoryCorpPage extends StatefulWidget {
  @override
  _CategoryCorpPageState createState() => _CategoryCorpPageState();
}

class _CategoryCorpPageState extends State<CategoryCorpPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _companyList = [];
  // _selectedFilters: 드롭다운 및 간단한 칩에서 선택한 필터 조건을 저장 (예: {"지역": "서울", "업종": "요식업"})
  Map<String, String> _selectedFilters = {};

  final List<String> categories = ['추천', '요식업', '스포츠', '딜리버리', '건축업'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: categories.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _fetchCompanies();
      });
    });
    _fetchCompanies(); // 초기 데이터 불러오기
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
      backgroundColor: Colors.white,
      body: Column(
        children: [
          SizedBox(height: 30),
          TopNavigationBarNomalForm(title: '검색'),
          _buildSortChips(),
          SizedBox(height: 10),
          AdComponent(),
          SizedBox(height: 10),
          Expanded(child: _buildCompanyList()),
        ],
      ),
    );
  }

  Widget _buildSortChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Wrap(
          spacing: 8,
          children: [
            _buildSimpleChip('기본순'),
            _buildSimpleChip('점수순'),
            _buildDropdownChip(
                '업종', ['A', 'B', '테스트', '테스트', '테스트', '테스트', '테스트', '테스트']),
            _buildDropdownChip('거리순',
                ['1km', '3km', '5km', '10km', '15km', '20km', '25km', '30km']),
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
          setState(() {
            // 단순 칩의 경우, 해당 조건을 토글합니다.
            if (isSelected) {
              _selectedFilters.remove(label);
            } else {
              _selectedFilters[label] = label;
            }
          });
        },
        child: Container(
          constraints: BoxConstraints(minWidth: 80),
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.purple,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(color: Colors.white),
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
            // 드롭다운 선택 시 해당 필터 업데이트하고, 리스트를 다시 렌더링합니다.
            _selectedFilters[label] = selectedValue;
          });
        },
        itemBuilder: (BuildContext context) {
          return options.map((option) {
            return PopupMenuItem<String>(
              value: option,
              child: Text(
                "$label: $option",
                style: TextStyle(color: Colors.white),
              ),
            );
          }).toList();
        },
        color: Colors.purple,
        offset: Offset(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Container(
          constraints: BoxConstraints(minWidth: 80),
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.purple,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            selectedText,
            style: TextStyle(color: Colors.white),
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
          case '지역':
            if (company["corpAdrees"] != filterValue) matches = false;
            break;
          case '업종':
            if (company["category"] != filterValue) matches = false;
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

          // 필요에 따라 다른 필터 조건을 추가할 수 있음.
          default:
            break;
        }
      });
      return matches;
    }).toList();

    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: filteredCompanies.length,
      itemBuilder: (context, index) {
        final company = filteredCompanies[index];
        return _buildCompanyCard(company);
      },
    );
  }

  /// 회사 카드 UI (회사이름, 지역, 카테고리, 그리고 이미지 추가)
  Widget _buildCompanyCard(Map<String, dynamic> company) {
    // gender_no_pref: 0=남자, 1=여자, 2=상관없음
    final int genderValue = company["genderNoPref"] ?? 2;
    String genderText;
    switch (genderValue) {
      case 0:
        genderText = "남자";
        break;
      case 1:
        genderText = "여자";
        break;
      default:
        genderText = "상관없음";
    }

    final int careerValue = company["careerNoPref"] ?? 2;
    String careerText;
    switch (careerValue) {
      case 0:
        careerText = "신입";
        break;
      case 1:
        careerText = "경력";
        break;
      default:
        careerText = "상관없음";
    }

    final int nationalValue = company["nationalityNoPref"] ?? 2;
    String nationalText;
    switch (careerValue) {
      case 0:
        nationalText = "국내";
        break;
      case 1:
        nationalText = "국외";
        break;
      default:
        nationalText = "상관없음";
    }

    //워크 타입
    final List<dynamic> worktypeList = company["corpWorkTypes"] ?? [];
    final String worktypeText =
        worktypeList.map((e) => e.toString()).join(", ");

    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔹 이미지 섹션
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            child: SizedBox(
              height: 180,
              child: PageView(
                children: [
                  // 서버에서 받아온 presigned URL을 사용 (corp_image)
                  Image.network(
                    company["corp_image"] ??
                        'https://via.placeholder.com/600x300',
                    fit: BoxFit.cover,
                  ),
                  Image.network(
                    'https://picsum.photos/seed/extra1/600/300',
                    fit: BoxFit.cover,
                  ),
                  Image.network(
                    'https://picsum.photos/seed/extra2/600/300',
                    fit: BoxFit.cover,
                  ),
                ],
              ),
            ),
          ),

          // 🔹 회사 정보 카드 영역
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 회사이름
                Text(
                  company["corpName"] ?? "회사명 없음",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 6),

                // 지역 + 카테고리
                Row(
                  children: [
                    Icon(Icons.location_on, color: Colors.blue, size: 16),
                    SizedBox(width: 4),
                    Text(
                      company["corpAdrees"] ?? "지역 없음",
                      style: TextStyle(color: Colors.black),
                    ),
                    SizedBox(width: 10),
                    Icon(Icons.category, color: Colors.blue, size: 16),
                    SizedBox(width: 4),
                    Text(
                      company["category"] ?? "카테고리 없음",
                      style: TextStyle(color: Colors.black),
                    ),
                  ],
                ),
                SizedBox(height: 8),

                // 성별 및 경력 정보를 한 줄에 표시
                Row(
                  children: [
                    Icon(Icons.person, color: Colors.blue, size: 16),
                    SizedBox(width: 4),
                    Text(
                      "성별: $genderText",
                      style: TextStyle(color: Colors.black),
                    ),
                    SizedBox(width: 10),
                    Icon(Icons.work, color: Colors.blue, size: 16),
                    SizedBox(width: 4),
                    Text(
                      "경력: $careerText",
                      style: TextStyle(color: Colors.black),
                    ),
                    SizedBox(width: 10),
                    Icon(Icons.local_airport_outlined,
                        color: Colors.blue, size: 16),
                    SizedBox(width: 4),
                    Text(
                      "국적: $nationalText",
                      style: TextStyle(color: Colors.black),
                    ),
                    SizedBox(width: 10),
                  ],
                ),
                SizedBox(height: 8),

                Row(
                  children: [
                    Icon(Icons.person, color: Colors.blue, size: 16),
                    SizedBox(width: 4),
                    Text(
                      "형태: $worktypeText",
                      style: TextStyle(color: Colors.black),
                    ),
                  ],
                ),
                SizedBox(height: 8),

                // 기타 badge 처리 (널 체크 후 노출)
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
          )
        ],
      ),
    );
  }
}
