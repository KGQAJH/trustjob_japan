import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/popup/popup_work_type.dart';
import '../../components/popup/popup_work_input_1.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class UserWorkTypeEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> workTypeData;

  const UserWorkTypeEdit({
    Key? key,
    required this.userId,
    required this.workTypeData,
  }) : super(key: key);

  @override
  UserWorkTypeEditState createState() => UserWorkTypeEditState();
}

class UserWorkTypeEditState extends State<UserWorkTypeEdit> {
  bool _isDialogOpen = false;
  Set<String> selectedWorkTypes = {}; // 선택된 근무 형태 저장
  String _selectedWorkPeriod = "";
  String _selectedWorkDate = "";
  String _selectedWorkPay = "";
  bool _isSaving = false;

  Map<String, String> _workingConditions = {
    "근무기간": "",
    "근무일시": "",
    "급여": "",
  };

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
    _loadWorkTypeData();
  }

  void _loadWorkTypeData() {
    setState(() {
      selectedWorkTypes =
          Set<String>.from(parseList(widget.workTypeData['work_types']));

      _selectedWorkPeriod = widget.workTypeData['period']?.toString() ?? "";
      String rawDate = widget.workTypeData['date']?.toString() ?? "";
      _selectedWorkDate =
          rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      _selectedWorkPay = widget.workTypeData['pay']?.toString() ?? "";

      // 작업 조건 업데이트
      _workingConditions = {
        "근무기간": _selectedWorkPeriod,
        "근무일시": _selectedWorkDate,
        "급여": _selectedWorkPay.isNotEmpty ? "${_selectedWorkPay}만원" : "",
      };
    });

    print("🔍 [_loadWorkTypeData] 로드된 데이터:");
    print("  - selectedWorkTypes: $selectedWorkTypes");
    print("  - _selectedWorkPeriod: $_selectedWorkPeriod");
    print("  - _selectedWorkDate: $_selectedWorkDate");
    print("  - _selectedWorkPay: $_selectedWorkPay");
  }

  Future<void> _saveWorkTypeData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url =
          Uri.parse('https://api.itlab.io.kr/user_career_input2/saveJobData');

      final Map<String, dynamic> jobData = {
        'userId': widget.userId,
      };

      if (selectedWorkTypes.isNotEmpty) {
        jobData['workTypes'] = selectedWorkTypes.toList();
      }

      // 근무 조건(기간·날짜·급여)도 값이 하나라도 있으면 포함
      final wc = <String, dynamic>{};
      if (_selectedWorkPeriod.isNotEmpty) wc['period'] = _selectedWorkPeriod;
      if (_selectedWorkDate.isNotEmpty) wc['date'] = _selectedWorkDate;
      if (_selectedWorkPay.isNotEmpty) wc['pay'] = _selectedWorkPay;
      if (wc.isNotEmpty) jobData['workingConditions'] = wc;

      print('💾 [근무형태] 저장할 데이터: $jobData');

      final response = await http.post(
        url,
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(jobData),
      );

      print('📡 응답 상태: ${response.statusCode}');
      print('📡 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('근무 형태 및 조건이 성공적으로 수정되었습니다.'),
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
          title: '근무 형태 및 조건 수정',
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
                "근무 형태 및 조건 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 근무 형태 및 조건 설정
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    WorkInputtypedWrap(
                      initialWorkTypes: selectedWorkTypes.toList(),
                      onChanged: ({required List<String> workType}) {
                        setState(() {
                          selectedWorkTypes = workType.toSet();
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    WorkInputUnifiedWrap(
                      initialPeriod: _selectedWorkPeriod,
                      initialDate: _selectedWorkDate,
                      initialPay: _selectedWorkPay,
                      onChanged: ({
                        required List<String> workPeriods,
                        required List<String> startDates,
                        required List<String> salaries,
                      }) {
                        setState(() {
                          _selectedWorkPeriod =
                              workPeriods.isNotEmpty ? workPeriods.first : "";
                          _selectedWorkDate =
                              startDates.isNotEmpty ? startDates.first : "";
                          _selectedWorkPay =
                              salaries.isNotEmpty ? salaries.first : "";

                          // 작업 조건 업데이트
                          _workingConditions = {
                            "근무기간": _selectedWorkPeriod,
                            "근무일시": _selectedWorkDate,
                            "급여": _selectedWorkPay.isNotEmpty
                                ? "${_selectedWorkPay}만원"
                                : "",
                          };
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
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
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveWorkTypeData,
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
