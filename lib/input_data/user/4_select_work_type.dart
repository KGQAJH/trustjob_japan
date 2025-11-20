import 'package:flutter/material.dart';
import '../../components/add_frame.dart';
import '../../components/input_bottom_navigation.dart';
import '../../components/popup/popup_work_input_1.dart'; // PopupWorkInput 파일을 import합니다.
import '../../components/popup/popup_work_type.dart';
import '1_input_school.dart'; //유저 1페이지
import '3_select_job_category.dart'; //유저 2페이지
import '5_select_personality.dart'; //유저 3페이지
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../components/top_navigation_bar_nomal_form.dart';

class UserCareerInputJobType extends StatefulWidget {
  const UserCareerInputJobType({Key? key}) : super(key: key);

  @override
  UserCareerInputJobTypeState createState() => UserCareerInputJobTypeState();
}

class UserCareerInputJobTypeState extends State<UserCareerInputJobType> {
  bool _isDialogOpen = false;
  Set<String> selectedWorkTypes = {}; // 선택된 근무 형태 저장
  String _selectedWorkPeriod = "";
  String _selectedWorkDate = "";
  String _selectedWorkPay = "";
  bool _isSaving = false;

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      selectedWorkTypes = Set<String>.from(parseList(jobPref['work_types']));

      _selectedWorkPeriod = jobPref['period'] ?? "";
      String rawDate = jobPref['date']?.toString() ?? "";
      _selectedWorkDate =
          rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      _selectedWorkPay = jobPref['pay']?.toString() ?? "";
    });
  }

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
    } catch (e) {
      print("parseList 오류: $e");
    }

    return [];
  }

  Future<void> _saveJobData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      debugPrint("❌ userId 없음 – 저장 중단");
      return;
    }

    /* 🎯 값이 있는 항목만 Map에 담기 */
    final Map<String, dynamic> jobData = {
      'userId': userId,
    };

    if (selectedWorkTypes.isNotEmpty) {
      jobData['workTypes'] = selectedWorkTypes.toList(); // ✅
    }

    /* 근무 조건(기간·날짜·급여)도 값이 하나라도 있으면 포함 */
    final wc = <String, dynamic>{};
    if (_selectedWorkPeriod.isNotEmpty) wc['period'] = _selectedWorkPeriod;
    if (_selectedWorkDate.isNotEmpty) wc['date'] = _selectedWorkDate;
    if (_selectedWorkPay.isNotEmpty) wc['pay'] = _selectedWorkPay;
    if (wc.isNotEmpty) jobData['workingConditions'] = wc;

    debugPrint("📤 전송할 데이터: $jobData");

    try {
      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/user_career_input2/saveJobData'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(jobData),
      );

      if (response.statusCode == 200) {
        debugPrint("✅ 근무 정보 저장 성공");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("근무 정보가 저장되었습니다.")),
        );

        // ✅ 경력 입력 진행 상태 저장
        if (userId.isNotEmpty) {
          await prefs.setString('career_input_progress_$userId', 'career_3');
          debugPrint('📍 진행 상태 저장: career_3');
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const UserCareerInputKeyWord()),
        );
      } else {
        debugPrint("❌ 저장 실패: ${response.body}");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      debugPrint("❌ 서버 오류: $e");
      if (!mounted) return;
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
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page2_3';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          selectedWorkTypes = Set<String>.from(data['selectedWorkTypes'] ?? []);
          _selectedWorkPeriod = data['selectedWorkPeriod'] ?? "";
          _selectedWorkDate = data['selectedWorkDate'] ?? "";
          _selectedWorkPay = data['selectedWorkPay'] ?? "";
        });
        debugPrint('📥 캐시 복원 완료 (page2_3): $cacheKey');
      } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page2_3';
    final data = {
      'selectedWorkTypes': selectedWorkTypes.toList(),
      'selectedWorkPeriod': _selectedWorkPeriod,
      'selectedWorkDate': _selectedWorkDate,
      'selectedWorkPay': _selectedWorkPay,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page2_3): $cacheKey');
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
          title: '구직자 상세정보',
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
              // 본문
              Text('6.형태/기간/가능날짜/급여',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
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
                        });
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                    const SizedBox(height: 50),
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
                                final userId = prefs.getString('userId');
                                if (userId != null && userId.isNotEmpty) {
                                  await prefs.setString(
                                      'career_input_progress_$userId',
                                      'career_2_2');
                                  debugPrint('📍 진행 상태 되돌림: career_2_2');
                                }

                                if (mounted) {
                                  // ✅ 이전 페이지로 이동
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const UserCareerInputJob(),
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
          const UserCareerInputKeyWord(), // 이 페이지가 있어야 함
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
