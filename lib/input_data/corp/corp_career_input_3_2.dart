import 'dart:async';
import 'package:flutter/material.dart';
import '../../components/progress.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/add_frame.dart';
import '../../components/popup/popup_corp_em_info.dart';
import '../../components/input_bottom_navigation.dart';
import 'corp_career_input_2.dart'; // 이전 페이지(예시)
import 'corp_career_input_3.dart'; // 이전 페이지
import 'corp_career_input_4.dart'; // 다음 페이지(예시)
import '../../components/textedit_check.dart'; // 기존의 TextEditCheck 위젯
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../components/popup/popup_select_city_1.dart';
import '../../components/popup/popup_work_input_2.dart'; // PopupWorkInput 파일을 import합니다.
import '../../components/popup/popup_work_type.dart';
import '../../components/popup/popup_select_job_1.dart';

class CorpCareerInputTarget2 extends StatefulWidget {
  const CorpCareerInputTarget2({Key? key}) : super(key: key);

  @override
  CorpCareerInputTarget2State createState() => CorpCareerInputTarget2State();
}

class CorpCareerInputTarget2State extends State<CorpCareerInputTarget2> {
  bool _isDialogOpen = false;

  /// Radio 버튼을 이용한 선택 (초기 기본값: 상관없음 = 2)
  List<String> selectedJobs = []; // 선택된 업직종 목록
  Set<String> selectedWorkTypes = {}; // 선택된 근무 형태 저장
  String _selectedWorkPeriod = "";
  String _selectedWorkDate = "";
  String _selectedWorkPay = "";
  String _selectedCareer = "";

  /// 데이터 저장 중인지 여부
  bool _isSaving = false;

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

    final cacheKey = 'corp_career_input_cache_${corpId}_page3_2';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          selectedJobs = List<String>.from(data['selectedJobs'] ?? []);
          selectedWorkTypes = Set<String>.from(data['selectedWorkTypes'] ?? []);
          _selectedWorkPeriod = data['workPeriod'] ?? "";
          _selectedWorkDate = data['workDate'] ?? "";
          _selectedWorkPay = data['workPay'] ?? "";
          _selectedCareer = data['career'] ?? "";
        });
        debugPrint('📥 캐시 복원 완료 (corp_page3_2): $cacheKey');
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

    final cacheKey = 'corp_career_input_cache_${corpId}_page3_2';
    final data = {
      'selectedJobs': selectedJobs,
      'selectedWorkTypes': selectedWorkTypes.toList(),
      'workPeriod': _selectedWorkPeriod,
      'workDate': _selectedWorkDate,
      'workPay': _selectedWorkPay,
      'career': _selectedCareer,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page3_2): $cacheKey');
  }

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      selectedJobs = parseList(jobPref['jobs']);
      selectedWorkTypes = Set<String>.from(parseList(jobPref['work_types']));

      _selectedWorkPeriod = jobPref['period'] ?? "";
      String rawDate = jobPref['date']?.toString() ?? "";
      _selectedWorkDate =
          rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      _selectedWorkPay = jobPref['pay']?.toString() ?? "";
      _selectedCareer = jobPref['career']?.toString() ?? "";
    });
  }

  Map<String, String> _workingConditions = {
    "근무기간": "",
    "근무일시": "",
    "급여": "",
  };

  /// 사용자 ID 가져오기
  Future<String?> _getcorpId() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null) {
      print("유저 ID가 존재하지 않습니다. 로그인이 필요합니다.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인 상태를 확인해주세요.")),
      );
    } else {
      print("현재 저장된 유저 ID: $corpId");
    }
    return corpId;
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

  Future<void> _saveJobData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인이 필요합니다.")),
      );
      print("유저 ID 없음 - 데이터 저장 중단");
      return;
    }

    /* 🎯 값이 있는 항목만 Map에 담기 */
    final Map<String, dynamic> jobData = {
      'corpId': corpId,
      'jobs': selectedJobs, // 업직종
      'work_types': selectedWorkTypes.toList(), // 근무형태

      // 근무 조건 4개를 최상위로 직접 추가
      'career': _selectedCareer, // 경력
      'period': _selectedWorkPeriod, // 근무기간
      'date': _selectedWorkDate, // 근무일시(입사일)
      'pay': _selectedWorkPay, // 급여
    };

    try {
      final response = await http.post(
        Uri.parse(
            'https://api.itlab.io.kr/corp_career_input3/saveWorkConditions'), // 실제 서버 주소
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(jobData),
      );

      if (response.statusCode == 200) {
        print("근무 정보 저장 성공!");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("근무 정보가 저장되었습니다.")),
        );
      } else {
        print("저장 실패: ${response.body}");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      print("서버 오류 발생: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  /// 공통 섹션 레이아웃 (기존)
  Widget _buildSection({
    required String title,
    required String addFrameText,
    required VoidCallback onAddFrame,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 55),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 25.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AddFrame(
                  text: addFrameText,
                  limit: 3,
                  currentCount: 0,
                  onAddFrame: onAddFrame,
                ),
                const SizedBox(height: 10),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              // 업직종
              Text('구인 직종 선택',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              JobSelectWrap(
                selectedJobs: selectedJobs,
                onChanged: (newList) {
                  setState(() {
                    selectedJobs = newList;
                  });
                  _saveCachedData(); // ✅ 자동 저장
                },
              ),
              const SizedBox(height: 30),

// 본문
              Text('지원자 형태·경력·재직기간·급여 선택',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                    const SizedBox(height: 20),
                    WorkInputUnified2Wrap(
                      initialWorkPeriods: _selectedWorkPeriod.isNotEmpty
                          ? [_selectedWorkPeriod]
                          : [],
                      initialStartDates: _selectedWorkDate.isNotEmpty
                          ? [_selectedWorkDate]
                          : [],
                      initialSalaries:
                          _selectedWorkPay.isNotEmpty ? [_selectedWorkPay] : [],
                      initialCareer:
                          _selectedCareer.isNotEmpty ? [_selectedCareer] : [],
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
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                    const SizedBox(height: 50),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              // ✅ 진행 상태를 이전 페이지로 되돌리기
                              final prefs =
                                  await SharedPreferences.getInstance();
                              final corpId = prefs.getString('corpId');
                              if (corpId != null && corpId.isNotEmpty) {
                                await prefs.setString(
                                    'corp_career_input_progress_$corpId',
                                    'corp_3');
                                debugPrint('📍 진행 상태 되돌림: corp_3');
                              }

                              if (mounted) {
                                // ✅ 이전 페이지로 이동
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => CorpCareerInputTarget(),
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
                                    'corp_4');
                                debugPrint('📍 진행 상태 저장: corp_4');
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
                    const SizedBox(height: 50),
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
}

/// 카드 회전 애니메이션이 포함된 라우트
Route _createCardRoute() {
  return PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 700),
    pageBuilder: (context, animation, secondaryAnimation) =>
        const CorpCareerInputKeyWord(), // 이동할 다음 페이지 (4)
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

/// 상단 고정 바 (여백)
