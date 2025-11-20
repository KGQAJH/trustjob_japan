import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/add_frame.dart';
import '../../components/popup/popup_work_input_2.dart';
import '../../components/popup/popup_work_type.dart';
import '../../components/popup/popup_select_job_1.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CorpCareerInputRecruitmentDetailsEdit extends StatefulWidget {
  final String corpId;
  final Map<String, dynamic> recruitmentData;

  const CorpCareerInputRecruitmentDetailsEdit({
    Key? key,
    required this.corpId,
    required this.recruitmentData,
  }) : super(key: key);

  @override
  CorpCareerInputRecruitmentDetailsEditState createState() =>
      CorpCareerInputRecruitmentDetailsEditState();
}

class CorpCareerInputRecruitmentDetailsEditState
    extends State<CorpCareerInputRecruitmentDetailsEdit> {
  bool _isSaving = false;

  bool _isDialogOpen = false;

  // 각 섹션별 선택 상태
  List<String> selectedJobs = []; // 선택된 업직종 목록
  Set<String> selectedWorkTypes = {}; // 선택된 근무 형태 저장
  String _selectedWorkPeriod = "";
  String _selectedWorkDate = "";
  String _selectedWorkPay = "";
  String _selectedCareer = "";

  final TextEditingController _payController = TextEditingController();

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
                if (item is String &&
                    item.startsWith('[') &&
                    item.endsWith(']')) {
                  final decoded = jsonDecode(item);
                  return decoded is List ? decoded : [item];
                }
              } catch (_) {}
              return [item];
            })
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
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
      selectedJobs = parseList(widget.recruitmentData['jobs']);
      selectedWorkTypes =
          Set<String>.from(parseList(widget.recruitmentData['work_types']));

      _selectedWorkPeriod = widget.recruitmentData['period'] ?? "";
      String rawDate = widget.recruitmentData['date']?.toString() ?? "";
      _selectedWorkDate =
          rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      _selectedWorkPay = widget.recruitmentData['pay']?.toString() ?? "";
      _selectedCareer = widget.recruitmentData['career']?.toString() ?? "";
      _payController.text = widget.recruitmentData['pay']?.toString() ?? '';
    });
  }

  Future<void> _saveRecruitmentData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse(
          'https://api.itlab.io.kr/corp_career_input3/saveWorkConditions');

      final data = {
        'corpId': widget.corpId,
        'jobs': selectedJobs,
        'work_types': selectedWorkTypes.toList(),
        'period': _selectedWorkPeriod,
        'date': _selectedWorkDate,
        'pay': _selectedWorkPay,
        'career': _selectedCareer,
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
          title: '채용 상세조건 수정',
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
                "채용 상세조건 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 업직종 선택 (원본 GUI)
              Text('업종 선택',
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
              const SizedBox(height: 30),

              // 본문 - 원본 GUI 사용
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    WorkInputtypedWrap(
                      onChanged: ({required List<String> workType}) {
                        setState(() {
                          selectedWorkTypes = workType.toSet();
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    WorkInputUnified2Wrap(
                      onChanged: ({
                        required List<String> workPeriods,
                        required List<String> startDates,
                        required List<String> salaries,
                        required List<String> career,
                      }) {
                        setState(() {
                          _selectedWorkPeriod =
                              workPeriods.isNotEmpty ? workPeriods.first : "";
                          _selectedWorkDate =
                              startDates.isNotEmpty ? startDates.first : "";
                          _selectedWorkPay =
                              salaries.isNotEmpty ? salaries.first : "";
                          _selectedCareer =
                              career.isNotEmpty ? career.first : "";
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
