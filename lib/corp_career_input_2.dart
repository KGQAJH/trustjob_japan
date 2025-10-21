// corp_career_input2.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/input_bottom_navigation.dart';
import 'corp_career_input_1.dart'; // 회사 1페이지 (업체 정보)
import 'corp_career_input_3.dart'; // 회사 3페이지 (지원자 타겟)
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CorpCareerInputData extends StatefulWidget {
  const CorpCareerInputData({Key? key}) : super(key: key);

  @override
  CorpCareerInputDataState createState() => CorpCareerInputDataState();
}

class CorpCareerInputDataState extends State<CorpCareerInputData> {
  // 첫 번째 텍스트필드 용
  final TextEditingController _firstTextController = TextEditingController();
  final FocusNode _firstFocusNode = FocusNode();

  // 두 번째 텍스트필드 용
  final TextEditingController _secondTextController = TextEditingController();
  final FocusNode _secondFocusNode = FocusNode();

  String get corpIntroduce => _firstTextController.text;
  String get corpDifferent => _secondTextController.text;

  // 서버 URL (백엔드 엔드포인트)
  final String serverUrl = "http://15.165.253.125:3000/corp_career_input2";

  bool _isSaving = false; // 현재 저장 중인지 여부

  void setData(Map<String, dynamic> data) {
    setState(() {
      _firstTextController.text = data['corp_introduce'] ?? '';
      _secondTextController.text = data['corp_different'] ?? '';
    });
  }

  @override
  void initState() {
    super.initState();
    _loadCachedData(); // ✅ 캐시에서 데이터 복원

    // ✅ 텍스트 변경 시 자동 저장
    _firstTextController.addListener(_saveCachedData);
    _secondTextController.addListener(_saveCachedData);
  }

  @override
  void dispose() {
    // ✅ 리스너 제거
    _firstTextController.removeListener(_saveCachedData);
    _secondTextController.removeListener(_saveCachedData);

    _firstTextController.dispose();
    _secondTextController.dispose();
    _firstFocusNode.dispose();
    _secondFocusNode.dispose();
    super.dispose();
  }

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page2';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          _firstTextController.text = data['corpIntroduce'] ?? "";
          _secondTextController.text = data['corpDifferent'] ?? "";
        });
        debugPrint('📥 캐시 복원 완료 (corp_page2): $cacheKey');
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

    final cacheKey = 'corp_career_input_cache_${corpId}_page2';
    final data = {
      'corpIntroduce': _firstTextController.text,
      'corpDifferent': _secondTextController.text,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page2): $cacheKey');
  }

  // 사용자 ID 가져오기
  Future<String?> _getcorpId() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null) {
      print("유저 ID가 존재하지 않습니다. 로그인이 필요합니다.");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인 상태를 확인해주세요.")),
      );
    } else {
      print("현재 저장된 유저 ID: $corpId");
    }
    return corpId;
  }

  // 회사 소개 데이터를 저장하는 메서드
  Future<void> _saveCorpIntroToDatabase(
      String corpIntroduce, String corpDifferent) async {
    try {
      final corpId = await _getcorpId();
      if (corpId == null) {
        print("[_saveCorpIntroToDatabase] 유저 ID가 존재하지 않아 데이터 저장 불가.");
        return;
      }

      final requestData = {
        "corpId": corpId,
        "corp_introduce": corpIntroduce,
        "corp_different": corpDifferent,
      };

      print("[_saveCorpIntroToDatabase] http.post 직전: $requestData");

      final url = Uri.parse("$serverUrl/saveCorpIntro");
      print("[_saveCorpIntroToDatabase] POST 요청 보내는 중: $url");

      final response = await http
          .post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestData),
      )
          .timeout(const Duration(seconds: 15), onTimeout: () {
        print("[_saveCorpIntroToDatabase] 요청 타임아웃 발생");
        throw TimeoutException("서버 응답이 없습니다.");
      });

      print(
          "[_saveCorpIntroToDatabase] http.post 응답 도착: ${response.statusCode}, ${response.body}");

      if (response.statusCode == 200) {
        print("[_saveCorpIntroToDatabase] 회사 소개 데이터 저장 성공");
      } else {
        print("[_saveCorpIntroToDatabase] 회사 소개 데이터 저장 실패: ${response.body}");
        throw Exception("회사 소개 데이터 저장 실패");
      }
    } on TimeoutException catch (e) {
      print("[_saveCorpIntroToDatabase] 회사 소개 데이터 저장 중 타임아웃 발생: $e");
      throw e;
    } catch (e) {
      print("[_saveCorpIntroToDatabase] 회사 소개 데이터 저장 중 오류 발생: $e");
      throw e;
    }

    // 여기는 저장이 성공했을 때만 실행
    print("[_saveCorpIntroToDatabase] 회사 소개 데이터 저장 완료");
  }

  // Combined 페이지에서 호출할 public 메서드
  Future<void> saveIntroData() async {
    setState(() {
      _isSaving = true;
    });
    try {
      String corpIntroduce = _firstTextController.text.trim();
      String corpDifferent = _secondTextController.text.trim();

      if (corpIntroduce.isEmpty || corpDifferent.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("모든 필드를 입력해주세요.")),
        );
        return;
      }

      await _saveCorpIntroToDatabase(corpIntroduce, corpDifferent);
    } catch (e) {
      throw e;
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0),
        child: TopNavigationBarNomalForm(
          title: '기업 기본 정보',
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
              Text(
                "기업 소개",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              Container(
                color: const Color(0xFFF3F3F3),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 30),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: _firstTextController,
                        focusNode: _firstFocusNode,
                        maxLength: 100,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black,
                        ),
                        maxLines: 5,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 10,
                          ),
                          labelText: '우리 회사는 어떤 회사인가요?',
                          labelStyle: const TextStyle(
                            fontSize: 15,
                            color: Colors.grey,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          alignLabelWithHint: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 50),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: _secondTextController,
                        focusNode: _secondFocusNode,
                        maxLength: 100,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black,
                        ),
                        maxLines: 5,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 10,
                          ),
                          labelText: '우리 회사는 무슨 일을 하는 회사인가요?',
                          labelStyle: const TextStyle(
                            fontSize: 15,
                            color: Colors.grey,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          alignLabelWithHint: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 50),
                    // ✅ 버튼 추가
                    Row(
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
                                    'corp_1');
                                debugPrint('📍 진행 상태 되돌림: corp_1');
                              }

                              if (mounted) {
                                // ✅ 이전 페이지로 이동
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        CorpCareerInput(corpId: corpId ?? ''),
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

                              setState(() {
                                _isSaving = true; // 저장 시작
                              });

                              try {
                                // 입력된 데이터 가져오기
                                String corpIntroduce =
                                    _firstTextController.text.trim();
                                String corpDifferent =
                                    _secondTextController.text.trim();

                                // 필수 입력 확인
                                if (corpIntroduce.isEmpty ||
                                    corpDifferent.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text("모든 필드를 입력해주세요.")),
                                  );
                                  setState(() {
                                    _isSaving = false;
                                  });
                                  return;
                                }

                                // 회사 소개 데이터 저장 시도
                                print("회사 소개 데이터 저장 시작");
                                try {
                                  await _saveCorpIntroToDatabase(
                                      corpIntroduce, corpDifferent);
                                  print("✅ 회사 소개 데이터 저장 완료");
                                } catch (saveError) {
                                  // ⚠️ 서버 저장 실패해도 캐시는 저장되어 있으므로 계속 진행
                                  print("⚠️ 서버 저장 실패 (캐시에는 저장됨): $saveError");
                                }

                                print("📍 다음 단계 진행: 진행 상태 저장 및 페이지 이동");

                                // ✅ 경력 입력 진행 상태 저장
                                final prefs =
                                    await SharedPreferences.getInstance();
                                final corpId = prefs.getString('corpId');
                                if (corpId != null && corpId.isNotEmpty) {
                                  await prefs.setString(
                                      'corp_career_input_progress_$corpId',
                                      'corp_3');
                                  debugPrint('📍 진행 상태 저장: corp_3');
                                }

                                // 저장이 다 끝났으니 _isSaving = false
                                setState(() {
                                  _isSaving = false;
                                });

                                print("🚀 다음 페이지로 이동 시도 (mounted: $mounted)");
                                if (mounted) {
                                  Navigator.of(context)
                                      .push(_createCardRoute());
                                  print("✅ Navigator.push 호출 완료");
                                }
                              } catch (e) {
                                print("데이터 저장 중 오류 발생: $e");
                                setState(() {
                                  _isSaving = false;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(
                                          "데이터 저장 중 오류가 발생했습니다. 다시 시도해주세요.")),
                                );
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
                    const SizedBox(height: 50),
                  ],
                ),
              ),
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
          const CorpCareerInputTarget(), // 이동할 다음 페이지 (corp_3)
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
