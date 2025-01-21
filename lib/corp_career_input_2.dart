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
  _CorpCareerInputDataState createState() => _CorpCareerInputDataState();
}

class _CorpCareerInputDataState extends State<CorpCareerInputData> {
  // 첫 번째 텍스트필드 용
  final TextEditingController _firstTextController = TextEditingController();
  final FocusNode _firstFocusNode = FocusNode();

  // 두 번째 텍스트필드 용
  final TextEditingController _secondTextController = TextEditingController();
  final FocusNode _secondFocusNode = FocusNode();

  // 서버 URL (백엔드 엔드포인트)
  final String serverUrl = "http://43.203.226.194:3000/corp_career_input2";

  bool _isSaving = false; // 현재 저장 중인지 여부

  // 사용자 ID 가져오기
  Future<String?> _getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) {
      print("유저 ID가 존재하지 않습니다. 로그인이 필요합니다.");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인 상태를 확인해주세요.")),
      );
    } else {
      print("현재 저장된 유저 ID: $userId");
    }
    return userId;
  }

  // 회사 소개 데이터를 저장하는 메서드
  Future<void> _saveCorpIntroToDatabase(
      String corpIntroduce, String corpDifferent) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        print("[_saveCorpIntroToDatabase] 유저 ID가 존재하지 않아 데이터 저장 불가.");
        return;
      }

      final requestData = {
        "userId": userId,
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

  // 다음 버튼 클릭 시 호출
  void _onNextButtonPressed() async {
    print("=== 저장 버튼 클릭됨 ===");
    print(
        "현재 회사 소개 데이터: ${_firstTextController.text}, ${_secondTextController.text}");

    setState(() {
      _isSaving = true; // 저장 시작
    });

    // 10초 후에도 _isSaving == true 라면, "아직 대기 중" 로그 출력
    Future.delayed(const Duration(seconds: 10), () {
      if (_isSaving) {
        print("[DEBUG] 10초 지났지만 아직 요청 대기 중입니다...");
      }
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

      print("모든 데이터 저장 완료. 다음 페이지로 이동합니다.");

      // 저장이 다 끝났으니 _isSaving = false
      setState(() {
        _isSaving = false;
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const CorpCareerInputTarget(),
        ),
      );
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
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      body: Column(
        children: [
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "정보 입력!"),
          const Progress(
            maintext: "우리 업체의 특징",
            subtext: "을 입력해주세요.",
            total: 4,
            current: 2,
            color: Color(0xFF7851A9),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF3F3F3),
                padding: const EdgeInsets.symmetric(vertical: 0),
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
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
          InputBottomNavigationBar(
            previous: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const CorpCareerInput(),
                ),
              );
            },
            next: () {
              _onNextButtonPressed();
            },
          ),
        ],
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}
