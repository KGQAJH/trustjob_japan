import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class ProfileEditEducation extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> educationData;

  const ProfileEditEducation({
    Key? key,
    required this.userId,
    required this.educationData,
  }) : super(key: key);

  @override
  State<ProfileEditEducation> createState() => _ProfileEditEducationState();
}

class _ProfileEditEducationState extends State<ProfileEditEducation> {
  final schoolNameController = TextEditingController();
  final durationController = TextEditingController();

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
    durationController.text = widget.educationData['duration'] ?? '';
    selectedLevel = widget.educationData['level'];
    selectedState = widget.educationData['state'];
  }

  @override
  void dispose() {
    schoolNameController.dispose();
    durationController.dispose();
    super.dispose();
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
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

  Future<void> _saveEducationData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url =
          Uri.parse('${AppConfig.apiBaseUrl}/update_user/${widget.userId}');

      final educationList = [
        {
          'level': selectedLevel ?? '',
          'state': selectedState ?? '',
          'school_name': schoolNameController.text.trim(),
          'duration': durationController.text.trim(),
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
          const TopNavigationBarNomalForm(title: "학력 수정"),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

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

                    // 기간
                    TextFormField(
                      controller: durationController,
                      decoration: const InputDecoration(
                        labelText: '기간',
                        hintText: '예: 2018.03 ~ 2022.02',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // 저장 버튼
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveEducationData,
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
