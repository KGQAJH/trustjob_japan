import 'package:flutter/material.dart';
import 'popup_select_job.dart';

/// 단일 필터 팝업 (해당 필터만 표시)
class PopupSingleFilter extends StatefulWidget {
  final String filterType; // '직종', '지역', '채용조건', '회사 정보'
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
  
  // 지역 필터용 (전체 필터에서 사용)
  List<String> _selectedCity = [];
  
  // 채용조건용 개별 선택값
  List<String> _selectedCareer = [];
  List<String> _selectedSalary = [];
  List<String> _selectedWorkType = [];
  
  // 회사 정보용 개별 선택값
  List<String> _selectedScale = [];
  List<String> _selectedWelfare = [];
  
  // 채용정보 필터용 개별 선택값
  List<String> _selectedGender = [];
  List<String> _selectedEducation = [];
  List<String> _selectedNationality = [];
  
  // 기타 필터용 개별 선택값
  List<String> _selectedSmoke = [];
  List<String> _selectedDrunk = [];
  List<String> _selectedReligion = [];
  
  // 초기값이 있는지 확인 (필터가 이미 추가된 상태인지)
  bool get _hasInitialValues => widget.initialValues != null && widget.initialValues!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadInitialValues();
  }

  void _loadInitialValues() {
    if (widget.initialValues != null) {
      switch (widget.filterType) {
        case '직종':
          final jobValue = widget.initialValues!['job'];
          if (jobValue != null) {
            _selectedValues = jobValue is List ? List<String>.from(jobValue) : [jobValue.toString()];
          }
          break;
        case '지역':
          final cityValue = widget.initialValues!['city'];
          if (cityValue != null) {
            _selectedValues = cityValue is List ? List<String>.from(cityValue) : [cityValue.toString()];
          }
          break;
        case '채용조건':
          // 경력, 급여, 근무형태 각각 로드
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
          break;
        case '회사 정보':
          // 규모, 복지 각각 로드
          final scaleValue = widget.initialValues!['employee'];
          if (scaleValue != null) {
            _selectedScale = scaleValue is List ? List<String>.from(scaleValue) : [scaleValue.toString()];
          }
          final welfareValue = widget.initialValues!['benefits'];
          if (welfareValue != null) {
            _selectedWelfare = welfareValue is List ? List<String>.from(welfareValue) : [welfareValue.toString()];
          }
          break;
        case '전체 필터':
          // 모든 필터 값 로드
          final jobValue = widget.initialValues!['job'];
          if (jobValue != null) {
            _selectedValues = jobValue is List ? List<String>.from(jobValue) : [jobValue.toString()];
          }
          final cityValue = widget.initialValues!['city'];
          if (cityValue != null) {
            _selectedCity = cityValue is List ? List<String>.from(cityValue) : [cityValue.toString()];
          }
          final careerVal = widget.initialValues!['career'];
          if (careerVal != null) {
            _selectedCareer = careerVal is List ? List<String>.from(careerVal) : [careerVal.toString()];
          }
          final salaryVal = widget.initialValues!['salary'];
          if (salaryVal != null) {
            _selectedSalary = salaryVal is List ? List<String>.from(salaryVal) : [salaryVal.toString()];
          }
          final workTypeVal = widget.initialValues!['workType'];
          if (workTypeVal != null) {
            _selectedWorkType = workTypeVal is List ? List<String>.from(workTypeVal) : [workTypeVal.toString()];
          }
          final scaleVal = widget.initialValues!['employee'];
          if (scaleVal != null) {
            _selectedScale = scaleVal is List ? List<String>.from(scaleVal) : [scaleVal.toString()];
          }
          final welfareVal = widget.initialValues!['benefits'];
          if (welfareVal != null) {
            _selectedWelfare = welfareVal is List ? List<String>.from(welfareVal) : [welfareVal.toString()];
          }
          // 채용정보 필터 로드
          final genderVal = widget.initialValues!['gender'];
          if (genderVal != null) {
            _selectedGender = genderVal is List ? List<String>.from(genderVal) : [genderVal.toString()];
          }
          final educationVal = widget.initialValues!['education'];
          if (educationVal != null) {
            _selectedEducation = educationVal is List ? List<String>.from(educationVal) : [educationVal.toString()];
          }
          final nationalityVal = widget.initialValues!['nationality'];
          if (nationalityVal != null) {
            _selectedNationality = nationalityVal is List ? List<String>.from(nationalityVal) : [nationalityVal.toString()];
          }
          // 기타 필터 로드
          final smokeVal = widget.initialValues!['smoke'];
          if (smokeVal != null) {
            _selectedSmoke = smokeVal is List ? List<String>.from(smokeVal) : [smokeVal.toString()];
          }
          final drunkVal = widget.initialValues!['drunk'];
          if (drunkVal != null) {
            _selectedDrunk = drunkVal is List ? List<String>.from(drunkVal) : [drunkVal.toString()];
          }
          final religionVal = widget.initialValues!['religion'];
          if (religionVal != null) {
            _selectedReligion = religionVal is List ? List<String>.from(religionVal) : [religionVal.toString()];
          }
          break;
      }
    }
  }

  Map<String, dynamic> _buildResult() {
    final Map<String, dynamic> result = {};

    switch (widget.filterType) {
      case '직종':
        if (_selectedValues.isNotEmpty) {
          result['job'] = _selectedValues;
        } else {
          result['job'] = []; // 빈 리스트로 명시적으로 반환하여 필터 해제
        }
        break;
      case '지역':
        if (_selectedValues.isNotEmpty) {
          result['city'] = _selectedValues.map((c) {
            if (c.contains(' ')) {
              return c.split(' ')[0].substring(0, 2);
            } else if (c.length >= 2) {
              return c.substring(0, 2);
            }
            return c;
          }).toList();
        } else {
          result['city'] = []; // 빈 리스트로 명시적으로 반환하여 필터 해제
        }
        break;
      case '채용조건':
        if (_selectedCareer.isNotEmpty) result['career'] = _selectedCareer;
        else result['career'] = [];
        if (_selectedSalary.isNotEmpty) result['salary'] = _selectedSalary;
        else result['salary'] = [];
        if (_selectedWorkType.isNotEmpty) result['workType'] = _selectedWorkType;
        else result['workType'] = [];
        break;
      case '회사 정보':
        if (_selectedScale.isNotEmpty) result['employee'] = _selectedScale;
        else result['employee'] = [];
        if (_selectedWelfare.isNotEmpty) result['benefits'] = _selectedWelfare;
        else result['benefits'] = [];
        break;
      case '전체 필터':
        // 전체 필터에서는 모든 필터 값을 반환 (빈 리스트도 명시적으로 반환)
        if (_selectedValues.isNotEmpty) result['job'] = _selectedValues;
        else result['job'] = [];
        
        if (_selectedCity.isNotEmpty) result['city'] = _selectedCity;
        else result['city'] = [];
        
        // 채용정보 필터
        if (_selectedGender.isNotEmpty) result['gender'] = _selectedGender;
        else result['gender'] = [];
        
        if (_selectedEducation.isNotEmpty) result['education'] = _selectedEducation;
        else result['education'] = [];
        
        if (_selectedCareer.isNotEmpty) result['career'] = _selectedCareer;
        else result['career'] = [];
        
        if (_selectedWorkType.isNotEmpty) result['workType'] = _selectedWorkType;
        else result['workType'] = [];
        
        if (_selectedSalary.isNotEmpty) result['salary'] = _selectedSalary;
        else result['salary'] = [];
        
        if (_selectedNationality.isNotEmpty) result['nationality'] = _selectedNationality;
        else result['nationality'] = [];
        
        // 기타 필터
        if (_selectedSmoke.isNotEmpty) result['smoke'] = _selectedSmoke;
        else result['smoke'] = [];
        
        if (_selectedDrunk.isNotEmpty) result['drunk'] = _selectedDrunk;
        else result['drunk'] = [];
        
        if (_selectedReligion.isNotEmpty) result['religion'] = _selectedReligion;
        else result['religion'] = [];
        
        // 회사 정보 필터
        if (_selectedScale.isNotEmpty) result['employee'] = _selectedScale;
        else result['employee'] = [];
        
        if (_selectedWelfare.isNotEmpty) result['benefits'] = _selectedWelfare;
        else result['benefits'] = [];
        break;
    }

    return result;
  }
  
  void _resetAllFilters() {
    setState(() {
      _selectedValues.clear();
      _selectedCity.clear();
      _selectedCareer.clear();
      _selectedSalary.clear();
      _selectedWorkType.clear();
      _selectedScale.clear();
      _selectedWelfare.clear();
      // 채용정보 필터 초기화
      _selectedGender.clear();
      _selectedEducation.clear();
      _selectedNationality.clear();
      // 기타 필터 초기화
      _selectedSmoke.clear();
      _selectedDrunk.clear();
      _selectedReligion.clear();
    });
    
    // 전체 필터에서는 초기화 후 _reset 플래그와 함께 빈 결과 반환하여 필터 삭제
    if (widget.filterType == '전체 필터') {
      final emptyResult = _buildResult();
      emptyResult['_reset'] = true; // 초기화 플래그 추가
      Navigator.pop(context, emptyResult);
    }
  }
  
  // 모든 선택된 항목 목록 (표시용)
  List<String> get _allSelectedItems {
    switch (widget.filterType) {
      case '채용조건':
        return [..._selectedCareer, ..._selectedSalary, ..._selectedWorkType];
      case '회사 정보':
        return [..._selectedScale, ..._selectedWelfare];
      case '전체 필터':
        return [..._selectedValues, ..._selectedCity, ..._selectedCareer, ..._selectedSalary, ..._selectedWorkType, ..._selectedScale, ..._selectedWelfare];
      default:
        return _selectedValues;
    }
  }

  void _applyFilters() {
    final filters = _buildResult();
    Navigator.pop(context, filters);
  }

  @override
  Widget build(BuildContext context) {
    // 전체 필터는 아래에서 올라오는 형태
    if (widget.filterType == '전체 필터') {
      return _buildAllFiltersBottomSheet(context);
    }
    
    // 나머지 필터는 기존 Dialog 형태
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
                  widget.filterType,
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
              child: _buildFilterContent(),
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
                    onPressed: () => Navigator.pop(context),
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
                      '추가',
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
  
  // 전체 필터 팝업 (아래에서 올라오는 형태, 동적 높이, 딤드 없음)
  Widget _buildAllFiltersBottomSheet(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: TweenAnimationBuilder<double>(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeOut,
        tween: Tween(begin: 1.0, end: 0.0),
        builder: (context, value, child) {
          return Transform.translate(
            offset: Offset(0, value * 300),
            child: child,
          );
        },
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.of(context).size.width,
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(32),
                topRight: Radius.circular(32),
              ),
              boxShadow: [
                // 상단에만 그림자 효과
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  offset: Offset(0, -8),
                  blurRadius: 20,
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 헤더 (중앙 정렬)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                  child: Center(
                    child: Text(
                      widget.filterType,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFEAB349),
                      ),
                    ),
                  ),
                ),
                // 필터 내용
                Flexible(
                  child: _buildFilterContent(),
                ),
                // 하단 버튼
                SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => _applyFilters(),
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
                          onPressed: _resetAllFilters,
                          style: TextButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            padding: EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.zero,
                            ),
                          ),
                          child: Text(
                            '모두 초기화',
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
                _selectedCity.remove(value);
                _selectedCareer.remove(value);
                _selectedSalary.remove(value);
                _selectedWorkType.remove(value);
                _selectedScale.remove(value);
                _selectedWelfare.remove(value);
                // 채용정보 필터
                _selectedGender.remove(value);
                _selectedEducation.remove(value);
                _selectedNationality.remove(value);
                // 기타 필터
                _selectedSmoke.remove(value);
                _selectedDrunk.remove(value);
                _selectedReligion.remove(value);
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

  Widget _buildFilterContent() {
    switch (widget.filterType) {
      case '지역':
        return _buildCityFilter();
      case '직종':
        return _buildJobFilter();
      case '채용조건':
        return _buildRecruitmentConditionFilter();
      case '회사 정보':
        return _buildCompanyInfoFilter();
      case '전체 필터':
        return _buildAllFiltersView();
      default:
        return Center(child: Text('지원하지 않는 필터입니다.'));
    }
  }
  
  // 전체 필터 보기 (현재 적용된 필터 표시)
  Widget _buildAllFiltersView() {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 직종
          if (_selectedValues.isNotEmpty && widget.initialValues?.containsKey('job') == true) ...[
            _buildSectionTitle('직종'),
            _buildSelectedChips(_selectedValues, (value) {
              setState(() => _selectedValues.remove(value));
            }),
            SizedBox(height: 16),
          ],
          
          // 지역
          if (_selectedCity.isNotEmpty || widget.initialValues?.containsKey('city') == true) ...[
            _buildSectionTitle('지역'),
            _buildSelectedChips(
              _selectedCity.isNotEmpty ? _selectedCity :
                (widget.initialValues?['city'] is List 
                  ? List<String>.from(widget.initialValues!['city']) 
                  : widget.initialValues?['city'] != null ? [widget.initialValues!['city'].toString()] : []),
              (value) {
                setState(() => _selectedCity.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 경력
          if (_selectedCareer.isNotEmpty || widget.initialValues?.containsKey('career') == true) ...[
            _buildSectionTitle('경력'),
            _buildSelectedChips(
              _selectedCareer.isNotEmpty ? _selectedCareer : 
                (widget.initialValues?['career'] is List 
                  ? List<String>.from(widget.initialValues!['career']) 
                  : widget.initialValues?['career'] != null ? [widget.initialValues!['career'].toString()] : []),
              (value) {
                setState(() => _selectedCareer.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 급여
          if (_selectedSalary.isNotEmpty || widget.initialValues?.containsKey('salary') == true) ...[
            _buildSectionTitle('급여'),
            _buildSelectedChips(
              _selectedSalary.isNotEmpty ? _selectedSalary :
                (widget.initialValues?['salary'] is List 
                  ? List<String>.from(widget.initialValues!['salary']) 
                  : widget.initialValues?['salary'] != null ? [widget.initialValues!['salary'].toString()] : []),
              (value) {
                setState(() => _selectedSalary.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 근무형태
          if (_selectedWorkType.isNotEmpty || widget.initialValues?.containsKey('workType') == true) ...[
            _buildSectionTitle('근무형태'),
            _buildSelectedChips(
              _selectedWorkType.isNotEmpty ? _selectedWorkType :
                (widget.initialValues?['workType'] is List 
                  ? List<String>.from(widget.initialValues!['workType']) 
                  : widget.initialValues?['workType'] != null ? [widget.initialValues!['workType'].toString()] : []),
              (value) {
                setState(() => _selectedWorkType.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 복지
          if (_selectedWelfare.isNotEmpty || widget.initialValues?.containsKey('benefits') == true) ...[
            _buildSectionTitle('복지'),
            _buildSelectedChips(
              _selectedWelfare.isNotEmpty ? _selectedWelfare :
                (widget.initialValues?['benefits'] is List 
                  ? List<String>.from(widget.initialValues!['benefits']) 
                  : widget.initialValues?['benefits'] != null ? [widget.initialValues!['benefits'].toString()] : []),
              (value) {
                setState(() => _selectedWelfare.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 성별
          if (_selectedGender.isNotEmpty || widget.initialValues?.containsKey('gender') == true) ...[
            _buildSectionTitle('성별'),
            _buildSelectedChips(
              _selectedGender.isNotEmpty ? _selectedGender :
                (widget.initialValues?['gender'] is List 
                  ? List<String>.from(widget.initialValues!['gender']) 
                  : widget.initialValues?['gender'] != null ? [widget.initialValues!['gender'].toString()] : []),
              (value) {
                setState(() => _selectedGender.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 최종 학력
          if (_selectedEducation.isNotEmpty || widget.initialValues?.containsKey('education') == true) ...[
            _buildSectionTitle('최종 학력'),
            _buildSelectedChips(
              _selectedEducation.isNotEmpty ? _selectedEducation :
                (widget.initialValues?['education'] is List 
                  ? List<String>.from(widget.initialValues!['education']) 
                  : widget.initialValues?['education'] != null ? [widget.initialValues!['education'].toString()] : []),
              (value) {
                setState(() => _selectedEducation.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 국적
          if (_selectedNationality.isNotEmpty || widget.initialValues?.containsKey('nationality') == true) ...[
            _buildSectionTitle('국적'),
            _buildSelectedChips(
              _selectedNationality.isNotEmpty ? _selectedNationality :
                (widget.initialValues?['nationality'] is List 
                  ? List<String>.from(widget.initialValues!['nationality']) 
                  : widget.initialValues?['nationality'] != null ? [widget.initialValues!['nationality'].toString()] : []),
              (value) {
                setState(() => _selectedNationality.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 흡연 여부
          if (_selectedSmoke.isNotEmpty || widget.initialValues?.containsKey('smoke') == true) ...[
            _buildSectionTitle('흡연 여부'),
            _buildSelectedChips(
              _selectedSmoke.isNotEmpty ? _selectedSmoke :
                (widget.initialValues?['smoke'] is List 
                  ? List<String>.from(widget.initialValues!['smoke']) 
                  : widget.initialValues?['smoke'] != null ? [widget.initialValues!['smoke'].toString()] : []),
              (value) {
                setState(() => _selectedSmoke.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 음주 여부
          if (_selectedDrunk.isNotEmpty || widget.initialValues?.containsKey('drunk') == true) ...[
            _buildSectionTitle('음주 여부'),
            _buildSelectedChips(
              _selectedDrunk.isNotEmpty ? _selectedDrunk :
                (widget.initialValues?['drunk'] is List 
                  ? List<String>.from(widget.initialValues!['drunk']) 
                  : widget.initialValues?['drunk'] != null ? [widget.initialValues!['drunk'].toString()] : []),
              (value) {
                setState(() => _selectedDrunk.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 종교
          if (_selectedReligion.isNotEmpty || widget.initialValues?.containsKey('religion') == true) ...[
            _buildSectionTitle('종교'),
            _buildSelectedChips(
              _selectedReligion.isNotEmpty ? _selectedReligion :
                (widget.initialValues?['religion'] is List 
                  ? List<String>.from(widget.initialValues!['religion']) 
                  : widget.initialValues?['religion'] != null ? [widget.initialValues!['religion'].toString()] : []),
              (value) {
                setState(() => _selectedReligion.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 규모
          if (_selectedScale.isNotEmpty || widget.initialValues?.containsKey('employee') == true) ...[
            _buildSectionTitle('규모'),
            _buildSelectedChips(
              _selectedScale.isNotEmpty ? _selectedScale :
                (widget.initialValues?['employee'] is List 
                  ? List<String>.from(widget.initialValues!['employee']) 
                  : widget.initialValues?['employee'] != null ? [widget.initialValues!['employee'].toString()] : []),
              (value) {
                setState(() => _selectedScale.remove(value));
              },
            ),
            SizedBox(height: 16),
          ],
          
          // 선택된 필터가 없을 때
          if (_allSelectedItems.isEmpty && !_hasInitialValues)
            Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  '적용된 필터가 없습니다.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
  
  Widget _buildSelectedChips(List<String> items, Function(String) onRemove) {
    if (items.isEmpty) return SizedBox.shrink();
    
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: items.map((item) {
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
                  item,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(width: 6),
                GestureDetector(
                  onTap: () => onRemove(item),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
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
  
  // 회사 정보 필터 (규모 + 복지 통합)
  Widget _buildCompanyInfoFilter() {
    final scaleOptions = ['대기업', '중견기업', '중소기업', '스타트업', '업체'];
    final welfareOptions = ['4대보험', '퇴직금', '연차', '인센티브', '식대 지원', '교통비 지원', '주거 지원', '자기계발 지원'];
    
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
          
          // 복지
          _buildSectionTitle('복지'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: welfareOptions.map((option) {
                final isSelected = _selectedWelfare.contains(option);
                return _buildFilterChip(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedWelfare.remove(option);
                      } else if (_getTotalSelectedCount() < 3) {
                        _selectedWelfare.add(option);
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
    switch (widget.filterType) {
      case '채용조건':
        return _selectedCareer.length + _selectedSalary.length + _selectedWorkType.length;
      case '회사 정보':
        return _selectedScale.length + _selectedWelfare.length;
      default:
        return _selectedValues.length;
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
    String? expandedCategory;

    return StatefulBuilder(
      builder: (context, setStateLocal) {
        // 확장된 카테고리의 인덱스 찾기
        final expandedIndex = expandedCategory != null 
            ? categories.indexOf(expandedCategory!) 
            : -1;
        final subItems = expandedCategory != null 
            ? (cityData[expandedCategory] ?? []) 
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
              // 하위 항목 컨테이너 (전체 너비)
              if (expandedCategory != null) ...[
                SizedBox(height: 8),
                Container(
                      width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          color: Colors.grey[200],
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
                                    if (_selectedValues.length < 3) {
                                      _selectedValues.add(subItem);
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

  // 직종 필터 (2단계 구조: 상위 > 하위)
  Widget _buildJobFilter() {
    final jobData = PopupSelectJob.categorizedItems;
    final categories = jobData.keys.toList();
    String? expandedCategory;

    return StatefulBuilder(
      builder: (context, setStateLocal) {
        final subItems = expandedCategory != null 
            ? (jobData[expandedCategory] ?? []) 
            : <String>[];

        return SingleChildScrollView(
          padding: EdgeInsets.only(top: 16, bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 상위 항목들 (대분류)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: expandedCategory == null ? 8 : 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((category) {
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
              // 하위 항목 컨테이너 (전체 너비)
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
              ],
            ],
          ),
        );
      },
    );
  }

}
