import 'package:flutter/material.dart';

/// 채용조건 필터 팝업 (경력 + 급여 + 근무형태)
class SearchFilterCondition extends StatefulWidget {
  final Map<String, dynamic>? initialValues; // 초기 선택 값

  const SearchFilterCondition({
    Key? key,
    this.initialValues,
  }) : super(key: key);

  @override
  State<SearchFilterCondition> createState() => _SearchFilterConditionState();
}

class _SearchFilterConditionState extends State<SearchFilterCondition> {
  // 채용조건용 개별 선택값
  List<String> _selectedCareer = [];
  List<String> _selectedSalary = [];
  List<String> _selectedWorkType = [];

  @override
  void initState() {
    super.initState();
    _loadInitialValues();
  }

  void _loadInitialValues() {
    if (widget.initialValues != null) {
      final careerValue = widget.initialValues!['career'];
      if (careerValue != null) {
        _selectedCareer = careerValue is List ? List<String>.from(careerValue) : [careerValue.toString()];
      }
      final salaryValue = widget.initialValues!['salary'];
      if (salaryValue != null) {
        _selectedSalary = salaryValue is List ? List<String>.from(salaryValue) : [salaryValue.toString()];
      }
      final workTypeValue = widget.initialValues!['workType'];
      if (workTypeValue != null) {
        _selectedWorkType = workTypeValue is List ? List<String>.from(workTypeValue) : [workTypeValue.toString()];
      }
    }
  }

  Map<String, dynamic> _buildResult() {
    final Map<String, dynamic> result = {};
    if (_selectedCareer.isNotEmpty) {
      result['career'] = _selectedCareer;
    } else {
      result['career'] = [];
    }
    if (_selectedSalary.isNotEmpty) {
      result['salary'] = _selectedSalary;
    } else {
      result['salary'] = [];
    }
    if (_selectedWorkType.isNotEmpty) {
      result['workType'] = _selectedWorkType;
    } else {
      result['workType'] = [];
    }
    return result;
  }

  void _applyFilters() {
    final filters = _buildResult();
    Navigator.pop(context, filters);
  }

  // 모든 선택된 항목 목록 (표시용)
  List<String> get _allSelectedItems {
    return [..._selectedCareer, ..._selectedSalary, ..._selectedWorkType];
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
                _selectedCareer.remove(value);
                _selectedSalary.remove(value);
                _selectedWorkType.remove(value);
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
    return _selectedCareer.length + _selectedSalary.length + _selectedWorkType.length;
  }

  // 채용조건 필터 (경력 + 급여 + 근무형태 통합)
  Widget _buildRecruitmentConditionFilter() {
    final careerOptions = ['1년차', '2년차', '3년차 이상', '5년차 이상', '10년차 이상', '상관 없음'];
    final salaryOptions = ['협의', '최저시급 이상', '상관없음'];
    final workTypeOptions = ['정규직', '계약직', '아르바이트', '프리랜서', '인턴'];
    
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 경력
          _buildSectionTitle('경력'),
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
                      } else if (_getTotalSelectedCount() < 3) {
                        _selectedCareer = [option]; // 단일 선택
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
                      } else if (_getTotalSelectedCount() < 3) {
                        _selectedSalary = [option]; // 단일 선택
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
                  '채용조건',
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
              child: _buildRecruitmentConditionFilter(),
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
