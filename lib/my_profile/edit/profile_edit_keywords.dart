import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class ProfileEditKeywords extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> keywordsData;

  const ProfileEditKeywords({
    Key? key,
    required this.userId,
    required this.keywordsData,
  }) : super(key: key);

  @override
  State<ProfileEditKeywords> createState() => _ProfileEditKeywordsState();
}

class _ProfileEditKeywordsState extends State<ProfileEditKeywords> {
  final selfIntroController = TextEditingController();

  List<String> selectedJobExperience = [];
  List<String> selectedMbti = [];
  List<String> selectedAppealStatus = [];
  bool _isSaving = false;

  final List<String> jobExperienceOptions = [
    '웹 개발',
    '앱 개발',
    '게임 개발',
    'AI/ML',
    '데이터 분석',
    '디자인',
    '마케팅',
    '영업',
    '고객 서비스',
    '기획',
    '운영',
    '회계',
    '인사',
    '총무',
    '물류',
    '제조',
    '서비스업',
    '기타'
  ];

  final List<String> mbtiOptions = [
    'INTJ',
    'INTP',
    'ENTJ',
    'ENTP',
    'INFJ',
    'INFP',
    'ENFJ',
    'ENFP',
    'ISTJ',
    'ISFJ',
    'ESTJ',
    'ESFJ',
    'ISTP',
    'ISFP',
    'ESTP',
    'ESFP'
  ];

  final List<String> appealStatusOptions = [
    '성실함',
    '적극적',
    '창의적',
    '꼼꼼함',
    '리더십',
    '협업 능력',
    '문제 해결 능력',
    '학습 능력',
    '커뮤니케이션',
    '시간 관리',
    '책임감',
    '열정적',
    '친화력',
    '전문성'
  ];

  @override
  void initState() {
    super.initState();
    _loadKeywordsData();
  }

  void _loadKeywordsData() {
    selfIntroController.text = widget.keywordsData['self_intro'] ?? '';

    // JSON 문자열을 파싱하여 리스트로 변환
    if (widget.keywordsData['job_experience'] != null) {
      try {
        var jobExp = widget.keywordsData['job_experience'];
        if (jobExp is String) {
          selectedJobExperience = List<String>.from(jsonDecode(jobExp));
        } else if (jobExp is List) {
          selectedJobExperience = List<String>.from(jobExp);
        }
      } catch (e) {
        print('job_experience 파싱 오류: $e');
      }
    }

    if (widget.keywordsData['mbti'] != null) {
      try {
        var mbti = widget.keywordsData['mbti'];
        if (mbti is String) {
          selectedMbti = List<String>.from(jsonDecode(mbti));
        } else if (mbti is List) {
          selectedMbti = List<String>.from(mbti);
        }
      } catch (e) {
        print('mbti 파싱 오류: $e');
      }
    }

    if (widget.keywordsData['appeal_status'] != null) {
      try {
        var appeal = widget.keywordsData['appeal_status'];
        if (appeal is String) {
          selectedAppealStatus = List<String>.from(jsonDecode(appeal));
        } else if (appeal is List) {
          selectedAppealStatus = List<String>.from(appeal);
        }
      } catch (e) {
        print('appeal_status 파싱 오류: $e');
      }
    }
  }

  @override
  void dispose() {
    selfIntroController.dispose();
    super.dispose();
  }

  Widget _buildMultiSelectSection({
    required String title,
    required List<String> options,
    required List<String> selectedItems,
    required Function(String) onToggle,
    int maxSelections = 5,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Text(
              '(${selectedItems.length}/$maxSelections)',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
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
              final canSelect =
                  selectedItems.length < maxSelections || isSelected;

              return GestureDetector(
                onTap: canSelect ? () => onToggle(option) : null,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.black
                        : canSelect
                            ? Colors.grey[200]
                            : Colors.grey[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    option,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : canSelect
                              ? Colors.black
                              : Colors.grey[400],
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

  Future<void> _saveKeywordsData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url =
          Uri.parse('${AppConfig.apiBaseUrl}/update_user/${widget.userId}');

      final keywords = {
        'job_experience': selectedJobExperience,
        'mbti': selectedMbti,
        'appeal_status': selectedAppealStatus,
        'self_intro': selfIntroController.text.trim(),
      };

      final data = {
        'keywords': keywords,
      };

      print('💾 [키워드] 저장할 데이터: $data');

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
              content: Text('키워드 정보가 성공적으로 수정되었습니다.'),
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
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const SizedBox(height: 30),
          const TopNavigationBarNomalForm(title: "키워드 수정"),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    // 기술/경험
                    _buildMultiSelectSection(
                      title: '기술/경험',
                      options: jobExperienceOptions,
                      selectedItems: selectedJobExperience,
                      maxSelections: 5,
                      onToggle: (option) {
                        setState(() {
                          if (selectedJobExperience.contains(option)) {
                            selectedJobExperience.remove(option);
                          } else if (selectedJobExperience.length < 5) {
                            selectedJobExperience.add(option);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 20),

                    // MBTI
                    _buildMultiSelectSection(
                      title: 'MBTI',
                      options: mbtiOptions,
                      selectedItems: selectedMbti,
                      maxSelections: 1,
                      onToggle: (option) {
                        setState(() {
                          if (selectedMbti.contains(option)) {
                            selectedMbti.remove(option);
                          } else {
                            selectedMbti.clear();
                            selectedMbti.add(option);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 20),

                    // 강점
                    _buildMultiSelectSection(
                      title: '강점',
                      options: appealStatusOptions,
                      selectedItems: selectedAppealStatus,
                      maxSelections: 3,
                      onToggle: (option) {
                        setState(() {
                          if (selectedAppealStatus.contains(option)) {
                            selectedAppealStatus.remove(option);
                          } else if (selectedAppealStatus.length < 3) {
                            selectedAppealStatus.add(option);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 20),

                    // 자기소개
                    TextFormField(
                      controller: selfIntroController,
                      maxLines: 5,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: '자기소개',
                        hintText: '자신을 소개하는 글을 작성해주세요.',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 40),

                    // 저장 버튼
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveKeywordsData,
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
