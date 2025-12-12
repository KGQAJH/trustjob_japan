import 'package:flutter/material.dart';
import 'popup_select_job.dart';

/// 직종 필터 팝업
class SearchFilterJob extends StatefulWidget {
  final Map<String, dynamic>? initialValues; // 초기 선택 값

  const SearchFilterJob({
    Key? key,
    this.initialValues,
  }) : super(key: key);

  @override
  State<SearchFilterJob> createState() => _SearchFilterJobState();
}

class _SearchFilterJobState extends State<SearchFilterJob> {
  List<String> _selectedValues = [];

  @override
  void initState() {
    super.initState();
    _loadInitialValues();
  }

  void _loadInitialValues() {
    if (widget.initialValues != null) {
      final jobValue = widget.initialValues!['job'];
      if (jobValue != null) {
        _selectedValues = jobValue is List ? List<String>.from(jobValue) : [jobValue.toString()];
      }
    }
  }

  Map<String, dynamic> _buildResult() {
    final Map<String, dynamic> result = {};
    if (_selectedValues.isNotEmpty) {
      // 저장은 상위 항목과 하위 항목 모두 포함
      result['job'] = _selectedValues;
      
      // 필터링용: 하위 항목만 추출
      final jobData = PopupSelectJob.categorizedItems;
      final allSubItems = <String>[];
      jobData.forEach((category, items) {
        allSubItems.addAll(items);
      });
      
      // 선택된 값 중 하위 항목만 필터링
      final subItemsOnly = _selectedValues.where((value) => allSubItems.contains(value)).toList();
      if (subItemsOnly.isNotEmpty) {
        result['job_filter'] = subItemsOnly; // 필터링용 (하위 항목만)
      }
    } else {
      // 빈 리스트를 명시적으로 반환하여 필터 해제
      result['job'] = [];
      result['job_filter'] = [];
    }
    return result;
  }

  void _applyFilters() {
    final filters = _buildResult();
    Navigator.pop(context, filters);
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
                _selectedValues.remove(value);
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

  // 직종 필터 (지역 필터 방식: 상위 항목만 먼저 보이고, 클릭하면 하위 항목 프레임 표시)
  Widget _buildJobFilter() {
    final jobData = PopupSelectJob.categorizedItems;
    final categories = jobData.keys.toList();
    String? expandedCategory;

    return StatefulBuilder(
      builder: (context, setStateLocal) {
        // 확장된 카테고리의 인덱스 찾기
        final expandedIndex = expandedCategory != null 
            ? categories.indexOf(expandedCategory!) 
            : -1;
        final subItems = expandedCategory != null 
            ? (jobData[expandedCategory] ?? []) 
            : <String>[];

        return SingleChildScrollView(
          padding: EdgeInsets.only(top: 16, bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 상위 항목들 (확장된 항목까지 포함)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: expandedCategory == null ? 8 : 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.sublist(0, expandedIndex >= 0 ? expandedIndex + 1 : categories.length).map((category) {
                    final isExpanded = expandedCategory == category;
                    return GestureDetector(
                      onTap: () {
                        setStateLocal(() {
                          if (expandedCategory == category) {
                            expandedCategory = null;
                          } else {
                            expandedCategory = category;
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
              // 하위 항목 컨테이너 (전체 너비) - 확장된 항목 바로 아래에 표시
              if (expandedCategory != null) ...[
                SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  color: Colors.grey[200],
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: subItems.map((item) {
                      final isSelected = _selectedValues.contains(item);
                      return GestureDetector(
                        onTap: () {
                          setStateLocal(() {
                            if (isSelected) {
                              _selectedValues.remove(item);
                            } else {
                              if (_selectedValues.length < 3) {
                                _selectedValues.add(item);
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
                            item,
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
              if (expandedIndex >= 0 && expandedIndex < categories.length - 1)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: categories.sublist(expandedIndex + 1).map((category) {
                      return GestureDetector(
                        onTap: () {
                          setStateLocal(() {
                            if (expandedCategory == category) {
                              expandedCategory = null;
                            } else {
                              expandedCategory = category;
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
          ),
        );
      },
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
                  '직종',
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
              child: _buildJobFilter(),
            ),
            // 선택된 항목 표시 영역
            if (_selectedValues.isNotEmpty)
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: Color(0xFFFFF8E1),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _selectedValues.map((value) {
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
