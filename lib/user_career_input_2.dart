import 'package:flutter/material.dart';
import 'components/add_frame.dart';
import 'popup/popup_select_city_1.dart';
import 'popup/popup_select_job_1.dart';
import 'components/input_bottom_navigation.dart';
import 'popup/popup_work_input.dart'; // PopupWorkInput 파일을 import합니다.
import 'user_career_input_1.dart'; //유저 1페이지
import 'user_career_input_1_2.dart'; // ✅ 추가: 경력 입력 페이지 (뒤로가기용)
import 'user_career_input_3.dart'; //유저 3페이지
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'components/top_navigation_bar_nomal_form.dart';
import 'user_career_input_2_2.dart';

class UserCareerInputJob extends StatefulWidget {
  const UserCareerInputJob({Key? key}) : super(key: key);

  @override
  UserCareerInputJobState createState() => UserCareerInputJobState();
}

class UserCareerInputJobState extends State<UserCareerInputJob> {
  List<String> selectedLocations = []; // 선택된 위치 목록
  List<String> selectedJobs = []; // 선택된 업직종 목록
  bool _isSaving = false;

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      selectedLocations = parseList(jobPref['locations']);
      selectedJobs = parseList(jobPref['jobs']);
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

  Future<void> _saveJobData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인이 필요합니다.")),
      );
      print("유저 ID 없음 - 데이터 저장 중단");
      return;
    }

    final jobData = {
      'userId': userId,
      'locations': selectedLocations,
      'jobs': selectedJobs,
    };

    print("전송할 데이터: $jobData");

    try {
      final response = await http.post(
        Uri.parse(
            'http://15.165.253.125:3000/user_career_input2/saveJobData'), // 실제 서버 주소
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

  Map<String, dynamic> getJobPreferences() {
    return {
      "locations": selectedLocations,
      "jobs": selectedJobs,
    };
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

    final cacheKey = 'career_input_cache_${userId}_page2_2';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          selectedJobs = List<String>.from(data['selectedJobs'] ?? []);
          selectedLocations = List<String>.from(data['selectedLocations'] ?? []);
        });
        debugPrint('📥 캐시 복원 완료 (page2_2): $cacheKey');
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

    final cacheKey = 'career_input_cache_${userId}_page2_2';
    final data = {
      'selectedJobs': selectedJobs,
      'selectedLocations': selectedLocations,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page2): $cacheKey');
  }

  Future<void> saveJobData() async {
    await _saveJobData();
  }

  @override
  Widget build(BuildContext context) {
    final List<String> _cities = [
      '서울',
      '경기',
      '부산',
      '대전',
      '대구',
      '인천',
      '광주',
      '울산',
      '세종',
      '강원',
      '충북',
      '충남',
      '전북',
      '전남',
      '경북',
      '경남',
      '제주',
    ];

    // 상위 스크롤뷰에서 감싸주므로 여기선 내용만 반환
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

              // 근무위치
              Text('근무위치',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              CitySelectWrap(
                selectedCities: selectedLocations,
                onChanged: (newList) {
                  setState(() {
                    selectedLocations = newList;
                  });
                  _saveCachedData(); // ✅ 자동 저장
                },
              ),
              const SizedBox(height: 30),

              // 업직종
              Text('업종 선택',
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

              // ✅ 버튼 추가: 스크롤 내리면 함께 따라감
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await _saveCachedData(); // ✅ 뒤로가기 전 캐시 저장

                        // ✅ 진행 상태를 경력 입력으로 되돌리기
                        final prefs = await SharedPreferences.getInstance();
                        final userId = prefs.getString('userId');
                        if (userId != null && userId.isNotEmpty) {
                          await prefs.setString('career_input_progress_$userId', 'career_2');
                          debugPrint('📍 진행 상태 되돌림: career_2 (경력 입력)');
                        }

                        if (mounted) {
                          // ✅ 경력 입력 페이지로 이동
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => const UserCareerInput(userId: ''),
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
                        final prefs = await SharedPreferences.getInstance();
                        final userId = prefs.getString('userId');
                        if (userId != null && userId.isNotEmpty) {
                          await prefs.setString('career_input_progress_$userId', 'career_2_3');
                          debugPrint('📍 진행 상태 저장: career_2_3');
                        }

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
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text("저장"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }

  /// 카드 회전 애니메이션이 포함된 라우트
  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const UserCareerInputJobType(), // 이동할 다음 페이지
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


