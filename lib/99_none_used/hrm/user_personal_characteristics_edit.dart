import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class UserPersonalCharacteristicsEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> personalData;

  const UserPersonalCharacteristicsEdit({
    Key? key,
    required this.userId,
    required this.personalData,
  }) : super(key: key);

  @override
  UserPersonalCharacteristicsEditState createState() =>
      UserPersonalCharacteristicsEditState();
}

class UserPersonalCharacteristicsEditState
    extends State<UserPersonalCharacteristicsEdit> {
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

  Widget _buildButtonGroup({
    required String title,
    required List<String> options,
    required List<String> selectedValues,
    required Function(String) onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final isSelected = selectedValues.contains(option);
            return GestureDetector(
              onTap: () => onTap(option),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color:
                      isSelected ? Color.fromARGB(255, 0, 0, 0) : Colors.white,
                  border: Border.all(
                    color:
                        isSelected ? Color.fromARGB(255, 0, 0, 0) : Colors.grey,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  option,
                  style: TextStyle(
                    fontSize: 12,
                    color: isSelected
                        ? Colors.white
                        : Color.fromARGB(255, 0, 0, 0),
                  ),
                ),
              ),
            );
          }).toList(),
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

              // 본문 - 원본 GUI 스타일 사용
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    // 흡연
                    _buildButtonGroup(
                      title: '흡연',
                      options: ['흡연', '비흡연', '가끔 흡연'],
                      selectedValues: selectedSmoke,
                      onTap: (option) {
                        setState(() {
                          selectedSmoke.clear();
                          selectedSmoke.add(option);
                        });
                      },
                    ),
                    const SizedBox(height: 30),

                    // 음주
                    _buildButtonGroup(
                      title: '음주',
                      options: ['음주', '금주', '가끔 음주'],
                      selectedValues: selectedDrunk,
                      onTap: (option) {
                        setState(() {
                          selectedDrunk.clear();
                          selectedDrunk.add(option);
                        });
                      },
                    ),
                    const SizedBox(height: 30),

                    // 종교
                    _buildButtonGroup(
                      title: '종교',
                      options: ['종교 없음', '기독교', '천주교', '불교', '기타'],
                      selectedValues: selectedReligion,
                      onTap: (option) {
                        setState(() {
                          selectedReligion.clear();
                          selectedReligion.add(option);
                        });
                      },
                    ),
                    const SizedBox(height: 30),

                    // 특기
                    _buildButtonGroup(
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
                      selectedValues: selectedSpecialty,
                      onTap: (option) {
                        setState(() {
                          if (selectedSpecialty.contains(option)) {
                            selectedSpecialty.remove(option);
                          } else {
                            selectedSpecialty.add(option);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 50),
                  ],
                ),
              ),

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
