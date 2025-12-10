import 'package:flutter/material.dart';
import 'popup_select_job.dart';
import 'popup_welfare_filter.dart';
import 'popup_scale_filter.dart';

/// 단일 필터 팝업 (해당 필터만 표시)
class PopupSingleFilter extends StatefulWidget {
  final String filterType; // '직종', '지역', '경력', '급여', '근무형태', '복지', '규모'
  final Map<String, dynamic>? initialValues; // 초기 선택 값

  const PopupSingleFilter({
    Key? key,
    required this.filterType,
    this.initialValues,
  }) : super(key: key);

  @override
  State<PopupSingleFilter> createState() => _PopupSingleFilterState();
}

class _PopupSingleFilterState extends State<PopupSingleFilter> {
  List<String> _selectedValues = [];

  @override
  void initState() {
    super.initState();
    _loadInitialValues();
  }

  void _loadInitialValues() {
    if (widget.initialValues != null) {
      // 필터 타입에 따라 키 매핑
      String? key;
      switch (widget.filterType) {
        case '직종':
          key = 'job';
          break;
        case '지역':
          key = 'city';
          break;
        case '경력':
          key = 'career';
          break;
        case '급여':
          key = 'salary';
          break;
        case '근무형태':
          key = 'workType';
          break;
        case '복지':
          key = 'benefits';
          break;
        case '규모':
          key = 'employee';
          break;
      }

      if (key != null) {
        final value = widget.initialValues![key] ?? widget.initialValues![widget.filterType];
        if (value != null) {
          if (value is List) {
            _selectedValues = List<String>.from(value);
          } else {
            _selectedValues = [value.toString()];
          }
        }
      }
    }
  }

  Map<String, dynamic> _buildResult() {
    final Map<String, dynamic> result = {};

    switch (widget.filterType) {
      case '직종':
        result['job'] = _selectedValues;
        break;
      case '지역':
        // 지역은 "서울특별시 강남구" 형식이므로 앞 2글자만 추출
        // 또는 이미 "서울" 형식일 수도 있음
        result['city'] = _selectedValues.map((c) {
          if (c.contains(' ')) {
            // "서울특별시 강남구" -> "서울"
            return c.split(' ')[0].substring(0, 2);
          } else if (c.length >= 2) {
            // "서울" -> "서울"
            return c.substring(0, 2);
          }
          return c;
        }).toList();
        break;
      case '경력':
        result['career'] = _selectedValues;
        break;
      case '급여':
        result['salary'] = _selectedValues;
        break;
      case '근무형태':
        result['workType'] = _selectedValues;
        break;
      case '복지':
        result['benefits'] = _selectedValues;
        break;
      case '규모':
        result['employee'] = _selectedValues;
        break;
    }

    return result;
  }

  void _applyFilters() {
    final filters = _buildResult();
    Navigator.pop(context, filters);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            // 헤더
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.filterType,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(),
            // 필터 내용
            Expanded(
              child: _buildFilterContent(),
            ),
            // 하단 버튼
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[300],
                        padding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text('취소'),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _applyFilters,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFEAB349),
                        padding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(
                        '적용',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterContent() {
    switch (widget.filterType) {
      case '지역':
        return _buildCityFilter();
      case '직종':
        return _buildJobFilter();
      case '경력':
        return _buildCareerFilter();
      case '급여':
        return _buildSalaryFilter();
      case '근무형태':
        return _buildWorkTypeFilter();
      case '복지':
        return _buildWelfareFilter();
      case '규모':
        return _buildScaleFilter();
      default:
        return Center(child: Text('지원하지 않는 필터입니다.'));
    }
  }

  // 지역 필터 (계층 구조)
  Widget _buildCityFilter() {
    // 지역 데이터 구조 (서울특별시 -> 강남구, 금천구 등)
    final Map<String, List<String>> cityData = {
      "서울특별시": [
        "강남구", "강동구", "강북구", "강서구", "관악구", "광진구", "구로구", "금천구",
        "노원구", "도봉구", "동대문구", "동작구", "마포구", "서대문구", "서초구",
        "성동구", "성북구", "송파구", "양천구", "영등포구", "용산구", "은평구",
        "종로구", "중구", "중랑구"
      ],
      "경기도": [
        "가평군", "고양시 덕양구", "고양시 일산동구", "고양시 일산서구", "과천시",
        "광명시", "광주시", "구리시", "군포시", "김포시", "남양주시", "동두천시",
        "부천시", "성남시 분당구", "성남시 수정구", "성남시 중원구", "수원시 영통구",
        "수원시 장안구", "수원시 팔달구", "시흥시", "안산시 단원구", "안산시 상록구",
        "안성시", "안양시 동안구", "안양시 만안구", "양주시", "양평군", "여주시",
        "연천군", "오산시", "용인시 기흥구", "용인시 수지구", "용인시 처인구",
        "의왕시", "의정부시", "이천시", "파주시", "평택시", "포천시", "하남시", "화성시"
      ],
      "인천광역시": [
        "강화군", "계양구", "남동구", "동구", "미추홀구", "부평구", "서구", "연수구",
        "옹진군", "중구"
      ],
      "강원도": [
        "강릉시", "고성군", "동해시", "삼척시", "속초시", "양구군", "양양군", "영월군",
        "원주시", "인제군", "정선군", "철원군", "춘천시", "태백시", "평창군", "홍천군",
        "화천군", "횡성군"
      ],
      "대전광역시": ["대덕구", "동구", "서구", "유성구", "중구"],
      "세종특별자치시": ["세종시"],
      "충청남도": [
        "계롱시", "공주시", "금산군", "논산시", "당진시", "보령시", "부여군", "서산시",
        "서천군", "아산시", "예산군", "천안시 동남구", "천안시 서북구", "청양군", "태안군", "홍성군"
      ],
      "충청북도": [
        "괴산군", "단양군", "보은군", "영동군", "옥천군", "음성군", "제천시", "증평군",
        "청주시 상당구", "청주시 서원구", "청주시 청권구", "청주시 흥덕구", "충주시"
      ],
      "부산광역시": [
        "강서구", "금정구", "기장군", "남구", "동구", "동래구", "부산진구", "북구",
        "사상구", "사하구", "서구", "수영구", "연제구", "영도구", "중구", "해운대구"
      ],
      "울산광역시": ["남구", "동구", "북구", "울주군", "중구"],
      "경상남도": [
        "거제시", "거창군", "고성군", "김해시", "남해군", "밀양시", "사천시", "산청군",
        "양산시", "의령군", "진주시", "창녕군", "창원시 마산합포구", "창원시 마산회원구",
        "창원시 성산구", "창원시 의창구", "창원시 진해구", "통영시", "하동군", "함안군",
        "함양군", "합천군"
      ],
      "경상북도": [
        "경산시", "경주시", "공령군", "구미시", "김천시", "문경시", "봉화군", "상주시",
        "성주군", "안동시", "영덕군", "영양군", "영주시", "영천시", "예천군", "울릉군",
        "울진군", "의성군", "청도군", "청송군", "칠곡군", "포항시 남구", "포항시 북구"
      ],
      "대구광역시": ["군위군", "남구", "달서구", "달성군", "동구", "북구", "서구", "수성구", "중구"],
      "광주광역시": ["광산구", "남구", "동구", "북구", "서구"],
      "전라남도": [
        "강진군", "고흥군", "곡성군", "광양시", "구례군", "나주시", "담양군", "목포시",
        "무안군", "보성군", "순천시", "신안군", "여수시", "영광군", "영암군", "완도군",
        "장성군", "장흥군", "진도군", "함평군", "해남군", "화순군"
      ],
      "전라북도": [
        "고창군", "군산시", "김제시", "남원시", "무주군", "부안군", "순창군", "완주군",
        "익산시", "임실군", "장수군", "전주시 덕진구", "전주시 완산구", "정읍시", "진안군"
      ],
      "제주특별자치도": ["서귀포시", "제주시"],
    };

    final categories = cityData.keys.toList();
    final Map<String, bool> expandedCategories = {};

    return StatefulBuilder(
      builder: (context, setStateLocal) {
        // 각 항목과 그 하위 항목을 함께 묶어서 배치
        return SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.start,
            children: categories.map((category) {
              final isExpanded = expandedCategories[category] ?? false;
              final subItems = cityData[category] ?? [];

              return IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  // 상위 항목
                  GestureDetector(
                    onTap: () {
                      setStateLocal(() {
                        // 다른 항목들을 모두 닫기
                        expandedCategories.forEach((key, value) {
                          if (key != category) {
                            expandedCategories[key] = false;
                          }
                        });
                        // 현재 항목 토글
                        expandedCategories[category] = !isExpanded;
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: isExpanded ? Color(0xFFEAB349) : Colors.grey[300]!,
                          width: isExpanded ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        category,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: isExpanded ? Color(0xFFEAB349) : Colors.black,
                        ),
                      ),
                    ),
                  ),
                  // 하위 항목 (회색 배경) - 바로 아래 표시
                  ClipRect(
                    child: AnimatedAlign(
                      duration: Duration(milliseconds: 200),
                      alignment: Alignment.topCenter,
                      heightFactor: isExpanded ? 1.0 : 0.0,
                      child: Container(
                        margin: EdgeInsets.only(top: 8),
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: subItems.map((subItem) {
                            final isSelected = _selectedValues.contains(subItem);
                            return GestureDetector(
                              onTap: () {
                                setStateLocal(() {
                                  if (isSelected) {
                                    _selectedValues.remove(subItem);
                                  } else {
                                    // 두 개 선택 가능
                                    if (_selectedValues.length < 2) {
                                      _selectedValues.add(subItem);
                                    }
                                  }
                                });
                                setState(() {});
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected ? Color(0xFFEAB349) : Colors.white,
                                  border: Border.all(
                                    color: isSelected ? Color(0xFFEAB349) : Colors.grey[300]!,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  subItem,
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : Colors.black,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  // 직종 필터 (계층 구조)
  Widget _buildJobFilter() {
    final jobData = PopupSelectJob.categorizedItems;
    final categories = jobData.keys.toList();
    final Map<String, bool> expandedCategories = {};
    final Map<String, bool> expandedSubCategories = {};

    return StatefulBuilder(
      builder: (context, setStateLocal) {
        // 각 항목과 그 하위 항목을 함께 묶어서 배치
        return SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.start,
            children: categories.map((category) {
              final isExpanded = expandedCategories[category] ?? false;
              final subCategories = jobData[category] ?? {};

              return IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  // 상위 항목
                  GestureDetector(
                    onTap: () {
                      setStateLocal(() {
                        // 다른 항목들을 모두 닫기
                        expandedCategories.forEach((key, value) {
                          if (key != category) {
                            expandedCategories[key] = false;
                          }
                        });
                        // 현재 항목 토글
                        expandedCategories[category] = !isExpanded;
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: isExpanded ? Color(0xFFEAB349) : Colors.grey[300]!,
                          width: isExpanded ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        category,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: isExpanded ? Color(0xFFEAB349) : Colors.black,
                        ),
                      ),
                    ),
                  ),
                  // 하위 항목 (회색 배경) - 바로 아래 표시
                  ClipRect(
                    child: AnimatedAlign(
                      duration: Duration(milliseconds: 200),
                      alignment: Alignment.topCenter,
                      heightFactor: isExpanded ? 1.0 : 0.0,
                      child: Container(
                        margin: EdgeInsets.only(top: 8),
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 중분류들을 Wrap으로 배치
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: subCategories.entries.map((subEntry) {
                                final subCategory = subEntry.key;
                                final isSubExpanded = expandedSubCategories[subCategory] ?? false;

                                return GestureDetector(
                                  onTap: () {
                                    setStateLocal(() {
                                      // 다른 중분류들을 모두 닫기
                                      expandedSubCategories.forEach((key, value) {
                                        if (key != subCategory) {
                                          expandedSubCategories[key] = false;
                                        }
                                      });
                                      // 현재 중분류 토글
                                      expandedSubCategories[subCategory] = !isSubExpanded;
                                    });
                                  },
                                  child: Container(
                                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(
                                        color: isSubExpanded ? Color(0xFFEAB349) : Colors.grey[300]!,
                                        width: isSubExpanded ? 2 : 1,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      subCategory,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: isSubExpanded ? Color(0xFFEAB349) : Colors.black,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            SizedBox(height: 12),
                            // 소분류들
                            ...subCategories.entries.map((subEntry) {
                              final subCategory = subEntry.key;
                              final items = subEntry.value;
                              final isSubExpanded = expandedSubCategories[subCategory] ?? false;

                              return ClipRect(
                                child: AnimatedAlign(
                                  duration: Duration(milliseconds: 200),
                                  alignment: Alignment.topCenter,
                                  heightFactor: isSubExpanded ? 1.0 : 0.0,
                                  child: Padding(
                                    padding: EdgeInsets.only(bottom: 12),
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: items.map((item) {
                                        final isSelected = _selectedValues.contains(item);
                                        return GestureDetector(
                                          onTap: () {
                                            setStateLocal(() {
                                              if (isSelected) {
                                                _selectedValues.remove(item);
                                              } else {
                                                // 두 개 선택 가능
                                                if (_selectedValues.length < 2) {
                                                  _selectedValues.add(item);
                                                }
                                              }
                                            });
                                            setState(() {});
                                          },
                                          child: Container(
                                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: isSelected ? Color(0xFFEAB349) : Colors.white,
                                              border: Border.all(
                                                color: isSelected ? Color(0xFFEAB349) : Colors.grey[300]!,
                                              ),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              item,
                                              style: TextStyle(
                                                color: isSelected ? Colors.white : Colors.black,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  // 공통 버튼 그룹 빌더
  Widget _buildButtonGroup({
    required String title,
    required List<String> options,
    required List<String> selectedValues,
    required Function(String) onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final isSelected = selectedValues.contains(option);
            return GestureDetector(
              onTap: () => onTap(option),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? Color(0xFFEAB349) : Colors.white,
                  border: Border.all(
                    color: isSelected ? Color(0xFFEAB349) : Colors.grey[300]!,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  option,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        SizedBox(height: 24),
      ],
    );
  }

  // 경력 필터
  Widget _buildCareerFilter() {
    final options = [
      '신입 입니다.',
      '처음 이직해요!',
      '2번째 이직이에요!',
      '여러번 이직했어요!',
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: _buildButtonGroup(
        title: '경력',
        options: options,
        selectedValues: _selectedValues,
        onTap: (value) {
          setState(() {
            if (_selectedValues.contains(value)) {
              _selectedValues.remove(value);
            } else {
              _selectedValues = [value]; // 단일 선택
            }
          });
        },
      ),
    );
  }

  // 급여 필터
  Widget _buildSalaryFilter() {
    final options = [
      '협의',
      '최저시급 이상',
      '상관없음',
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: _buildButtonGroup(
        title: '급여',
        options: options,
        selectedValues: _selectedValues,
        onTap: (value) {
          setState(() {
            if (_selectedValues.contains(value)) {
              _selectedValues.remove(value);
            } else {
              _selectedValues = [value]; // 단일 선택
            }
          });
        },
      ),
    );
  }

  // 근무형태 필터
  Widget _buildWorkTypeFilter() {
    // input_data에서 근무형태 옵션 가져오기
    final options = [
      '정규직',
      '계약직',
      '아르바이트',
      '프리랜서',
      '인턴',
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: _buildButtonGroup(
        title: '근무형태',
        options: options,
        selectedValues: _selectedValues,
        onTap: (value) {
          setState(() {
            if (_selectedValues.contains(value)) {
              _selectedValues.remove(value);
            } else {
              _selectedValues = [value]; // 단일 선택
            }
          });
        },
      ),
    );
  }

  // 복지 필터
  Widget _buildWelfareFilter() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: WelfareFilterWrap(
        onChanged: ({
          required List<String> benefits,
          required List<String> holidays,
        }) {
          setState(() {
            _selectedValues = benefits;
          });
        },
        initialBenefits: _selectedValues,
      ),
    );
  }

  // 규모 필터
  Widget _buildScaleFilter() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: ScaleFilterWrap(
        onChanged: ({required List<String> scale}) {
          setState(() {
            _selectedValues = scale;
          });
        },
        initialScale: _selectedValues,
      ),
    );
  }
}
