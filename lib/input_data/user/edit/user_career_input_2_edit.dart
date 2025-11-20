import 'package:flutter/material.dart';
import '../../../components/add_frame.dart';
import '../../../components/popup/popup_select_city_1.dart';
import '../../../components/popup/popup_select_job_1.dart';
import '../../../components/popup/popup_work_input.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../components/top_navigation_bar_nomal_form.dart';
import 'package:flutter/services.dart';

class UserCareerInputJobEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> recruitmentData;

  const UserCareerInputJobEdit({
    Key? key,
    required this.userId,
    required this.recruitmentData,
  }) : super(key: key);

  @override
  UserCareerInputJobEditState createState() => UserCareerInputJobEditState();
}

class UserCareerInputJobEditState extends State<UserCareerInputJobEdit> {
  List<String> selectedLocations = []; // 선택된 위치 목록
  List<String> selectedJobs = []; // 선택된 업직종 목록
  List<String> selectedWorkTypes = []; // 선택된 채용 형태 목록

  final periodController = TextEditingController();
  final dateController = TextEditingController();
  final payController = TextEditingController();

  bool _isSaving = false;

  final List<String> workTypeOptions = [
    '정규직',
    '계약직',
    '인턴',
    '아르바이트',
    '프리랜서',
    '파견직',
    '용역직'
  ];

  final List<String> locationOptions = [
    '서울',
    '부산',
    '대구',
    '인천',
    '광주',
    '대전',
    '울산',
    '세종',
    '경기',
    '강원',
    '충북',
    '충남',
    '전북',
    '전남',
    '경북',
    '경남',
    '제주'
  ];

  final List<String> jobOptions = [
    'IT/개발',
    '디자인',
    '마케팅',
    '영업',
    '고객서비스',
    '인사/총무',
    '회계/재무',
    '생산/제조',
    '물류/유통',
    '교육',
    '의료/보건',
    '건설',
    '서비스업',
    '금융',
    '미디어',
    '법무',
    '연구개발',
    '기타'
  ];

  @override
  void initState() {
    super.initState();
    _loadRecruitmentData();
  }

  void _loadRecruitmentData() {
    periodController.text = widget.recruitmentData['period']?.toString() ?? '';
    dateController.text = widget.recruitmentData['date'] ?? '';
    payController.text = widget.recruitmentData['pay']?.toString() ?? '';

    // JSON 문자열을 파싱하여 리스트로 변환
    if (widget.recruitmentData['work_types'] != null) {
      try {
        var workTypes = widget.recruitmentData['work_types'];
        if (workTypes is String) {
          selectedWorkTypes = List<String>.from(jsonDecode(workTypes));
        } else if (workTypes is List) {
          selectedWorkTypes = List<String>.from(workTypes);
        }
      } catch (e) {
        print('work_types 파싱 오류: $e');
      }
    }

    if (widget.recruitmentData['locations'] != null) {
      try {
        var locations = widget.recruitmentData['locations'];
        if (locations is String) {
          selectedLocations = List<String>.from(jsonDecode(locations));
        } else if (locations is List) {
          selectedLocations = List<String>.from(locations);
        }
      } catch (e) {
        print('locations 파싱 오류: $e');
      }
    }

    if (widget.recruitmentData['jobs'] != null) {
      try {
        var jobs = widget.recruitmentData['jobs'];
        if (jobs is String) {
          selectedJobs = List<String>.from(jsonDecode(jobs));
        } else if (jobs is List) {
          selectedJobs = List<String>.from(jobs);
        }
      } catch (e) {
        print('jobs 파싱 오류: $e');
      }
    }
  }

  @override
  void dispose() {
    periodController.dispose();
    dateController.dispose();
    payController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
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
            "${picked.year}.${picked.month.toString().padLeft(2, '0')}.${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  Widget _buildMultiSelectSection({
    required String title,
    required List<String> options,
    required List<String> selectedItems,
    required Function(String) onToggle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((option) {
              final isSelected = selectedItems.contains(option);
              return GestureDetector(
                onTap: () => onToggle(option),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.black : Colors.grey[200],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    option,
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
      ],
    );
  }

  Future<void> _saveRecruitmentData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url =
          Uri.parse('https://api.itlab.io.kr/update_user/${widget.userId}');

      final jobPreferences = {
        'work_types': selectedWorkTypes,
        'locations': selectedLocations,
        'jobs': selectedJobs,
        'period': periodController.text.trim(),
        'date': dateController.text.trim(),
        'pay': payController.text.trim(),
      };

      final data = {
        'jobPreferences': jobPreferences,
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
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('채용 조건이 성공적으로 수정되었습니다.'),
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
                "채용 조건 정보 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 채용 형태
              _buildMultiSelectSection(
                title: '채용 형태',
                options: workTypeOptions,
                selectedItems: selectedWorkTypes,
                onToggle: (option) {
                  setState(() {
                    if (selectedWorkTypes.contains(option)) {
                      selectedWorkTypes.remove(option);
                    } else {
                      selectedWorkTypes.add(option);
                    }
                  });
                },
              ),
              const SizedBox(height: 20),

              // 근무지
              _buildMultiSelectSection(
                title: '희망 근무지',
                options: locationOptions,
                selectedItems: selectedLocations,
                onToggle: (option) {
                  setState(() {
                    if (selectedLocations.contains(option)) {
                      selectedLocations.remove(option);
                    } else {
                      selectedLocations.add(option);
                    }
                  });
                },
              ),
              const SizedBox(height: 20),

              // 직종
              _buildMultiSelectSection(
                title: '희망 직종',
                options: jobOptions,
                selectedItems: selectedJobs,
                onToggle: (option) {
                  setState(() {
                    if (selectedJobs.contains(option)) {
                      selectedJobs.remove(option);
                    } else {
                      selectedJobs.add(option);
                    }
                  });
                },
              ),
              const SizedBox(height: 20),

              // 최소 근무 기간
              TextFormField(
                controller: periodController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: '최소 근무 기간 (개월)',
                  hintText: '예: 6',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              // 출근 가능 날짜
              TextFormField(
                controller: dateController,
                readOnly: true,
                onTap: () => _selectDate(dateController),
                decoration: const InputDecoration(
                  labelText: '출근 가능 날짜',
                  hintText: '예: 2024.01.01',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
              ),
              const SizedBox(height: 20),

              // 희망 연봉
              TextFormField(
                controller: payController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: '희망 연봉 (만원)',
                  hintText: '예: 3000',
                  border: OutlineInputBorder(),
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
