import 'package:flutter/material.dart';
import 'package:trustjob/corp_career_input_5.dart';
import 'package:trustjob/popup/popup_work_type_1.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/add_frame.dart';
import 'components/input_bottom_navigation.dart';
import 'corp_career_input_3.dart'; //유저 2페이지
import 'popup/popup_complete_corp.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'popup/popup_work_input_3.dart';

class CorpCareerInputKeyWord3 extends StatefulWidget {
  const CorpCareerInputKeyWord3({Key? key}) : super(key: key);

  @override
  CorpCareerInputKeyWord3State createState() => CorpCareerInputKeyWord3State();
}

class CorpCareerInputKeyWord3State extends State<CorpCareerInputKeyWord3> {
  bool _isDialogOpen = false;

  // 각 섹션별 선택 상태
  List<String> positions = []; // 업‧직종 관련 경험
  List<String> locations = []; // 업‧직종 관련 경험
  List<String> workdays = []; // 업‧직종 관련 경험
  List<String> worktimes = []; // 업‧직종 관련 경험
  List<String> holidays = []; // 업‧직종 관련 경험
  List<String> benefits = []; // 업‧직종 관련 경험

  bool _isSaving = false;

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      positions = List<String>.from(keywordData['work_positions'] ?? []);
      locations = List<String>.from(keywordData['work_location'] ?? []);
      workdays = List<String>.from(keywordData['work_days'] ?? []);
      worktimes = List<String>.from(keywordData['work_times'] ?? []);
      holidays = List<String>.from(keywordData['work_holidays'] ?? []);
      benefits = List<String>.from(keywordData['work_benefits'] ?? []);
    });
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  /// 1. 서버로 데이터 전송하는 API 호출 메서드 추가
  Future<void> saveCorpKeywordData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    final Map<String, dynamic> jobData = {'corpId': corpId};

    if (positions.isNotEmpty) jobData['work_positions'] = positions;
    if (locations.isNotEmpty) jobData['work_location'] = locations;
    if (workdays.isNotEmpty) jobData['work_days'] = workdays;
    if (worktimes.isNotEmpty) jobData['work_times'] = worktimes;
    if (holidays.isNotEmpty) jobData['work_holidays'] = holidays;
    if (benefits.isNotEmpty) jobData['work_benefits'] = benefits;

    try {
      final response = await http.post(
        Uri.parse(
            'http://43.203.226.194:3000/corp_career_input3/saveWorkConditions'), // 서버 주소 입력
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(jobData),
      );

      if (response.statusCode == 200) {
        print("키워드 정보 저장 성공!");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
      } else {
        print("저장 실패: ${response.body}");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      print("서버 오류 발생: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  Map<String, dynamic> getKeywordData() {
    return {
      "work_positions": positions,
      "work_location": locations,
      "work_days": workdays,
      "work_times": worktimes,
      "work_holidays": holidays,
      "work_benefits": benefits,
    };
  }

  Future<void> saveJobData() async {
    await saveCorpKeywordData();
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold, Expanded, SingleChildScrollView 제거
    // 단순 Column으로 수정
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0),
        child: TopNavigationBarNomalForm(
          title: '이미지 등록',
        ),
      ),
      body: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: const Color.fromARGB(255, 255, 253, 253),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "유저 기본 정보",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 본문
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    WorkInputUnifiedWrap3(
                      onChanged: ({
                        required List<String> positions,
                        required List<String> locations,
                        required List<String> workdays,
                        required List<String> worktimes,
                        required List<String> holidays,
                        required List<String> benefits,
                      }) {
                        setState(() {
                          positions = positions;
                          locations = locations;
                          workdays = workdays;
                          worktimes = worktimes;
                          holidays = holidays;
                          benefits = benefits;
                        });

                        debugPrint('선택한 경험     : $positions');
                        debugPrint('선택한 경험     : $locations');
                        debugPrint('선택한 경험     : $workdays');
                        debugPrint('선택한 경험     : $worktimes');
                        debugPrint('선택한 경험     : $holidays');
                        debugPrint('선택한 경험     : $benefits');
                      },
                    ),
                    const SizedBox(height: 50),
                    Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context); // 뒤로가기
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.grey,
                              ),
                              child: const Text("뒤로"),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                if (_isSaving) return; // 중복 클릭 방지
                                await saveCorpKeywordData(); // 1️⃣ 실제 서버 저장
                                if (mounted) {
                                  Navigator.of(context)
                                      .push(_createCardRoute()); // 2️⃣ 성공 시 이동
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue),
                              child: _isSaving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Text("저장"),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const CorpCareerInputKeyWordIntro(), // 이 페이지가 있어야 함
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final rotate = Tween(begin: -1.0, end: 0.0).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeInOut),
        );
        return AnimatedBuilder(
          animation: rotate,
          child: child,
          builder: (context, child) {
            final angle = rotate.value * 3.1416 / 2;
            return Transform(
              transform: Matrix4.rotationY(angle),
              alignment: Alignment.center,
              child: child,
            );
          },
        );
      },
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}
