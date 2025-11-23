import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/popup/popup_work_input_1.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class UserWorkConditionsEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> workConditionsData;

  const UserWorkConditionsEdit({
    Key? key,
    required this.userId,
    required this.workConditionsData,
  }) : super(key: key);

  @override
  UserWorkConditionsEditState createState() => UserWorkConditionsEditState();
}

class UserWorkConditionsEditState extends State<UserWorkConditionsEdit> {
  bool _isDialogOpen = false;
  String _selectedWorkPeriod = "";
  String _selectedWorkDate = "";
  String _selectedWorkPay = "";
  bool _isSaving = false;

  Map<String, String> _workingConditions = {
    "근무기간": "",
    "근무일시": "",
    "급여": "",
  };

  @override
  void initState() {
    super.initState();
    _loadWorkConditionsData();
  }

  void _loadWorkConditionsData() {
    setState(() {
      _selectedWorkPeriod =
          widget.workConditionsData['period']?.toString() ?? "";
      String rawDate = widget.workConditionsData['date']?.toString() ?? "";
      _selectedWorkDate =
          rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      _selectedWorkPay = widget.workConditionsData['pay']?.toString() ?? "";

      // 작업 조건 업데이트
      _workingConditions = {
        "근무기간": _selectedWorkPeriod,
        "근무일시": _selectedWorkDate,
        "급여": _selectedWorkPay.isNotEmpty ? "${_selectedWorkPay}만원" : "",
      };
    });

    print("🔍 [_loadWorkConditionsData] 로드된 데이터:");
    print("  - _selectedWorkPeriod: $_selectedWorkPeriod");
    print("  - _selectedWorkDate: $_selectedWorkDate");
    print("  - _selectedWorkPay: $_selectedWorkPay");
  }

  Future<void> _saveWorkConditionsData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse(
          'https://api.itlab.io.kr/user_career_input2/saveWorkConditionsData');

      final data = {
        'userId': widget.userId,
        'period': _selectedWorkPeriod,
        'date': _selectedWorkDate,
        'pay': _selectedWorkPay,
      };

      print('💾 [근무조건] 저장할 데이터: $data');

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
            content: Text('근무 조건이 성공적으로 수정되었습니다.'),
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
          title: '근무 조건 수정',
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
                "근무 조건 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 근무 조건 설정
              Text('근무 조건 설정',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),

              // 근무 조건 선택 위젯
              WorkInputUnifiedWrap(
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

              // 현재 선택된 조건 표시
              if (_workingConditions.values.any((value) => value.isNotEmpty))
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '선택된 조건',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._workingConditions.entries
                          .where((entry) => entry.value.isNotEmpty)
                          .map((entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 5),
                                child: Row(
                                  children: [
                                    Text(
                                      '${entry.key}: ',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      entry.value,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ],
                                ),
                              ))
                          .toList(),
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
                      onPressed: _isSaving ? null : _saveWorkConditionsData,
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
