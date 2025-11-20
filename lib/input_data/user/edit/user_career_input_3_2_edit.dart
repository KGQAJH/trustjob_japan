import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../components/top_navigation_bar_nomal_form.dart';

class UserCareerInputSelfIntroEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> extendedIntroData;

  const UserCareerInputSelfIntroEdit({
    Key? key,
    required this.userId,
    required this.extendedIntroData,
  }) : super(key: key);

  @override
  UserCareerInputSelfIntroEditState createState() =>
      UserCareerInputSelfIntroEditState();
}

class UserCareerInputSelfIntroEditState
    extends State<UserCareerInputSelfIntroEdit> {
  bool _isSaving = false;

  late FocusNode _focusNode1;
  late FocusNode _focusNode2;
  late FocusNode _focusNode3;

  final TextEditingController _introController1 = TextEditingController();
  final TextEditingController _introController2 = TextEditingController();
  final TextEditingController _introController3 = TextEditingController();

  @override
  void initState() {
    super.initState();
    _focusNode1 = FocusNode();
    _focusNode2 = FocusNode();
    _focusNode3 = FocusNode();
    _loadExtendedIntroData();
  }

  void _loadExtendedIntroData() {
    _introController1.text = widget.extendedIntroData['self_intro'] ?? '';
    _introController2.text = widget.extendedIntroData['self_intro2'] ?? '';
    _introController3.text = widget.extendedIntroData['self_intro3'] ?? '';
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

  Future<void> _saveSelfIntroData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse(
          'https://api.itlab.io.kr/user_career_input3/saveKeywordData');

      final data = {
        'userId': widget.userId,
        'self_intro': _introController1.text.trim(),
        'self_intro2': _introController2.text.trim(),
        'self_intro3': _introController3.text.trim(),
      };

      print('💾 [자기소개] 저장할 데이터: $data');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      print('📡 응답 상태: ${response.statusCode}');
      print('📡 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        // 서버가 { "ok": true, "message": "저장 완료" } 형태를 반환하므로 ok 필드를 확인
        final bool isSuccess =
            (responseData['ok'] == true) || (responseData['success'] == true);
        if (isSuccess) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('자기소개가 성공적으로 수정되었습니다.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        } else {
          throw Exception(responseData['message'] ?? '저장 실패');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('❌ 저장 실패: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('저장 실패: $e'),
          backgroundColor: Colors.red,
        ),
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
          title: '자기소개 수정',
        ),
      ),
      body: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          color: const Color.fromARGB(255, 255, 253, 253),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "자기소개 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 자기소개 1
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: TextField(
                  controller: _introController1,
                  focusNode: _focusNode1,
                  maxLines: 5,
                  maxLength: 100,
                  style: const TextStyle(fontSize: 15, color: Colors.black),
                  decoration: InputDecoration(
                    labelText: '나를 한줄로 표현',
                    hintText: '나를 한줄로 표현해 주세요!',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),

              // 자기소개 2
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: TextField(
                  controller: _introController2,
                  focusNode: _focusNode2,
                  maxLines: 5,
                  maxLength: 100,
                  style: const TextStyle(fontSize: 15, color: Colors.black),
                  decoration: InputDecoration(
                    labelText: '나의 경험·경력',
                    hintText: '나의 경험·경력을 이야기해 주세요!',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),

              // 자기소개 3
              Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: TextField(
                  controller: _introController3,
                  focusNode: _focusNode3,
                  maxLines: 5,
                  maxLength: 100,
                  style: const TextStyle(fontSize: 15, color: Colors.black),
                  decoration: InputDecoration(
                    labelText: '가치관·성격·일하는 방식',
                    hintText: '가치관·성격·일하는 방식을 이야기해 주세요!',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),

              // 저장 버튼
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                      child: const Text("취소"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveSelfIntroData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFEAB349),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                      child: _isSaving
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              '저장하기',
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
            ],
          ),
        ),
      ),
    );
  }
}
