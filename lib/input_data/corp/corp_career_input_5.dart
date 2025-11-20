import 'package:flutter/material.dart';
import '../../components/progress.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/add_frame.dart';
import '../../components/popup/popup_keyword.dart';
import '../../components/input_bottom_navigation.dart';
import 'corp_career_input_3.dart'; //유저 2페이지
import 'corp_career_input_4.dart'; // 이전 페이지
import 'corp_career_input_4_3.dart'; // 이전 페이지
import '../../components/popup/popup_complete_corp.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CorpCareerInputKeyWordIntro extends StatefulWidget {
  const CorpCareerInputKeyWordIntro({Key? key}) : super(key: key);

  @override
  CorpCareerInputKeyWordIntroState createState() =>
      CorpCareerInputKeyWordIntroState();
}

class CorpCareerInputKeyWordIntroState
    extends State<CorpCareerInputKeyWordIntro> {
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

    // ✅ 텍스트 변경 시 자동 저장
    _introController1.addListener(_saveCachedData);
    _introController2.addListener(_saveCachedData);
    _introController3.addListener(_saveCachedData);
  }

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page5';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          _introController1.text = data['self_intro'] ?? "";
          _introController2.text = data['self_intro2'] ?? "";
          _introController3.text = data['self_intro3'] ?? "";
        });
        debugPrint('📥 캐시 복원 완료 (corp_page5): $cacheKey');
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

    final cacheKey = 'corp_career_input_cache_${corpId}_page5';
    final data = {
      'self_intro': _introController1.text,
      'self_intro2': _introController2.text,
      'self_intro3': _introController3.text,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page5): $cacheKey');
  }

  @override
  void dispose() {
    // ✅ 리스너 제거
    _introController1.removeListener(_saveCachedData);
    _introController2.removeListener(_saveCachedData);
    _introController3.removeListener(_saveCachedData);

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
  Future<void> saveCorpKeywordData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    // 서버로 전송할 데이터 구성
    // 서버로 전송할 데이터 구성
    final keywordData = {
      'corpId': corpId,
      'self_intro': _introController1.text,
      'self_intro2': _introController2.text,
      'self_intro3': _introController3.text, // 특수문자/이모지 포함
    };

    print("전송할 데이터: $keywordData");

    try {
      final response = await http.post(
        Uri.parse(
            'https://api.itlab.io.kr/corp_career_input4/saveCorpKeywordData'), // 서버 주소 입력
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(keywordData),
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
      'self_intro': _introController1.text,
      'self_intro2': _introController2.text,
      'self_intro3': _introController3.text, // 특수문자/이모지 포함 가능
    };
  }

  Future<void> saveKeywordData() async {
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
                "기업 소개·비전 정보",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  fontFamily: 'NotoSansKR',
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
                    labelText: '어떤 방향으로 성장하고 있나요?',
                    labelStyle: const TextStyle(
                        fontSize: 15,
                        color: Colors.grey,
                        fontFamily: 'NotoSansKR'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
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
                    labelText: '일하기 좋은 환경인가요?',
                    labelStyle: const TextStyle(
                        fontSize: 15,
                        color: Colors.grey,
                        fontFamily: 'NotoSansKR'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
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
                    labelText: '어떤 사람을 원하나요?',
                    labelStyle: const TextStyle(
                        fontSize: 15,
                        color: Colors.grey,
                        fontFamily: 'NotoSansKR'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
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
                          final corpId = prefs.getString('corpId');
                          if (corpId != null && corpId.isNotEmpty) {
                            await prefs.setString(
                                'corp_career_input_progress_$corpId',
                                'corp_4_3');
                            debugPrint('📍 진행 상태 되돌림: corp_4_3');
                          }

                          if (mounted) {
                            // ✅ 이전 페이지로 이동
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => CorpCareerInputKeyWord3(),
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
                          await saveCorpKeywordData(); // 1️⃣ 실제 서버 저장

                          // ✅ 경력 입력 완료 - 진행 상태 및 모든 캐시 삭제
                          final prefs = await SharedPreferences.getInstance();
                          final corpId = prefs.getString('corpId');
                          if (corpId != null && corpId.isNotEmpty) {
                            // 진행 상태 삭제
                            await prefs
                                .remove('corp_career_input_progress_$corpId');
                            // 모든 페이지 캐시 삭제
                            await prefs.remove(
                                'corp_career_input_cache_${corpId}_page0');
                            await prefs.remove(
                                'corp_career_input_cache_${corpId}_page1');
                            await prefs.remove(
                                'corp_career_input_cache_${corpId}_page3');
                            await prefs.remove(
                                'corp_career_input_cache_${corpId}_page4');
                            await prefs.remove(
                                'corp_career_input_cache_${corpId}_page5');
                            debugPrint('✅ 기업 경력 입력 완료 - 진행 상태 및 모든 캐시 삭제됨');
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
        const CompletePopup_corp(
      corpId: '',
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
