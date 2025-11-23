import 'package:flutter/material.dart';
import '../../components/add_frame.dart';
import '../../components/popup/popup_keyword.dart';
import '../../components/input_bottom_navigation.dart';
import '3_select_job_category.dart'; //유저 2페이지
import '5_select_personality.dart'; //유저 3페이지
import '00_ocr_image.dart'; //유저 4페이지
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../my_profile/user/profile_user.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/popup/popup_complete.dart';

class UserCareerInputSelfIntro extends StatefulWidget {
  const UserCareerInputSelfIntro({Key? key}) : super(key: key);

  @override
  UserCareerInputSelfIntroState createState() =>
      UserCareerInputSelfIntroState();
}

class UserCareerInputSelfIntroState extends State<UserCareerInputSelfIntro> {
  // 각 섹션별 선택 상태
  bool _isSaving = false;

  late FocusNode _focusNode1;
  late FocusNode _focusNode2;
  late FocusNode _focusNode3;

  final TextEditingController _introController1 = TextEditingController();
  final TextEditingController _introController2 = TextEditingController();
  final TextEditingController _introController3 = TextEditingController();
  final TextEditingController _companyController = TextEditingController();
  final FocusNode _taskFocusNode = FocusNode();
  final FocusNode _companyFocusNode = FocusNode();

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      _introController1.text = keywordData['self_intro'] ?? "";
      _introController2.text = keywordData['self_intro2'] ?? "";
      _introController3.text = keywordData['self_intro3'] ?? "";
    });
  }

  @override
  void initState() {
    _focusNode1 = FocusNode();
    _focusNode2 = FocusNode();
    _focusNode3 = FocusNode();
    super.initState();
    _loadCachedData(); // ✅ 캐시에서 데이터 복원
  }

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page3_2';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          _introController1.text = data['selfIntroduction1'] ?? "";
          _introController2.text = data['selfIntroduction2'] ?? "";
          _introController3.text = data['selfIntroduction3'] ?? "";
        });
        debugPrint('📥 캐시 복원 완료 (page3_2): $cacheKey');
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

    final cacheKey = 'career_input_cache_${userId}_page3_2';
    final data = {
      'selfIntroduction1': _introController1.text,
      'selfIntroduction2': _introController2.text,
      'selfIntroduction3': _introController3.text,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page3_2): $cacheKey');
  }

  @override
  void dispose() {
    _focusNode1.dispose();
    _focusNode2.dispose();
    _focusNode3.dispose();
    _introController1.dispose();
    _introController2.dispose();
    _introController3.dispose();
    super.dispose();
  }

  /* ─── ① 여기에 추가 ─── */
  Future<String?> _showCompleteDialog() {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("모든 정보가 저장되었습니다!"),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context, 'goList'),
            child: const Text("기업 추천 리스트로"),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, 'goAdd'),
            child: const Text("추가 정보 입력"),
          ),
        ],
      ),
    );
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

    // 서버로 전송할 데이터 구성
    final keywordData = {
      'userId': userId,
      'self_intro': _introController1.text,
      'self_intro2': _introController2.text,
      'self_intro3': _introController3.text, // 특수문자/이모지 포함
    };

    print("전송할 데이터: $keywordData");

    try {
      final response = await http.post(
        Uri.parse(
            'https://api.itlab.io.kr/user_career_input3/saveKeywordData'), // 서버 주소 입력
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(keywordData),
      );

      if (response.statusCode == 200) {
        print("키워드 정보 저장 성공!");
        if (!mounted) return;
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
      'self_intro': _introController1.text,
      'self_intro2': _introController2.text,
      'self_intro3': _introController3.text, // 특수문자/이모지 포함 가능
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
              // 자기소개 헤더
              const Padding(
                padding: EdgeInsets.only(left: 0, bottom: 0),
                child: Text(
                  "8.자기소개",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
// ── 자기소개 TextField 1 ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _introController1,
                  focusNode: _focusNode1,
                  maxLines: 5,
                  maxLength: 100,
                  style: const TextStyle(
                      fontSize: 15,
                      color: Colors.black,
                      fontFamily: 'NotoSansKR'),
                  decoration: InputDecoration(
                    labelText: '나를 한줄로 표현해 주세요!',
                    labelStyle: const TextStyle(
                        fontSize: 15,
                        color: Colors.grey,
                        fontFamily: 'NotoSansKR'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (value) => _saveCachedData(), // ✅ 자동 저장
                ),
              ),

// ── 자기소개 TextField 2 ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _introController2,
                  focusNode: _focusNode2,
                  maxLines: 5,
                  maxLength: 100,
                  style: const TextStyle(
                      fontSize: 15,
                      color: Colors.black,
                      fontFamily: 'NotoSansKR'),
                  decoration: InputDecoration(
                    labelText: '나의 경험·경력을 이야기해 주세요!',
                    labelStyle: const TextStyle(
                        fontSize: 15,
                        color: Colors.grey,
                        fontFamily: 'NotoSansKR'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (value) => _saveCachedData(), // ✅ 자동 저장
                ),
              ),

// ── 자기소개 TextField 3 ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _introController3,
                  focusNode: _focusNode3,
                  maxLines: 5,
                  maxLength: 100,
                  style: const TextStyle(
                      fontSize: 15,
                      color: Colors.black,
                      fontFamily: 'NotoSansKR'),
                  decoration: InputDecoration(
                    labelText: '가치관·성격·일하는 방식을 이야기해 주세요!',
                    labelStyle: const TextStyle(
                        fontSize: 15,
                        color: Colors.grey,
                        fontFamily: 'NotoSansKR'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (value) => _saveCachedData(), // ✅ 자동 저장
                ),
              ),

              const SizedBox(height: 50), // 하단 여유
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          await _saveCachedData(); // ✅ 뒤로가기 전 캐시 저장

                          // ✅ 진행 상태를 이전 페이지로 되돌리기
                          final prefs = await SharedPreferences.getInstance();
                          final userId = prefs.getString('userId');
                          if (userId != null && userId.isNotEmpty) {
                            await prefs.setString(
                                'career_input_progress_$userId', 'career_3');
                            debugPrint('📍 진행 상태 되돌림: career_3');
                          }

                          if (mounted) {
                            // ✅ 이전 페이지로 이동
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => const UserCareerInputKeyWord(),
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

                          // ✅ 경력 입력 완료 - 진행 상태 및 모든 캐시 삭제
                          final prefs = await SharedPreferences.getInstance();
                          final userId = prefs.getString('userId');
                          if (userId != null && userId.isNotEmpty) {
                            // 진행 상태 삭제
                            await prefs.remove('career_input_progress_$userId');
                            // 모든 페이지 캐시 삭제
                            await prefs
                                .remove('career_input_cache_${userId}_page0');
                            await prefs
                                .remove('career_input_cache_${userId}_page1');
                            await prefs
                                .remove('career_input_cache_${userId}_page1_2');
                            await prefs
                                .remove('career_input_cache_${userId}_page2_2');
                            await prefs
                                .remove('career_input_cache_${userId}_page2_3');
                            await prefs
                                .remove('career_input_cache_${userId}_page3');
                            await prefs
                                .remove('career_input_cache_${userId}_page3_2');
                            debugPrint('✅ 경력 입력 완료 - 진행 상태 및 모든 캐시 삭제됨');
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
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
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
      ),
    );
  }
}

Route _createCardRoute() {
  return PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 700),
    pageBuilder: (context, animation, secondaryAnimation) =>
        const CompletePopup(
      userId: '',
      type: '',
    ), // 이 페이지가 있어야 함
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
