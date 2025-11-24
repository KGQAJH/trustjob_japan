import 'package:flutter/material.dart';
import '../../../components/top_navigation_bar_nomal_form.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class UserEducationInputEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> educationData;

  const UserEducationInputEdit({
    Key? key,
    required this.userId,
    required this.educationData,
  }) : super(key: key);

  @override
  State<UserEducationInputEdit> createState() => _UserEducationInputEditState();
}

class _UserEducationInputEditState extends State<UserEducationInputEdit> {
  final schoolNameController = TextEditingController();
  final startDateController = TextEditingController();
  final endDateController = TextEditingController();

  String? selectedLevel;
  String? selectedState;
  bool _isSaving = false;

  final List<String> educationLevels = [
    '고등학교',
    '전문대학교',
    '대학교',
    '대학원(석사)',
    '대학원(박사)',
  ];

  final List<String> educationStates = [
    '졸업',
    '졸업 예정',
    '재학',
    '휴학',
    '중퇴',
    '수료',
  ];

  @override
  void initState() {
    super.initState();
    _loadEducationData();
  }

  void _loadEducationData() {
    schoolNameController.text = widget.educationData['school_name'] ?? '';
    
    // level이 리스트에 있는지 확인
    final levelValue = widget.educationData['level'];
    if (levelValue != null && educationLevels.contains(levelValue)) {
      selectedLevel = levelValue;
    } else {
      // "대학원"을 "대학원(석사)"로 매핑 (서버 데이터 호환성)
      if (levelValue == '대학원') {
        selectedLevel = '대학원(석사)';
      } else {
        selectedLevel = null;
      }
    }
    
    // state가 리스트에 있는지 확인
    final stateValue = widget.educationData['state'];
    if (stateValue != null && educationStates.contains(stateValue)) {
      selectedState = stateValue;
    } else {
      selectedState = null;
    }

    // 기존 기간 데이터 파싱 (예: "2018.03 ~ 2022.02")
    String duration = widget.educationData['duration'] ?? '';
    if (duration.contains('~')) {
      List<String> dates = duration.split('~');
      if (dates.length == 2) {
        startDateController.text = dates[0].trim();
        endDateController.text = dates[1].trim();
      }
    }
  }

  @override
  void dispose() {
    schoolNameController.dispose();
    startDateController.dispose();
    endDateController.dispose();
    super.dispose();
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    // value가 items 리스트에 있는지 확인, 없으면 null로 설정
    final validValue = (value != null && items.contains(value)) ? value : null;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: validValue,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
          items: items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item),
            );
          }).toList(),
          onChanged: onChanged,
          hint: Text('$label을 선택하세요'),
        ),
      ],
    );
  }

  Future<void> _selectDate(TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime(2030),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.blue,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
              secondary: Colors.blue,
              onSecondary: Colors.white,
            ),
            dialogBackgroundColor: Colors.white,
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.blue,
                textStyle:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaleFactor: 1.0,
            ),
            child: Container(
              height: MediaQuery.of(context).size.height * 0.6,
              child: child!,
            ),
          ),
        );
      },
    );
    if (picked != null) {
      setState(() {
        controller.text =
            "${picked.year}.${picked.month.toString().padLeft(2, '0')}";
      });
    }
  }

  Future<void> _saveEducationData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url =
          Uri.parse('https://api.itlab.io.kr/update_user/${widget.userId}');

      // 시작일과 종료일을 합쳐서 기간 문자열 생성
      String duration = '';
      if (startDateController.text.isNotEmpty &&
          endDateController.text.isNotEmpty) {
        duration =
            '${startDateController.text.trim()} ~ ${endDateController.text.trim()}';
      } else if (startDateController.text.isNotEmpty) {
        duration = startDateController.text.trim();
      }

      final educationList = [
        {
          'level': selectedLevel ?? '',
          'state': selectedState ?? '',
          'school_name': schoolNameController.text.trim(),
          'duration': duration,
        }
      ];

      final data = {
        'educationList': educationList,
      };

      print('💾 [학력] 저장할 데이터: $data');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      print('📡 응답 상태: ${response.statusCode}');
      print('📡 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('학력 정보가 성공적으로 수정되었습니다.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        } else {
          throw Exception(responseData['message'] ?? '저장 실패');
        }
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
          title: '학력 수정',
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
                "학력 정보 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 최종 학력
              _buildDropdown(
                label: '최종 학력',
                value: selectedLevel,
                items: educationLevels,
                onChanged: (value) {
                  setState(() => selectedLevel = value);
                },
              ),
              const SizedBox(height: 20),

              // 상태
              _buildDropdown(
                label: '상태',
                value: selectedState,
                items: educationStates,
                onChanged: (value) {
                  setState(() => selectedState = value);
                },
              ),
              const SizedBox(height: 20),

              // 학교명
              TextFormField(
                controller: schoolNameController,
                decoration: const InputDecoration(
                  labelText: '학교명',
                  hintText: '학교명을 입력하세요',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              // 입학 년월
              TextFormField(
                controller: startDateController,
                readOnly: true,
                onTap: () => _selectDate(startDateController),
                decoration: const InputDecoration(
                  labelText: '입학 년월',
                  hintText: '예: 2018.03',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
              ),
              const SizedBox(height: 20),

              // 졸업 년월
              TextFormField(
                controller: endDateController,
                readOnly: true,
                onTap: () => _selectDate(endDateController),
                decoration: const InputDecoration(
                  labelText: '졸업 년월',
                  hintText: '예: 2022.02',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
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
                      child: const Text("취소"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveEducationData,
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
