import 'package:flutter/material.dart';
import '../../components/add_frame.dart';
import '../../components/popup/popup_keyword.dart';
import '../../components/input_bottom_navigation.dart';
import '3_select_job_category.dart'; //유저 2페이지
import '00_ocr_image.dart'; //유저 4페이지
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../my_profile/user/profile_user.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/popup/popup_state_basic.dart';
import '../../maching_card/user/match_card_all_list.dart'; // ✅ 추가: 데일리 페이지로 이동

class UserCareerbasicState extends StatefulWidget {
  const UserCareerbasicState({Key? key}) : super(key: key);

  @override
  UserCareerInputbasicState createState() => UserCareerInputbasicState();
}

class UserCareerInputbasicState extends State<UserCareerbasicState> {
  bool _isDialogOpen = false;
  bool _isSaving = false;

  // 각 섹션별 선택 상태
  List<String> selectedSmoke = [];
  List<String> selectedDrunk = [];
  List<String> selectedReligion = [];
  List<String> selectedSpecialty = [];

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      selectedSmoke = List<String>.from(keywordData['smoke'] ?? []);
      selectedDrunk = List<String>.from(keywordData['drunk'] ?? []);
      selectedReligion = List<String>.from(keywordData['religion'] ?? []);
      selectedSpecialty = List<String>.from(keywordData['specialty'] ?? []);
    });
  }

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
    final userId = prefs.getString('userId');

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    final Map<String, dynamic> payload = {'userId': userId};

    if (selectedSmoke.isNotEmpty) payload['smoke'] = selectedSmoke;
    if (selectedDrunk.isNotEmpty) payload['drunk'] = selectedDrunk;
    if (selectedReligion.isNotEmpty) payload['religion'] = selectedReligion;
    if (selectedSpecialty.isNotEmpty) payload['specialty'] = selectedSpecialty;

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
      "smoke": selectedSmoke,
      "drunk": selectedDrunk,
      "religion": selectedReligion,
      "specialty": selectedSpecialty,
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
              Text('추가.음주/흡연/종교/특기',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              // 본문
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    WorkInputStateWrap2(
                      onChanged: ({
                        required List<String> smoke,
                        required List<String> drunk,
                        required List<String> religion,
                        required List<String> specialty,
                      }) {
                        setState(() {
                          selectedSmoke = smoke;
                          selectedDrunk = drunk;
                          selectedReligion = religion;
                          selectedSpecialty = specialty;
                        });

                        debugPrint('선택한 흡연여부     : $smoke');
                        debugPrint('선택한 음주여부    : $drunk');
                        debugPrint('선택한 종교: $religion');
                        debugPrint('선택한 특기: $specialty');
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
                                setState(() => _isSaving = true);

                                await _saveKeywordData(); // 1️⃣ 실제 서버 저장

                                setState(() => _isSaving = false);

                                if (mounted) {
                                  // ✅ 추가 정보 입력 완료 - 데일리 페이지로 이동
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  final userId = prefs.getString('userId');

                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) => MatchCardAllList(
                                        title: "데일리",
                                        userId: userId ?? '',
                                        currentUserType: 'user',
                                      ),
                                    ),
                                  );
                                }
                              },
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
}
