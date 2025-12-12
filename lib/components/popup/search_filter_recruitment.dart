import 'package:flutter/material.dart';

/// 채용정보 필터 팝업 (성별, 최종 학력, 경력 유무, 근무 형태, 급여, 국적)
class SearchFilterRecruitment extends StatefulWidget {
  final Map<String, dynamic>? initialValues; // 초기 선택 값

  const SearchFilterRecruitment({
    Key? key,
    this.initialValues,
  }) : super(key: key);

  @override
  State<SearchFilterRecruitment> createState() => _SearchFilterRecruitmentState();
}

class _SearchFilterRecruitmentState extends State<SearchFilterRecruitment> {
  // 채용정보용 개별 선택값
  List<String> _selectedGender = [];
  List<String> _selectedEducation = [];
  List<String> _selectedCareer = [];
  List<String> _selectedWorkType = [];
  List<String> _selectedSalary = [];
  List<String> _selectedNationality = [];

  @override
  void initState() {
    super.initState();
    _loadInitialValues();
  }

  void _loadInitialValues() {
    if (widget.initialValues != null) {
      final genderValue = widget.initialValues!['gender'];
      if (genderValue != null) {
        _selectedGender = genderValue is List ? List<String>.from(genderValue) : [genderValue.toString()];
      }
      final educationValue = widget.initialValues!['education'];
      if (educationValue != null) {
        _selectedEducation = educationValue is List ? List<String>.from(educationValue) : [educationValue.toString()];
      }
      final careerValue = widget.initialValues!['career'];
      if (careerValue != null) {
        _selectedCareer = careerValue is List ? List<String>.from(careerValue) : [careerValue.toString()];
      }
      final workTypeValue = widget.initialValues!['workType'];
      if (workTypeValue != null) {
        _selectedWorkType = workTypeValue is List ? List<String>.from(workTypeValue) : [workTypeValue.toString()];
      }
      final salaryValue = widget.initialValues!['salary'];
      if (salaryValue != null) {
        _selectedSalary = salaryValue is List ? List<String>.from(salaryValue) : [salaryValue.toString()];
      }
      final nationalityValue = widget.initialValues!['nationality'];
      if (nationalityValue != null) {
        _selectedNationality = nationalityValue is List ? List<String>.from(nationalityValue) : [nationalityValue.toString()];
      }
    }
  }

  Map<String, dynamic> _buildResult() {
    final Map<String, dynamic> result = {};
    if (_selectedGender.isNotEmpty) {
      result['gender'] = _selectedGender;
    } else {
      result['gender'] = [];
    }
    if (_selectedEducation.isNotEmpty) {
      result['education'] = _selectedEducation;
    } else {
      result['education'] = [];
    }
    if (_selectedCareer.isNotEmpty) {
      result['career'] = _selectedCareer;
    } else {
      result['career'] = [];
    }
    if (_selectedWorkType.isNotEmpty) {
      result['workType'] = _selectedWorkType;
    } else {
      result['workType'] = [];
    }
    if (_selectedSalary.isNotEmpty) {
      result['salary'] = _selectedSalary;
    } else {
      result['salary'] = [];
    }
    if (_selectedNationality.isNotEmpty) {
      result['nationality'] = _selectedNationality;
    } else {
      result['nationality'] = [];
    }
    return result;
  }

  void _applyFilters() {
    final filters = _buildResult();
    Navigator.pop(context, filters);
  }

  // 모든 선택된 항목 목록 (표시용)
  List<String> get _allSelectedItems {
    return [..._selectedGender, ..._selectedEducation, ..._selectedCareer, ..._selectedWorkType, ..._selectedSalary, ..._selectedNationality];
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
                _selectedGender.remove(value);
                _selectedEducation.remove(value);
                _selectedCareer.remove(value);
                _selectedWorkType.remove(value);
                _selectedSalary.remove(value);
                _selectedNationality.remove(value);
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
    return _selectedGender.length + _selectedEducation.length + _selectedCareer.length + 
           _selectedWorkType.length + _selectedSalary.length + _selectedNationality.length;
  }

  // 채용정보 필터
  Widget _buildRecruitmentFilter() {
    final genderOptions = ['남자', '여자', '상관없음'];
    final educationOptions = ['초졸', '중졸', '고졸', '대졸', '대학원', '검정고시'];
    final careerOptions = ['신입', '경력 있음', '상관 없음'];
    final workTypeOptions = ['정규직', '계약직', '아르바이트', '프리랜서', '인턴'];
    final salaryOptions = ['협의', '최저시급 이상', '상관없음'];
    final nationalityOptions = ['한국인', '중국인', '일본인', '미국인', '이외 국가', '무관'];
    
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 성별
          _buildSectionTitle('성별'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: genderOptions.map((option) {
                final isSelected = _selectedGender.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedGender.remove(option);
                      } else {
                        _selectedGender = [option]; // 단일 선택
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 24),
          
          // 최종 학력
          _buildSectionTitle('최종 학력'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: educationOptions.map((option) {
                final isSelected = _selectedEducation.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedEducation.remove(option);
                      } else if (_getTotalSelectedCount() < 3) {
                        _selectedEducation = [option]; // 단일 선택
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 24),
          
          // 경력 유무
          _buildSectionTitle('경력 유무'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: careerOptions.map((option) {
                final isSelected = _selectedCareer.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedCareer.remove(option);
                      } else {
                        _selectedCareer = [option]; // 단일 선택
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 24),
          
          // 근무형태
          _buildSectionTitle('근무형태'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: workTypeOptions.map((option) {
                final isSelected = _selectedWorkType.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedWorkType.remove(option);
                      } else if (_getTotalSelectedCount() < 3) {
                        _selectedWorkType = [option]; // 단일 선택
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 24),
          
          // 급여
          _buildSectionTitle('급여'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: salaryOptions.map((option) {
                final isSelected = _selectedSalary.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedSalary.remove(option);
                      } else {
                        _selectedSalary = [option]; // 단일 선택
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 24),
          
          // 국적
          _buildSectionTitle('국적'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: nationalityOptions.map((option) {
                final isSelected = _selectedNationality.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedNationality.remove(option);
                      } else if (_getTotalSelectedCount() < 3) {
                        _selectedNationality = [option]; // 단일 선택
                      }
                    });
                  },
                );
              }).toList(),
            ),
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
                  '채용정보',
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
              child: _buildRecruitmentFilter(),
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

