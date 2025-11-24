import 'package:flutter/material.dart';
import '../../../components/top_navigation_bar_nomal_form.dart';
import '../../../components/add_frame.dart';
import '../../../components/popup/popup_corp_em_info.dart';
import '../../../components/popup/popup_select_city_1.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CorpCareerInputTargetEdit extends StatefulWidget {
  final String corpId;
  final Map<String, dynamic> recruitmentData;

  const CorpCareerInputTargetEdit({
    Key? key,
    required this.corpId,
    required this.recruitmentData,
  }) : super(key: key);

  @override
  CorpCareerInputTargetEditState createState() =>
      CorpCareerInputTargetEditState();
}

class CorpCareerInputTargetEditState extends State<CorpCareerInputTargetEdit> {
  bool _isSaving = false;

  bool _isDialogOpen = false;

  // 각 섹션별 선택 상태
  List<String> selectedLocations = []; // 선택된 위치 목록
  List<String> _selectedAge = []; // 선택된 나이 목록
  String _selectedGender = "";
  String _selectedNationality = "";

  final TextEditingController _payController = TextEditingController();

  /// 국적 코드(0‥4) → 문자열 변환
  String _mapCodeToNationality(String code) {
    switch (code) {
      case '0':
        return '한국인';
      case '1':
        return '중국인';
      case '2':
        return '일본인';
      case '3':
        return '미국인';
      case '4':
        return '이외 국가';
      default:
        return '';
    }
  }

  /// 국적 문자열 → 코드(0‥4) 변환 (저장시 사용 - 더 이상 사용하지 않음)
  String _mapNationalityToCode(String s) {
    final clean = s.replaceAll('.', ''); // '중국인.' 오타 대비
    switch (clean) {
      case '한국인':
        return '0';
      case '중국인':
        return '1';
      case '일본인':
        return '2';
      case '미국인':
        return '3';
      case '이외 국가':
        return '4';
      default:
        return '';
    }
  }

  List<String> parseList(dynamic raw) {
    try {
      // JSON 문자열이면 디코드
      if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).toList();
          }
        } catch (_) {
          // 쉼표로만 나눈 일반 문자열로 처리
          return raw.split(',').map((e) => e.trim()).toList();
        }
      }

      // 이미 List<String>이거나 List<dynamic>이 들어온 경우
      if (raw is List) {
        return raw.map((e) => e.toString().trim()).toList();
      }

      return [];
    } catch (e) {
      print("parseList 오류: $e");
      return [];
    }
  }

  @override
  void initState() {
    super.initState();
    _loadRecruitmentData();
  }

  void _loadRecruitmentData() {
    setState(() {
      selectedLocations = parseList(widget.recruitmentData['locations']);
      _selectedAge = parseList(widget.recruitmentData['age']);
      _selectedGender = widget.recruitmentData['gender']?.toString() ?? "";
      _selectedNationality =
          widget.recruitmentData['nationality']?.toString() ?? "";
      // pay는 더 이상 로드하지 않음 (기존 값 유지)
    });

    print("🔍 [_loadRecruitmentData] 로드된 데이터:");
    print("  - selectedLocations: $selectedLocations");
    print("  - _selectedAge: $_selectedAge");
    print("  - _selectedGender: $_selectedGender");
    print("  - _selectedNationality: $_selectedNationality");
    print("  - pay (기존값 유지): ${widget.recruitmentData['pay']}");
  }

  Future<void> _saveRecruitmentData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse(
          'https://api.itlab.io.kr/corp_career_input3/saveWorkConditions');

      final data = {
        'corpId': widget.corpId,
        'locations': selectedLocations,
        'age': _selectedAge.join(','), // 배열을 쉼표 구분 문자열로 변환
        'gender': _selectedGender,
        'nationality': _selectedNationality,
        // pay 필드는 기존 값 유지 (수정하지 않음)
        'pay': widget.recruitmentData['pay']?.toString() ?? '',
      };

      print('💾 [채용조건] 저장할 데이터: $data');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      print('📡 응답 상태: ${response.statusCode}');
      print('📡 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('채용 조건이 성공적으로 수정되었습니다.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('❌ 저장 실패: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('저장 실패: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(80.0),
        child: TopNavigationBarNomalForm(
          title: '채용 조건 수정',
        ),
      ),
      body: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          color: const Color.fromARGB(255, 255, 253, 253),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "채용 조건 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 지역 선택
              Text('지역 선택',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              CitySelectWrap(
                selectedCities: selectedLocations,
                onChanged: (newList) {
                  setState(() {
                    selectedLocations = newList;
                  });
                },
              ),
              const SizedBox(height: 30),

              // 기업 채용 정보
              Text('기업 채용 정보',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              PopupEmCorpInfo(
                initialGender:
                    _selectedGender.isNotEmpty ? [_selectedGender] : [],
                initialNationality: _selectedNationality.isNotEmpty
                    ? [_mapCodeToNationality(_selectedNationality)]
                    : [],
                initialAge: _selectedAge,
                initialCareer: [], // career는 현재 사용하지 않음
                onChanged: ({
                  required List<String> gender,
                  required List<String> career,
                  required List<String> nationality,
                  required List<String> age,
                }) {
                  setState(() {
                    _selectedGender = gender.isNotEmpty ? gender.first : "";
                    _selectedNationality = nationality.isNotEmpty
                        ? _mapNationalityToCode(nationality.first)
                        : "";
                    _selectedAge = age;
                  });
                },
              ),
              const SizedBox(height: 40),

              // 저장 버튼
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveRecruitmentData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFEAB349),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                      child: _isSaving
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              '저장하기',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
