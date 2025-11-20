import 'package:flutter/material.dart';
import '../../../components/top_navigation_bar_nomal_form.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class UserCareerBasicStateEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> personalData;

  const UserCareerBasicStateEdit({
    Key? key,
    required this.userId,
    required this.personalData,
  }) : super(key: key);

  @override
  UserCareerBasicStateEditState createState() =>
      UserCareerBasicStateEditState();
}

class UserCareerBasicStateEditState extends State<UserCareerBasicStateEdit> {
  bool _isSaving = false;

  // 각 섹션별 선택 상태
  List<String> selectedSmoke = [];
  List<String> selectedDrunk = [];
  List<String> selectedReligion = [];
  List<String> selectedSpecialty = [];

  @override
  void initState() {
    super.initState();
    _loadPersonalData();
  }

  void _loadPersonalData() {
    // 기존 데이터 로드
    if (widget.personalData['smoke'] != null) {
      try {
        var smoke = widget.personalData['smoke'];
        if (smoke is String) {
          if (smoke.startsWith('[') && smoke.endsWith(']')) {
            selectedSmoke = List<String>.from(jsonDecode(smoke));
          } else if (smoke.isNotEmpty) {
            selectedSmoke =
                smoke.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (smoke is List) {
          selectedSmoke = List<String>.from(smoke);
        }
      } catch (e) {
        print('smoke 파싱 오류: $e');
      }
    }

    if (widget.personalData['drunk'] != null) {
      try {
        var drunk = widget.personalData['drunk'];
        if (drunk is String) {
          if (drunk.startsWith('[') && drunk.endsWith(']')) {
            selectedDrunk = List<String>.from(jsonDecode(drunk));
          } else if (drunk.isNotEmpty) {
            selectedDrunk =
                drunk.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (drunk is List) {
          selectedDrunk = List<String>.from(drunk);
        }
      } catch (e) {
        print('drunk 파싱 오류: $e');
      }
    }

    if (widget.personalData['religion'] != null) {
      try {
        var religion = widget.personalData['religion'];
        if (religion is String) {
          if (religion.startsWith('[') && religion.endsWith(']')) {
            selectedReligion = List<String>.from(jsonDecode(religion));
          } else if (religion.isNotEmpty) {
            selectedReligion =
                religion.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (religion is List) {
          selectedReligion = List<String>.from(religion);
        }
      } catch (e) {
        print('religion 파싱 오류: $e');
      }
    }

    if (widget.personalData['specialty'] != null) {
      try {
        var specialty = widget.personalData['specialty'];
        if (specialty is String) {
          if (specialty.startsWith('[') && specialty.endsWith(']')) {
            selectedSpecialty = List<String>.from(jsonDecode(specialty));
          } else if (specialty.isNotEmpty) {
            selectedSpecialty =
                specialty.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (specialty is List) {
          selectedSpecialty = List<String>.from(specialty);
        }
      } catch (e) {
        print('specialty 파싱 오류: $e');
      }
    }
  }

  Future<void> _savePersonalData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse(
          'https://api.itlab.io.kr/user_career_input3/saveKeywordData');

      final data = {
        'userId': widget.userId,
        'smoke': selectedSmoke.join(','),
        'drunk': selectedDrunk.join(','),
        'religion': selectedReligion.join(','),
        'specialty': selectedSpecialty.join(','),
      };

      print('💾 [개인특성] 저장할 데이터: $data');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      print('📡 응답 상태: ${response.statusCode}');
      print('📡 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        // 서버가 { "ok": true, "message": "저장 완료" } 형태를 주므로 ok/success 모두 허용
        final bool isOk =
            (responseData['success'] == true) || (responseData['ok'] == true);
        if (isOk) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('개인특성 정보가 성공적으로 수정되었습니다.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        } else {
          final msg = responseData['message']?.toString() ?? '저장 실패';
          throw Exception(msg);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(80.0),
        child: TopNavigationBarNomalForm(
          title: '개인특성 수정',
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
                '개인특성 정보 수정',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 흡연 선택
              _buildMultiSelectSection(
                title: '흡연',
                options: ['흡연', '비흡연', '가끔 흡연'],
                selectedItems: selectedSmoke,
                onToggle: (option) {
                  setState(() {
                    selectedSmoke.clear();
                    selectedSmoke.add(option);
                  });
                },
              ),
              const SizedBox(height: 20),

              // 음주 선택
              _buildMultiSelectSection(
                title: '음주',
                options: ['음주', '금주', '가끔 음주'],
                selectedItems: selectedDrunk,
                onToggle: (option) {
                  setState(() {
                    selectedDrunk.clear();
                    selectedDrunk.add(option);
                  });
                },
              ),
              const SizedBox(height: 20),

              // 종교 선택
              _buildMultiSelectSection(
                title: '종교',
                options: ['종교 없음', '기독교', '천주교', '불교', '기타'],
                selectedItems: selectedReligion,
                onToggle: (option) {
                  setState(() {
                    selectedReligion.clear();
                    selectedReligion.add(option);
                  });
                },
              ),
              const SizedBox(height: 20),

              // 특기 선택
              _buildMultiSelectSection(
                title: '특기',
                options: [
                  '커뮤니케이션',
                  '문제 해결 능력',
                  '팀워크/협업',
                  '빠른 학습 능력',
                  '리더십',
                  '시간 관리',
                  '멀티태스킹',
                  '문서 작성',
                  '프레젠테이션/발표',
                  '서비스 마인드',
                  '외국어 능력',
                  '데이터 분석',
                  '디자인 툴 활용',
                  'SNS·콘텐츠 제작',
                  '마케팅 감각',
                  '협상·세일즈 스킬',
                  '창의적인 아이디어',
                  '분석적 사고',
                  '통계 해석',
                  '스트레스 관리',
                  '긍정 마인드',
                  '글로벌 이해',
                ],
                selectedItems: selectedSpecialty,
                onToggle: (option) {
                  setState(() {
                    if (selectedSpecialty.contains(option)) {
                      selectedSpecialty.remove(option);
                    } else {
                      selectedSpecialty.add(option);
                    }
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
                      onPressed: _isSaving ? null : _savePersonalData,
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
