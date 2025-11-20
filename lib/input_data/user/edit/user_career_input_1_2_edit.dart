import 'package:flutter/material.dart';
import '../../../components/top_navigation_bar_nomal_form.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class UserCareerInputEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> careerData;

  const UserCareerInputEdit({
    Key? key,
    required this.userId,
    required this.careerData,
  }) : super(key: key);

  @override
  State<UserCareerInputEdit> createState() => _UserCareerInputEditState();
}

class _UserCareerInputEditState extends State<UserCareerInputEdit> {
  final companyController = TextEditingController();
  final taskController = TextEditingController();
  final startDateController = TextEditingController();
  final endDateController = TextEditingController();

  bool _isSaving = false;
  bool _isCurrentJob = false;

  @override
  void initState() {
    super.initState();
    _loadCareerData();
  }

  void _loadCareerData() {
    companyController.text = widget.careerData['company'] ?? '';
    taskController.text = widget.careerData['task'] ?? '';

    // 기존 기간 데이터 파싱 (예: "2020.01 ~ 2023.12" 또는 "2020.01 ~ 재직 중")
    String duration = widget.careerData['duration'] ?? '';
    if (duration.contains('재직 중')) {
      _isCurrentJob = true;
      String startDate = duration.split('~')[0].trim();
      startDateController.text = startDate;
    } else if (duration.contains('~')) {
      List<String> dates = duration.split('~');
      if (dates.length == 2) {
        startDateController.text = dates[0].trim();
        endDateController.text = dates[1].trim();
      }
    }
  }

  @override
  void dispose() {
    companyController.dispose();
    taskController.dispose();
    startDateController.dispose();
    endDateController.dispose();
    super.dispose();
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

  Future<void> _saveCareerData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url =
          Uri.parse('https://api.itlab.io.kr/update_user/${widget.userId}');

      // 시작일과 종료일을 합쳐서 기간 문자열 생성
      String duration = '';
      if (startDateController.text.isNotEmpty) {
        if (_isCurrentJob) {
          duration = '${startDateController.text.trim()} ~ 재직 중';
        } else if (endDateController.text.isNotEmpty) {
          duration =
              '${startDateController.text.trim()} ~ ${endDateController.text.trim()}';
        } else {
          duration = startDateController.text.trim();
        }
      }

      final careerList = [
        {
          'company': companyController.text.trim(),
          'task': taskController.text.trim(),
          'duration': duration,
        }
      ];

      final data = {
        'careerList': careerList,
      };

      print('💾 [경력] 저장할 데이터: $data');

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
              content: Text('경력 정보가 성공적으로 수정되었습니다.'),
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
          title: '경력 수정',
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
                "경력 정보 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 회사명
              TextFormField(
                controller: companyController,
                decoration: const InputDecoration(
                  labelText: '회사명',
                  hintText: '회사명을 입력하세요',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              // 담당 업무/직책
              TextFormField(
                controller: taskController,
                decoration: const InputDecoration(
                  labelText: '담당 업무/직책',
                  hintText: '담당 업무나 직책을 입력하세요',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              // 입사 년월
              TextFormField(
                controller: startDateController,
                readOnly: true,
                onTap: () => _selectDate(startDateController),
                decoration: const InputDecoration(
                  labelText: '입사 년월',
                  hintText: '예: 2020.01',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
              ),
              const SizedBox(height: 20),

              // 재직 중 체크박스
              CheckboxListTile(
                title: const Text('현재 재직 중'),
                value: _isCurrentJob,
                onChanged: (bool? value) {
                  setState(() {
                    _isCurrentJob = value ?? false;
                    if (_isCurrentJob) {
                      endDateController.clear();
                    }
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: 10),

              // 퇴사 년월 (재직 중이 아닐 때만 표시)
              if (!_isCurrentJob)
                TextFormField(
                  controller: endDateController,
                  readOnly: true,
                  onTap: () => _selectDate(endDateController),
                  decoration: const InputDecoration(
                    labelText: '퇴사 년월',
                    hintText: '예: 2023.12',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                ),
              const SizedBox(height: 40),

              // 안내 텍스트
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '경력이 없는 경우 "신입" 또는 "경력 없음"으로 입력해주세요.',
                        style: TextStyle(
                          color: Colors.blue[800],
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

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
                      onPressed: _isSaving ? null : _saveCareerData,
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
