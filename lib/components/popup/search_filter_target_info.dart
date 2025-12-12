import 'package:flutter/material.dart';

/// 회사 정보 필터 팝업 (규모 + 복지)
class SearchFilterTargetInfo extends StatefulWidget {
  final Map<String, dynamic>? initialValues; // 초기 선택 값

  const SearchFilterTargetInfo({
    Key? key,
    this.initialValues,
  }) : super(key: key);

  @override
  State<SearchFilterTargetInfo> createState() => _SearchFilterTargetInfoState();
}

class _SearchFilterTargetInfoState extends State<SearchFilterTargetInfo> {
  // 회사 정보용 개별 선택값
  List<String> _selectedScale = [];
  List<String> _selectedWelfare = [];

  @override
  void initState() {
    super.initState();
    _loadInitialValues();
  }

  void _loadInitialValues() {
    if (widget.initialValues != null) {
      final scaleValue = widget.initialValues!['employee'];
      if (scaleValue != null) {
        _selectedScale = scaleValue is List ? List<String>.from(scaleValue) : [scaleValue.toString()];
      }
      final welfareValue = widget.initialValues!['benefits'];
      if (welfareValue != null) {
        _selectedWelfare = welfareValue is List ? List<String>.from(welfareValue) : [welfareValue.toString()];
      }
    }
  }

  Map<String, dynamic> _buildResult() {
    final Map<String, dynamic> result = {};
    if (_selectedScale.isNotEmpty) {
      result['employee'] = _selectedScale;
    } else {
      result['employee'] = [];
    }
    if (_selectedWelfare.isNotEmpty) {
      // 복지 필터링은 하위 항목만 사용
      // 복지 데이터 구조에서 하위 항목만 추출
      final Map<String, List<String>> welfareData = {
        "급여, 성과": ["인센티브제", "성과급", "연봉 인상제", "명절 상여금", "장기근속 포상", "연말 보너스", "우수사원 포상", "직무능력급", "스톡옵션"],
        "근무 환경": ["휴게공간/카페테리아", "자율복장", "사내식당/구내식당", "휴게실/수면실", "4대 보험"],
        "휴가, 정기 휴일": ["리프레시 휴가", "생일 휴가", "경조사 휴가", "출산/육아 휴가", "가족돌봄 휴가", "장기근속 휴가"],
        "생활, 복지": ["기숙사 제공", "사택 지원", "주거 보조금", "교통비 지원", "자녀 학자금 지원", "통신비 지원", "식대·간식", "차량유지비 지원", "건강검진", "의료비 지원"],
        "교육, 성장": ["직무 교육비 지원", "도서비 지원", "자격증 취득 지원", "외국어 교육", "멘토링 제도", "사내 세미나", "컨퍼런스 참가비 지원", "교육휴가", "리더십 교육", "교육·도서비"],
        "문화, 행사": ["사내 동호회", "생일 파티", "명절 선물", "가족 초청 행사", "사내 행사(송년회, 창립기념일 등)", "문화생활 지원", "영화 관람 지원"],
        "복지 포인트": ["복지 포인트", "자율 복지비", "사내몰 포인트", "선물카드 제공", "복지포인트로 문화/여가 사용", "연 1회 포상 포인트 지급"]
      };
      
      final allSubItems = <String>[];
      welfareData.forEach((category, items) {
        allSubItems.addAll(items);
      });
      
      // 선택된 값 중 하위 항목만 필터링
      final subItemsOnly = _selectedWelfare.where((v) => allSubItems.contains(v)).toList();
      if (subItemsOnly.isNotEmpty) {
        result['benefits'] = subItemsOnly; // 필터링용 (하위 항목만)
      }
      // 저장은 상위 항목과 하위 항목 모두 포함
      result['benefits_all'] = _selectedWelfare;
    } else {
      result['benefits'] = [];
      result['benefits_all'] = [];
    }
    return result;
  }

  void _applyFilters() {
    final filters = _buildResult();
    Navigator.pop(context, filters);
  }

  // 모든 선택된 항목 목록 (표시용)
  List<String> get _allSelectedItems {
    return [..._selectedScale, ..._selectedWelfare];
  }

  Widget _buildSelectedChip(String value) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Color(0xFFEAB349),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(width: 6),
          GestureDetector(
            onTap: () {
              setState(() {
                _selectedScale.remove(value);
                _selectedWelfare.remove(value);
              });
            },
            child: Icon(
              Icons.close,
              size: 16,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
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
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  int _getTotalSelectedCount() {
    return _selectedScale.length + _selectedWelfare.length;
  }

  // 회사 정보 필터 (규모 + 복지 통합)
  Widget _buildCompanyInfoFilter() {
    final scaleOptions = ['대기업', '중견기업', '중소기업', '스타트업', '업체'];
    
    // 복지 데이터 (1_select_info.dart의 138-199 라인 데이터)
    final Map<String, List<String>> welfareData = {
      "급여, 성과": [
        "인센티브제",
        "성과급",
        "연봉 인상제",
        "명절 상여금",
        "장기근속 포상",
        "연말 보너스",
        "우수사원 포상",
        "직무능력급",
        "스톡옵션"
      ],
      "근무 환경": ["휴게공간/카페테리아", "자율복장", "사내식당/구내식당", "휴게실/수면실", "4대 보험"],
      "휴가, 정기 휴일": [
        "리프레시 휴가",
        "생일 휴가",
        "경조사 휴가",
        "출산/육아 휴가",
        "가족돌봄 휴가",
        "장기근속 휴가"
      ],
      "생활, 복지": [
        "기숙사 제공",
        "사택 지원",
        "주거 보조금",
        "교통비 지원",
        "자녀 학자금 지원",
        "통신비 지원",
        "식대·간식",
        "차량유지비 지원",
        "건강검진",
        "의료비 지원"
      ],
      "교육, 성장": [
        "직무 교육비 지원",
        "도서비 지원",
        "자격증 취득 지원",
        "외국어 교육",
        "멘토링 제도",
        "사내 세미나",
        "컨퍼런스 참가비 지원",
        "교육휴가",
        "리더십 교육",
        "교육·도서비"
      ],
      "문화, 행사": [
        "사내 동호회",
        "생일 파티",
        "명절 선물",
        "가족 초청 행사",
        "사내 행사(송년회, 창립기념일 등)",
        "문화생활 지원",
        "영화 관람 지원"
      ],
      "복지 포인트": [
        "복지 포인트",
        "자율 복지비",
        "사내몰 포인트",
        "선물카드 제공",
        "복지포인트로 문화/여가 사용",
        "연 1회 포상 포인트 지급"
      ]
    };
    
    final welfareCategories = welfareData.keys.toList();
    String? expandedWelfareCategory;
    
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 규모
          _buildSectionTitle('규모'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: scaleOptions.map((option) {
                final isSelected = _selectedScale.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedScale.remove(option);
                      } else if (_getTotalSelectedCount() < 3) {
                        _selectedScale.add(option);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 24),
          
          // 복지 (상위/하위 항목 구조)
          _buildSectionTitle('복지'),
          StatefulBuilder(
            builder: (context, setStateLocal) {
              // 확장된 복지 카테고리의 인덱스 찾기
              final expandedIndex = expandedWelfareCategory != null 
                  ? welfareCategories.indexOf(expandedWelfareCategory!) 
                  : -1;
              final subItems = expandedWelfareCategory != null 
                  ? (welfareData[expandedWelfareCategory] ?? []) 
                  : <String>[];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 상위 항목들 (확장된 항목까지 포함)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: expandedWelfareCategory == null ? 16 : 24),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: welfareCategories.sublist(0, expandedIndex >= 0 ? expandedIndex + 1 : welfareCategories.length).map((category) {
                        final isExpanded = expandedWelfareCategory == category;
                        return GestureDetector(
                          onTap: () {
                            setStateLocal(() {
                              if (expandedWelfareCategory == category) {
                                expandedWelfareCategory = null;
                              } else {
                                expandedWelfareCategory = category;
                              }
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
                        );
                      }).toList(),
                    ),
                  ),
                  // 하위 항목 컨테이너 (전체 너비)
                  if (expandedWelfareCategory != null) ...[
                    SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      color: Colors.grey[200],
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: subItems.map((subItem) {
                          final isSelected = _selectedWelfare.contains(subItem);
                          return GestureDetector(
                            onTap: () {
                              setStateLocal(() {
                                if (isSelected) {
                                  _selectedWelfare.remove(subItem);
                                } else {
                                  if (_getTotalSelectedCount() < 3) {
                                    _selectedWelfare.add(subItem);
                                  }
                                }
                              });
                              setState(() {});
                            },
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
                                subItem,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : Colors.black,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    SizedBox(height: 8),
                  ],
                  // 상위 항목들 (확장된 항목 이후)
                  if (expandedIndex >= 0 && expandedIndex < welfareCategories.length - 1)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: welfareCategories.sublist(expandedIndex + 1).map((category) {
                          return GestureDetector(
                            onTap: () {
                              setStateLocal(() {
                                if (expandedWelfareCategory == category) {
                                  expandedWelfareCategory = null;
                                } else {
                                  expandedWelfareCategory = category;
                                }
                              });
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(
                                  color: Colors.grey[300]!,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                category,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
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
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  '회사 정보',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFEAB349),
                  ),
                ),
              ),
            ),
            // 필터 내용
            Expanded(
              child: _buildCompanyInfoFilter(),
            ),
            // 선택된 항목 표시 영역
            if (_allSelectedItems.isNotEmpty)
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: Color(0xFFFFF8E1),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _allSelectedItems.map((value) {
                    return _buildSelectedChip(value);
                  }).toList(),
                ),
              ),
            // 하단 버튼
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      // 닫기 버튼 클릭 시에도 현재 선택 상태로 필터 적용
                      final filters = _buildResult();
                      Navigator.pop(context, filters);
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      padding: EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                    child: Text(
                      '닫기',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: _applyFilters,
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      padding: EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                    child: Text(
                      '적용',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFEAB349),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
