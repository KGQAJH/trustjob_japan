import 'package:flutter/material.dart';
import '../../components/add_frame.dart';
import '../../components/popup/popup_keyword_1.dart';
import '../../components/input_bottom_navigation.dart';
import '3_select_job_category.dart'; //유저 2페이지
import '4_select_work_type.dart'; //유저 2-2페이지
import '00_ocr_image.dart'; //유저 4페이지
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../my_profile/user/profile_user.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '6_input_self_introduce.dart';

class UserCareerInputKeyWord extends StatefulWidget {
  const UserCareerInputKeyWord({Key? key}) : super(key: key);

  @override
  UserCareerInputKeyWordState createState() => UserCareerInputKeyWordState();
}

class UserCareerInputKeyWordState extends State<UserCareerInputKeyWord> {
  bool _isDialogOpen = false;

  // 각 섹션별 선택 상태
  List<String> jobExperience = []; // 업‧직종 관련 경험
  List<String> mbtiList = []; // MBTI
  List<String> appealList = []; // 어필 키워드
  bool _isSaving = false;

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      jobExperience = List<String>.from(keywordData['job_experience'] ?? []);
      mbtiList = List<String>.from(keywordData['mbti'] ?? []);
      appealList = List<String>.from(keywordData['appeal_status'] ?? []);
    });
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

    final cacheKey = 'career_input_cache_${userId}_page3';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          jobExperience = List<String>.from(data['jobExperience'] ?? []);
          mbtiList = List<String>.from(data['mbtiList'] ?? []);
          appealList = List<String>.from(data['appealList'] ?? []);
        });
        debugPrint('📥 캐시 복원 완료 (page3): $cacheKey');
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

    final cacheKey = 'career_input_cache_${userId}_page3';
    final data = {
      'jobExperience': jobExperience,
      'mbtiList': mbtiList,
      'appealList': appealList,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page3): $cacheKey');
  }

  @override
  void dispose() {
    super.dispose();
  }

  /// 1. 서버로 데이터 전송하는 API 호출 메서드 추가
  Future<void> _saveKeywordData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    final Map<String, dynamic> payload = {'userId': userId};

    if (jobExperience.isNotEmpty) payload['job_experience'] = jobExperience;
    if (mbtiList.isNotEmpty) payload['mbti'] = mbtiList;
    if (appealList.isNotEmpty) payload['appeal_status'] = appealList;

    /* (선택) 자기소개/키/체형/얼굴 등 다른 필드 추가 */

    debugPrint('📤 전송할 데이터: $payload'); // 반드시 [] 로 찍히는지 확인

    try {
      final res = await http.post(
        Uri.parse('https://api.itlab.io.kr/user_career_input3/saveKeywordData'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
      } else {
        debugPrint('❌ 저장 실패: ${res.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      debugPrint('❌ 서버 오류: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  Map<String, dynamic> getKeywordData() {
    return {
      "job_experience": jobExperience,
      "mbti": mbtiList,
      "appeal_status": appealList,
    };
  }

  Future<void> saveKeywordData() async {
    await _saveKeywordData();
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
              Text('7.경험/MBTI/성격',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    WorkInputKeyWordWrap(
                      onChanged: ({
                        required List<String> job_experience,
                        required List<String> mbti,
                        required List<String> appeal_status,
                      }) {
                        setState(() {
                          jobExperience = job_experience;
                          mbtiList = mbti;
                          appealList = appeal_status;
                        });

                        debugPrint('선택한 경험     : $jobExperience');
                        debugPrint('선택한 MBTI    : $mbtiList');
                        debugPrint('선택한 어필 키워드: $appealList');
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
                                      'career_2_3');
                                  debugPrint('📍 진행 상태 되돌림: career_2_3');
                                }

                                if (mounted) {
                                  // ✅ 이전 페이지로 이동
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const UserCareerInputJobType(),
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
                                await _saveKeywordData(); // 1️⃣ 실제 서버 저장

                                // ✅ 경력 입력 진행 상태 저장
                                final prefs =
                                    await SharedPreferences.getInstance();
                                final userId = prefs.getString('userId');
                                if (userId != null && userId.isNotEmpty) {
                                  await prefs.setString(
                                      'career_input_progress_$userId',
                                      'career_3_2');
                                  debugPrint('📍 진행 상태 저장: career_3_2');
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
          const UserCareerInputSelfIntro(), // 이 페이지가 있어야 함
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
