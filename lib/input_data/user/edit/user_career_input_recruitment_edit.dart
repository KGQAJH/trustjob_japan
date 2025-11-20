import 'package:flutter/material.dart';
import '../../../components/top_navigation_bar_nomal_form.dart';
import '../../../components/popup/popup_select_city_1.dart';
import '../../../components/popup/popup_select_job_1.dart';
import '../../../components/popup/popup_work_input_1.dart';
import '../../../components/popup/popup_work_type.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class UserCareerInputRecruitmentEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> recruitmentData;

  const UserCareerInputRecruitmentEdit({
    Key? key,
    required this.userId,
    required this.recruitmentData,
  }) : super(key: key);

  @override
  UserCareerInputRecruitmentEditState createState() =>
      UserCareerInputRecruitmentEditState();
}

class UserCareerInputRecruitmentEditState
    extends State<UserCareerInputRecruitmentEdit> {
  bool _isSaving = false;
  bool _isDialogOpen = false;

  // 각 섹션별 선택 상태
  List<String> selectedLocations = []; // 선택된 위치 목록
  List<String> selectedJobs = []; // 선택된 직종 목록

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
        return raw
            .expand((item) {
              try {
                // 이중 인코딩된 항목 처리: '["정규직"]' 같은 것
                final decoded = jsonDecode(item);
                if (decoded is List) {
                  return decoded;
                } else {
                  return [decoded.toString()];
                }
              } catch (_) {
                return [item.toString()];
              }
            })
            .map((e) => e.toString().trim())
            .toList();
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
      selectedJobs = parseList(widget.recruitmentData['jobs']);
    });

    print("🔍 [_loadRecruitmentData] 로드된 데이터:");
    print("  - selectedLocations: $selectedLocations");
    print("  - selectedJobs: $selectedJobs");
  }

  Future<void> _saveRecruitmentData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url =
          Uri.parse('https://api.itlab.io.kr/user_career_input2/saveJobData');

      final data = {
        'userId': widget.userId,
        'locations': selectedLocations,
        'jobs': selectedJobs,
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

              // 직종 선택
              Text('직종 선택',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              JobSelectWrap(
                selectedJobs: selectedJobs,
                onChanged: (newList) {
                  setState(() {
                    selectedJobs = newList;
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
