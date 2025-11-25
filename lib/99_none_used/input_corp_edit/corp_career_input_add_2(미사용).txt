import 'package:flutter/material.dart';
import '../../components/add_frame.dart';
import '../../components/popup/popup_all_complete_corp.dart';
import '../../components/popup/popup_keyword.dart';
import '../../components/input_bottom_navigation.dart';
import '../user/3_select_job_category.dart'; //유저 2페이지
import '../user/00_ocr_image.dart'; //유저 4페이지
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../my_profile/user/profile_user.dart';
import '../../components/popup/popup_state.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/popup/popup_all_complete.dart';

class corpCareerState extends StatefulWidget {
  const corpCareerState({Key? key}) : super(key: key);

  @override
  corpCareerInputStateState createState() => corpCareerInputStateState();
}

class corpCareerInputStateState extends State<corpCareerState> {
  bool _isDialogOpen = false;
  bool _isSaving = false;

  // 각 섹션별 선택 상태
  String? selectedHeight;
  String? selectedBody;
  String? selectedFace;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  /// 1. 서버로 데이터 전송하는 API 호출 메서드 추가
  Future<void> _saveKeywordData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    final payload = {
      'corpId': corpId,
      'height': selectedHeight,
      'body': selectedBody,
      'face': selectedFace,
    };

    try {
      final response = await http.post(
        Uri.parse(
            'https://api.itlab.io.kr/corp_career_input3/saveKeywordData'), // 서버 주소 입력
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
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
      "height": selectedHeight,
      "body": selectedBody,
      "face": selectedFace,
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

              // 본문
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    WorkInputStateWrap(
                      onChanged: ({
                        required double height, // ← double 로 수정
                        required List<String> body,
                        required List<String> face,
                      }) {
                        setState(() {
                          selectedHeight =
                              height.round().toString(); // String 으로 저장
                          selectedBody = body.isNotEmpty ? body.first : null;
                          selectedFace = face.isNotEmpty ? face.first : null;
                        });

                        debugPrint('선택한 키       : $selectedHeight');
                        debugPrint('선택한 체형     : $selectedBody');
                        debugPrint('선택한 얼굴형   : $selectedFace');
                      },
                    ),
                    const SizedBox(height: 50),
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
                              child: const Text("뒤로"),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                if (_isSaving) return; // 중복 클릭 방지
                                await _saveKeywordData(); // 1️⃣ 실제 서버 저장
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
          const AllCompletePopupCorp(
        type: '',
        corpId: '',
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
}


