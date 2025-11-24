import 'package:flutter/material.dart';
import '../../../components/top_navigation_bar_nomal_form.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CorpCareerInputKeyWordEdit extends StatefulWidget {
  final String corpId;
  final Map<String, dynamic> keywordsData;

  const CorpCareerInputKeyWordEdit({
    Key? key,
    required this.corpId,
    required this.keywordsData,
  }) : super(key: key);

  @override
  CorpCareerInputKeyWordEditState createState() =>
      CorpCareerInputKeyWordEditState();
}

class CorpCareerInputKeyWordEditState
    extends State<CorpCareerInputKeyWordEdit> {
  bool _isDialogOpen = false;

  bool _isSaving = false;

  // self_intro TextField 컨트롤러들 추가
  final TextEditingController _introController1 = TextEditingController();
  final TextEditingController _introController2 = TextEditingController();
  final TextEditingController _introController3 = TextEditingController();
  final FocusNode _focusNode1 = FocusNode();
  final FocusNode _focusNode2 = FocusNode();
  final FocusNode _focusNode3 = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadKeywordsData();
  }

  void _loadKeywordsData() {
    // self_intro 데이터 로드
    _introController1.text = widget.keywordsData['self_intro'] ?? '';
    _introController2.text = widget.keywordsData['self_intro2'] ?? '';
    _introController3.text = widget.keywordsData['self_intro3'] ?? '';
  }

  @override
  void dispose() {
    _introController1.dispose();
    _introController2.dispose();
    _introController3.dispose();
    _focusNode1.dispose();
    _focusNode2.dispose();
    _focusNode3.dispose();
    super.dispose();
  }

  /// 서버로 데이터 전송하는 API 호출 메서드
  Future<void> saveCorpKeywordData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final corpId = prefs.getString('corpId');

      if (corpId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("로그인이 필요합니다.")),
        );
        setState(() {
          _isSaving = false;
        });
        return;
      }

      final Map<String, dynamic> payload = {'corpId': corpId};

      // self_intro 필드들 추가
      payload['self_intro'] = _introController1.text.trim();
      payload['self_intro2'] = _introController2.text.trim();
      payload['self_intro3'] = _introController3.text.trim();

      debugPrint('📤 전송할 데이터: $payload');

      final response = await http.post(
        Uri.parse(
            'https://api.itlab.io.kr/corp_career_input4/saveCorpKeywordData'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        print("키워드 정보 저장 성공!");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("키워드 정보가 성공적으로 수정되었습니다."),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        print("저장 실패: ${response.body}");
        throw Exception("저장에 실패했습니다: ${response.body}");
      }
    } catch (e) {
      print("서버 오류 발생: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("저장 실패: $e")),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(80.0),
        child: TopNavigationBarNomalForm(
          title: '키워드 정보 수정',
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
                "키워드 정보 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 키워드 소개 TextField 3개 추가
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _introController1,
                  focusNode: _focusNode1,
                  maxLines: 5,
                  maxLength: 200,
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

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _introController2,
                  focusNode: _focusNode2,
                  maxLines: 5,
                  maxLength: 200,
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

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _introController3,
                  focusNode: _focusNode3,
                  maxLines: 5,
                  maxLength: 200,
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

              // 키워드 소개 버튼 섹션
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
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
                              child: const Text("취소"),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isSaving ? null : saveCorpKeywordData,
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
