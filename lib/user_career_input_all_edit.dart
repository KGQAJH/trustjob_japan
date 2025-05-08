import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'user_career_input_1.dart';
import 'user_career_input_2.dart';
import 'user_career_input_3.dart';
import 'user_career_input_4.dart';
import 'popup/popup_complete.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'popup/msgbox_movement.dart';
import 'match_card_all_list.dart';

class CombinedCareerPageedit extends StatefulWidget {
  final String userId;
  final bool isEditMode;

  const CombinedCareerPageedit({
    Key? key,
    required this.userId,
    this.isEditMode = false,
  }) : super(key: key);

  @override
  _CombinedCareerPageState createState() => _CombinedCareerPageState();
}

class _CombinedCareerPageState extends State<CombinedCareerPageedit> {
  // 각 하위 페이지의 State에 접근하기 위한 GlobalKey 생성 (각 State 클래스는 public이어야 합니다)
  final GlobalKey<UserCareerInputState> userCareerInputKey =
      GlobalKey<UserCareerInputState>();
  final GlobalKey<UserCareerInputJobState> userCareerJobKey =
      GlobalKey<UserCareerInputJobState>();
  final GlobalKey<UserCareerInputKeyWordState> userCareerKeyWordKey =
      GlobalKey<UserCareerInputKeyWordState>();
  final GlobalKey<UserCareerUploadFileState> userCareerUploadKey =
      GlobalKey<UserCareerUploadFileState>();

  @override
  void initState() {
    super.initState();

    // ✅ isEditMode면 데이터를 미리 불러와서 자식 위젯에 전달
    if (widget.isEditMode) {
      _fetchUserCareerData();
    }
  }

  Future<void> _fetchUserCareerData() async {
    final url =
        Uri.parse("http://43.203.226.194:3000/InquireUser/${widget.userId}");
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final jsonResult = jsonDecode(response.body);
      final data = jsonResult['data'];

      // 하위 위젯에 데이터 전달
      userCareerInputKey.currentState?.setData(data); // 학력 + 경력 포함
      userCareerJobKey.currentState?.setData(data['job_preferences']);

      // 키워드 → JSON decode 후 전달
      var keywords = data['user_keywords'] ?? {};
      if (keywords['job_experience'] is String) {
        keywords['job_experience'] = jsonDecode(keywords['job_experience']);
      }
      if (keywords['mbti'] is String) {
        keywords['mbti'] = jsonDecode(keywords['mbti']);
      }
      if (keywords['appeal_status'] is String) {
        keywords['appeal_status'] = jsonDecode(keywords['appeal_status']);
      }
      userCareerKeyWordKey.currentState?.setData(keywords);

      // 업로드 파일 → 그대로 전달
      userCareerUploadKey.currentState
          ?.setData((data['user_files'] ?? []) as List<dynamic>);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // 바탕을 흰색으로 설정
      body: Column(
        children: [
          // (1) 최상단 고정 영역
          const FixedBar(),
          // (2) 상단 네비게이션 바
          TopNavigationBarNomalForm(title: "상세보기"),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  UserCareerInput(key: userCareerInputKey),
                  const SizedBox(height: 20),
                  UserCareerInputJob(key: userCareerJobKey),
                  const SizedBox(height: 20),
                  UserCareerInputKeyWord(key: userCareerKeyWordKey),
                  const SizedBox(height: 20),
                  UserCareerUploadFile(key: userCareerUploadKey),
                  const SizedBox(height: 50),
                  // 저장하기 버튼 클릭 시, CompletePopup 팝업을 노출하도록 수정
                  ElevatedButton(
                    onPressed: () async {
                      try {
                        await userCareerInputKey.currentState
                            ?.saveDataToServer();
                        await userCareerJobKey.currentState?.saveJobData();
                        await userCareerKeyWordKey.currentState
                            ?.saveKeywordData();
                        await userCareerUploadKey.currentState
                            ?.uploadFilesToServer();
                        // 모든 데이터 한번에 가져오기
                        final educationList = userCareerInputKey.currentState
                                ?.getEducationList() ??
                            [];
                        final careerList =
                            userCareerInputKey.currentState?.getCareerList() ??
                                [];
                        final jobPref = userCareerJobKey.currentState
                                ?.getJobPreferences() ??
                            {};
                        final keywords = userCareerKeyWordKey.currentState
                                ?.getKeywordData() ??
                            {};

// 서버로 한번에 전송
                        final url = Uri.parse(
                            "http://43.203.226.194:3000/update_user/${widget.userId}");
                        final response = await http.post(
                          url,
                          headers: {"Content-Type": "application/json"},
                          body: jsonEncode({
                            "userId": widget.userId,
                            "educationList": educationList,
                            "careerList": careerList,
                            "jobPreferences": jobPref,
                            "keywords": keywords,
                          }),
                        );

                        if (response.statusCode != 200) {
                          if (!mounted) return; // ✅ 이거 추가

                          throw Exception("전체 데이터 업데이트 실패");
                        }

                        // 저장 완료 후 msgbox를 호출하고, 확인 버튼 클릭 시 MatchCardAllListCorp 페이지로 이동
                        await msgbox(
                          context,
                          "저장 완료",
                          "회사 정보가 저장되었습니다.",
                          Icons.check_circle,
                          true,
                          () {
                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              '/profile_user',
                              (Route<dynamic> route) => false,
                              arguments: {"userId": widget.userId},
                            );
                          },
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("저장 중 오류 발생")),
                        );
                      }
                    },
                    child: const Text("정보 수정하기"),
                  ),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ✔ 상단 고정 바
class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
