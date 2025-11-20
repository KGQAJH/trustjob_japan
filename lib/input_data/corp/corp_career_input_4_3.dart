import 'package:flutter/material.dart';
import 'package:trustjob/input_data/corp/corp_career_input_5.dart';
import 'package:trustjob/components/popup/popup_work_type_1.dart';
import '../../components/progress.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/add_frame.dart';
import '../../components/input_bottom_navigation.dart';
import 'corp_career_input_3.dart'; //유저 2페이지
import 'corp_career_input_4.dart'; // 이전 페이지
import '../../components/popup/popup_complete_corp.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../components/popup/popup_work_input_3.dart';

class CorpCareerInputKeyWord3 extends StatefulWidget {
  const CorpCareerInputKeyWord3({Key? key}) : super(key: key);

  @override
  CorpCareerInputKeyWord3State createState() => CorpCareerInputKeyWord3State();
}

class CorpCareerInputKeyWord3State extends State<CorpCareerInputKeyWord3> {
  bool _isDialogOpen = false;

  // 각 섹션별 선택 상태
  List<String> workpositions = []; // 업‧직종 관련 경험
  List<String> worklocations = []; // 업‧직종 관련 경험
  List<String> work_days = []; // 업‧직종 관련 경험
  List<String> work_times = []; // 업‧직종 관련 경험
  List<String> workholidays = []; // 업‧직종 관련 경험
  List<String> workbenefits = []; // 업‧직종 관련 경험

  bool _isSaving = false;

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      workpositions = parseList(keywordData['work_positions']);
      worklocations = parseList(keywordData['work_locationbs']);
      work_days = parseList(keywordData['work_days']);
      work_times = parseList(keywordData['work_times']);
      workholidays = parseList(keywordData['work_holidays']);
      workbenefits = parseList(keywordData['work_benefits']);
    });
  }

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
    } catch (e) {
      print("parseList 오류: $e");
    }

    return [];
  }

  /// 1. 서버로 데이터 전송하는 API 호출 메서드 추가
  Future<void> _saveJobData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    /* 🎯 값이 있는 항목만 Map에 담기 */
    final Map<String, dynamic> jobData = {
      'corpId': corpId,
    };
    if (workpositions.isNotEmpty) {
      jobData['work_positions'] = workpositions.toList(); // ✅
    }
    if (worklocations.isNotEmpty) {
      jobData['work_locationbs'] = worklocations.toList(); // ✅
    }
    if (work_days.isNotEmpty) {
      jobData['work_days'] = work_days.toList(); // ✅
    }
    if (work_times.isNotEmpty) {
      jobData['work_times'] = work_times.toList(); // ✅
    }
    if (workholidays.isNotEmpty) {
      jobData['work_holidays'] = workholidays.toList(); // ✅
    }
    if (workbenefits.isNotEmpty) {
      jobData['work_benefits'] = workbenefits.toList(); // ✅
    }

    try {
      final response = await http.post(
        Uri.parse(
            'https://api.itlab.io.kr/corp_career_input3/saveWorkConditions'), // 서버 주소 입력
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

  @override
  void initState() {
    super.initState();
    _loadCachedData(); // ✅ 캐시에서 데이터 복원
  }

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page4_3';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          workpositions = List<String>.from(data['workpositions'] ?? []);
          worklocations = List<String>.from(data['worklocations'] ?? []);
          work_days = List<String>.from(data['work_days'] ?? []);
          work_times = List<String>.from(data['work_times'] ?? []);
          workholidays = List<String>.from(data['workholidays'] ?? []);
          workbenefits = List<String>.from(data['workbenefits'] ?? []);
        });
        debugPrint('📥 캐시 복원 완료 (corp_page4_3): $cacheKey');
      } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page4_3';
    final data = {
      'workpositions': workpositions,
      'worklocations': worklocations,
      'work_days': work_days,
      'work_times': work_times,
      'workholidays': workholidays,
      'workbenefits': workbenefits,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page4_3): $cacheKey');
  }

  Future<void> saveJobData() async {
    await _saveJobData();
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
          title: '기업 정보 등록',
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
                "지원자 직책·근무지·근무일자·시간·복지 정보",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),

              // 본문
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    WorkInputUnifiedWrap3(
                      initialPositions: workpositions,
                      initialLocations: worklocations,
                      initialWorkDays: work_days,
                      initialWorkTimes: work_times,
                      initialHolidays: workholidays,
                      initialBenefits: workbenefits,
                      onChanged: ({
                        required List<String> positions,
                        required List<String> locations,
                        required List<String> workdays,
                        required List<String> worktimes,
                        required List<String> holidays,
                        required List<String> benefits,
                      }) {
                        setState(() {
                          // ✅ 전체 리스트 그대로 저장
                          workpositions = positions;
                          worklocations = locations;
                          work_days = workdays;
                          work_times = worktimes;
                          workholidays = holidays;
                          workbenefits = benefits;
                        });

                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                await _saveCachedData(); // ✅ 뒤로가기 전 캐시 저장

                                // ✅ 진행 상태를 이전 페이지로 되돌리기
                                final prefs =
                                    await SharedPreferences.getInstance();
                                final corpId = prefs.getString('corpId');
                                if (corpId != null && corpId.isNotEmpty) {
                                  await prefs.setString(
                                      'corp_career_input_progress_$corpId',
                                      'corp_4_2');
                                  debugPrint('📍 진행 상태 되돌림: corp_4_2');
                                }

                                if (mounted) {
                                  // ✅ 이전 페이지로 이동
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) => CorpCareerInputKeyWord(),
                                    ),
                                  );
                                }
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
                                await _saveJobData(); // 1️⃣ 실제 서버 저장

                                // ✅ 경력 입력 진행 상태 저장
                                final prefs =
                                    await SharedPreferences.getInstance();
                                final corpId = prefs.getString('corpId');
                                if (corpId != null && corpId.isNotEmpty) {
                                  await prefs.setString(
                                      'corp_career_input_progress_$corpId',
                                      'corp_4_3');
                                  debugPrint('📍 진행 상태 저장: corp_4_3');
                                }

                                if (mounted) {
                                  Navigator.of(context)
                                      .push(_createCardRoute()); // 2️⃣ 성공 시 이동
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xFFEAB349)),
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
                    // Bottom safe area padding for Android navigation bar
                    SizedBox(
                      height: MediaQuery.of(context).viewPadding.bottom + 20,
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
