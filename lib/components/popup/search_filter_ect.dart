import 'package:flutter/material.dart';

/// 기타 필터 팝업 (흡연 여부, 종교, 음주 여부)
class SearchFilterEct extends StatefulWidget {
  final Map<String, dynamic>? initialValues; // 초기 선택 값

  const SearchFilterEct({
    Key? key,
    this.initialValues,
  }) : super(key: key);

  @override
  State<SearchFilterEct> createState() => _SearchFilterEctState();
}

class _SearchFilterEctState extends State<SearchFilterEct> {
  // 기타 필터용 개별 선택값
  List<String> _selectedSmoke = [];
  List<String> _selectedReligion = [];
  List<String> _selectedDrunk = [];

  @override
  void initState() {
    super.initState();
    _loadInitialValues();
  }

  void _loadInitialValues() {
    if (widget.initialValues != null) {
      final smokeValue = widget.initialValues!['smoke'];
      if (smokeValue != null) {
        _selectedSmoke = smokeValue is List ? List<String>.from(smokeValue) : [smokeValue.toString()];
      }
      final religionValue = widget.initialValues!['religion'];
      if (religionValue != null) {
        _selectedReligion = religionValue is List ? List<String>.from(religionValue) : [religionValue.toString()];
      }
      final drunkValue = widget.initialValues!['drunk'];
      if (drunkValue != null) {
        _selectedDrunk = drunkValue is List ? List<String>.from(drunkValue) : [drunkValue.toString()];
      }
    }
  }

  Map<String, dynamic> _buildResult() {
    final Map<String, dynamic> result = {};
    if (_selectedSmoke.isNotEmpty) {
      result['smoke'] = _selectedSmoke;
    } else {
      result['smoke'] = [];
    }
    if (_selectedReligion.isNotEmpty) {
      result['religion'] = _selectedReligion;
    } else {
      result['religion'] = [];
    }
    if (_selectedDrunk.isNotEmpty) {
      result['drunk'] = _selectedDrunk;
    } else {
      result['drunk'] = [];
    }
    return result;
  }

  void _applyFilters() {
    final filters = _buildResult();
    Navigator.pop(context, filters);
  }

  // 모든 선택된 항목 목록 (표시용)
  List<String> get _allSelectedItems {
    return [..._selectedSmoke, ..._selectedReligion, ..._selectedDrunk];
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
                _selectedSmoke.remove(value);
                _selectedReligion.remove(value);
                _selectedDrunk.remove(value);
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
    return _selectedSmoke.length + _selectedReligion.length + _selectedDrunk.length;
  }

  // 기타 필터
  Widget _buildEctFilter() {
    final smokeOptions = ['흡연', '비흡연', '상관없음'];
    final religionOptions = ['기독교', '불교', '천주교', '이슬람', '무교', '상관없음'];
    final drunkOptions = ['음주', '금주', '상관없음'];
    
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 흡연 여부
          _buildSectionTitle('흡연 여부'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: smokeOptions.map((option) {
                final isSelected = _selectedSmoke.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedSmoke.remove(option);
                      } else {
                        _selectedSmoke = [option]; // 단일 선택
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 24),
          
          // 종교
          _buildSectionTitle('종교'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: religionOptions.map((option) {
                final isSelected = _selectedReligion.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedReligion.remove(option);
                      } else {
                        _selectedReligion = [option]; // 단일 선택
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 24),
          
          // 음주 여부
          _buildSectionTitle('음주 여부'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: drunkOptions.map((option) {
                final isSelected = _selectedDrunk.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedDrunk.remove(option);
                      } else {
                        _selectedDrunk = [option]; // 단일 선택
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
                  '기타',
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
              child: _buildEctFilter(),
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

