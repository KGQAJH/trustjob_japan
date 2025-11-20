import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/popup/popup_work_input_3.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CorpCareerInputCorpTargetEdit extends StatefulWidget {
  final String corpId;
  final Map<String, dynamic> corpTargetData;

  const CorpCareerInputCorpTargetEdit({
    Key? key,
    required this.corpId,
    required this.corpTargetData,
  }) : super(key: key);

  @override
  CorpCareerInputCorpTargetEditState createState() =>
      CorpCareerInputCorpTargetEditState();
}

class CorpCareerInputCorpTargetEditState
    extends State<CorpCareerInputCorpTargetEdit> {
  bool _isSaving = false;

  // corp_target 필드들
  List<String> selectedPositions = [];
  List<String> selectedLocations = [];
  List<String> selectedWorkDays = [];
  List<String> selectedWorkTimes = [];
  List<String> selectedHolidays = [];
  List<String> selectedBenefits = [];

  @override
  void initState() {
    super.initState();
    _loadCorpTargetData();
  }

  List<String> parseList(dynamic raw) {
    try {
      if (raw is String) {
        if (raw.isEmpty) return [];
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).toList();
          }
        } catch (_) {
          return raw
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      }
      if (raw is List) {
        return raw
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

  void _loadCorpTargetData() {
    setState(() {
      selectedPositions = parseList(widget.corpTargetData['work_positions']);
      selectedLocations = parseList(widget.corpTargetData['work_location']);
      selectedWorkDays = parseList(widget.corpTargetData['work_days']);
      selectedWorkTimes = parseList(widget.corpTargetData['work_times']);
      selectedHolidays = parseList(widget.corpTargetData['work_holidays']);
      selectedBenefits = parseList(widget.corpTargetData['work_benefits']);
    });

    print("🔍 [_loadCorpTargetData] 로드된 데이터:");
    print("  - selectedPositions: $selectedPositions");
    print("  - selectedLocations: $selectedLocations");
    print("  - selectedWorkDays: $selectedWorkDays");
    print("  - selectedWorkTimes: $selectedWorkTimes");
    print("  - selectedHolidays: $selectedHolidays");
    print("  - selectedBenefits: $selectedBenefits");
  }

  Future<void> _saveCorpTargetData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse(
          'https://api.itlab.io.kr/corp_career_input3/saveWorkConditions');

      final data = {
        'corpId': widget.corpId, // job_preferences API는 corpId 사용
        'work_positions': selectedPositions.join(','),
        'work_location': selectedLocations.join(','),
        'work_days': selectedWorkDays.join(','),
        'work_times': selectedWorkTimes.join(','),
        'work_holidays': selectedHolidays.join(','),
        'work_benefits': selectedBenefits.join(','),
      };

      print('💾 [근무 상세조건] 저장할 데이터: $data');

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
            content: Text('근무 상세조건이 성공적으로 수정되었습니다.'),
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
          title: '근무 상세조건 수정',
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
                "근무 상세조건 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 근무 상세조건 선택 - popup_work_input_3.dart 스타일 사용
              WorkInputUnifiedWrap3(
                initialPositions: selectedPositions,
                initialLocations: selectedLocations,
                initialWorkDays: selectedWorkDays,
                initialWorkTimes: selectedWorkTimes,
                initialHolidays: selectedHolidays,
                initialBenefits: selectedBenefits,
                onChanged: ({
                  required List<String> positions,
                  required List<String> locations,
                  required List<String> workdays,
                  required List<String> worktimes,
                  required List<String> holidays,
                  required List<String> benefits,
                }) {
                  setState(() {
                    selectedPositions = positions;
                    selectedLocations = locations;
                    selectedWorkDays = workdays;
                    selectedWorkTimes = worktimes;
                    selectedHolidays = holidays;
                    selectedBenefits = benefits;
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
                      onPressed: _isSaving ? null : _saveCorpTargetData,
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
