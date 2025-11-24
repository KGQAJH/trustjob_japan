// corp_career_input2_edit.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../components/top_navigation_bar_nomal_form.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CorpCareerInputDataEdit extends StatefulWidget {
  final String corpId;
  final Map<String, dynamic> introData;

  const CorpCareerInputDataEdit({
    Key? key,
    required this.corpId,
    required this.introData,
  }) : super(key: key);

  @override
  CorpCareerInputDataEditState createState() => CorpCareerInputDataEditState();
}

class CorpCareerInputDataEditState extends State<CorpCareerInputDataEdit> {
  // 첫 번째 텍스트필드 용
  final TextEditingController _firstTextController = TextEditingController();
  final FocusNode _firstFocusNode = FocusNode();

  // 두 번째 텍스트필드 용
  final TextEditingController _secondTextController = TextEditingController();
  final FocusNode _secondFocusNode = FocusNode();

  String get corpIntroduce => _firstTextController.text;
  String get corpDifferent => _secondTextController.text;

  // 서버 URL (백엔드 엔드포인트)
  final String serverUrl = "https://api.itlab.io.kr/corp_career_input2";

  bool _isSaving = false; // 현재 저장 중인지 여부

  @override
  void initState() {
    super.initState();
    _loadIntroData();
  }

  void _loadIntroData() {
    setState(() {
      _firstTextController.text = widget.introData['corp_introduce'] ?? '';
      _secondTextController.text = widget.introData['corp_different'] ?? '';
    });
  }

  @override
  void dispose() {
    _firstTextController.dispose();
    _firstFocusNode.dispose();
    _secondTextController.dispose();
    _secondFocusNode.dispose();
    super.dispose();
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
        "intro": {
          "corp_introduce": corpIntroduce,
          "corp_different": corpDifferent,
        }
      };

      print("[_saveCorpIntroToDatabase] http.post 직전: $requestData");

      final url = Uri.parse("https://api.itlab.io.kr/update_corp/$corpId");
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
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('기업 소개가 성공적으로 수정되었습니다.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        print("[_saveCorpIntroToDatabase] 회사 소개 데이터 저장 실패: ${response.body}");
        throw Exception("회사 소개 데이터 저장 실패: ${response.body}");
      }
    } on TimeoutException catch (e) {
      print("[_saveCorpIntroToDatabase] 회사 소개 데이터 저장 중 타임아웃 발생: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('요청 시간이 초과되었습니다. 다시 시도해주세요.')),
      );
    } catch (e) {
      print("[_saveCorpIntroToDatabase] 회사 소개 데이터 저장 중 오류 발생: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저장 실패: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }

    // 여기는 저장이 성공했을 때만 실행
    print("[_saveCorpIntroToDatabase] 회사 소개 데이터 저장 완료");
  }

  // 저장 버튼 클릭 시 호출
  void _onSaveButtonPressed() async {
    print("=== 저장 버튼 클릭됨 ===");
    print(
        "현재 회사 소개 데이터: ${_firstTextController.text}, ${_secondTextController.text}");

    setState(() {
      _isSaving = true; // 저장 시작
    });

    try {
      // 입력된 데이터 가져오기
      String corpIntroduce = _firstTextController.text.trim();
      String corpDifferent = _secondTextController.text.trim();

      // 필수 입력 확인
      if (corpIntroduce.isEmpty || corpDifferent.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("모든 필드를 입력해주세요.")),
        );
        setState(() {
          _isSaving = false;
        });
        return;
      }

      // 회사 소개 데이터 저장
      print("회사 소개 데이터 저장 시작");
      await _saveCorpIntroToDatabase(corpIntroduce, corpDifferent);
      print("회사 소개 데이터 저장 완료");
    } catch (e) {
      print("데이터 저장 중 오류 발생: $e");
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("데이터 저장 중 오류가 발생했습니다. 다시 시도해주세요.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(80.0),
        child: TopNavigationBarNomalForm(
          title: '기업 소개 수정',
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
                "기업 기본 정보",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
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
                          labelText: '우리 업체는!',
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
                          labelText: '우리 업체의 차별점!',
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
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.grey,
                              ),
                              child: const Text("취소"),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed:
                                  _isSaving ? null : _onSaveButtonPressed,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xFFEAB349)),
                              child: _isSaving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      "저장하기",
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
