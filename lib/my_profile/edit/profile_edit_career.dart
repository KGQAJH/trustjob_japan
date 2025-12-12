import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class ProfileEditCareer extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> careerData;

  const ProfileEditCareer({
    Key? key,
    required this.userId,
    required this.careerData,
  }) : super(key: key);

  @override
  State<ProfileEditCareer> createState() => _ProfileEditCareerState();
}

class _ProfileEditCareerState extends State<ProfileEditCareer> {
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
      final url =
          Uri.parse('${AppConfig.apiBaseUrl}/update_user/${widget.userId}');

      final careerList = [
        {
          'company': companyController.text.trim(),
          'task': taskController.text.trim(),
          'duration': durationController.text.trim(),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('저장 실패: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const SizedBox(height: 30),
          const TopNavigationBarNomalForm(title: "경력 수정"),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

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
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveCareerData,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                        ),
                        child: _isSaving
                            ? SizedBox(
                                width: 40,
                                height: 40,
                                child: Lottie.asset(
                                  'assets/lottie/loading_ui.json',
                                  fit: BoxFit.contain,
                                ),
                              )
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}
