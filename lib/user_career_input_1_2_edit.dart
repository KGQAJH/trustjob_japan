import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form.dart';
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
  final durationController = TextEditingController();

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCareerData();
  }

  void _loadCareerData() {
    companyController.text = widget.careerData['company'] ?? '';
    taskController.text = widget.careerData['task'] ?? '';
    durationController.text = widget.careerData['duration'] ?? '';
  }

  @override
  void dispose() {
    companyController.dispose();
    taskController.dispose();
    durationController.dispose();
    super.dispose();
  }

  Future<void> _saveCareerData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse('http://15.165.253.125:3000/update_user/${widget.userId}');

      final careerList = [{
        'company': companyController.text.trim(),
        'task': taskController.text.trim(),
        'duration': durationController.text.trim(),
      }];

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
        preferredSize: Size.fromHeight(60.0),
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

              // 근무 기간
              TextFormField(
                controller: durationController,
                decoration: const InputDecoration(
                  labelText: '근무 기간',
                  hintText: '예: 2020.01 ~ 2023.12',
                  border: OutlineInputBorder(),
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
                        backgroundColor: Colors.black,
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