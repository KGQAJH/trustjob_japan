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
import 'profile_user.dart';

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
    _fetchUserCareerData(); // 이 함수가 서버에서 다시 career list 받아오는 함수여야 함

    if (widget.isEditMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {});
    }
  }

  Future<void> _fetchUserCareerData() async {
    final url =
        Uri.parse("http://43.203.226.194:3000/InquireUser/${widget.userId}");
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final jsonResult = jsonDecode(response.body);
      final data = jsonResult['data'];

      print("📦 서버 전체 응답: $data");

      // ✅ 학력/경력 포함
      if (userCareerInputKey.currentState != null) {
        userCareerInputKey.currentState?.setData(data);
      } else {
        print("❌ userCareerInputKey 상태 null");
      }

      // ✅ 채용조건
      if (userCareerJobKey.currentState != null) {
        userCareerJobKey.currentState?.setData(data['job_preferences']);
      } else {
        print("❌ userCareerJobKey 상태 null");
      }

      // ✅ 키워드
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
      keywords['height'] = keywords['height'] ?? "";
      keywords['body'] = keywords['body'] ?? "";
      keywords['face'] = keywords['face'] ?? "";

      if (userCareerKeyWordKey.currentState != null) {
        userCareerKeyWordKey.currentState?.setData(keywords);
      } else {
        print("❌ userCareerKeyWordKey 상태 null");
      }

      // ✅ 파일
      if (userCareerUploadKey.currentState != null) {
        userCareerUploadKey.currentState
            ?.setData((data['user_files'] ?? []) as List<dynamic>);
      } else {
        print("❌ userCareerUploadKey 상태 null");
      }
    } else {
      print("❌ 서버 요청 실패: ${response.statusCode}");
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
                  UserCareerInput(
                    key: userCareerInputKey,
                    userId: '',
                  ),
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
                        // ✅ 순차 저장, 실패 시 예외 발생
                        await userCareerInputKey.currentState
                            ?.saveDataToServer();
                        await userCareerJobKey.currentState?.saveJobData();
                        await userCareerKeyWordKey.currentState
                            ?.saveKeywordData();
                        await userCareerUploadKey.currentState
                            ?.uploadFilesToServer();

                        // ✅ 저장된 데이터 확인
                        final educationList =
                            userCareerInputKey.currentState?.getEducationList();
                        final careerList =
                            userCareerInputKey.currentState?.getCareerList();
                        if (careerList == null || careerList.isEmpty) {
                          print("❌ 경력 리스트 없음 또는 접근 실패");
                        }
                        final jobPref =
                            userCareerJobKey.currentState?.getJobPreferences();
                        final keywords =
                            userCareerKeyWordKey.currentState?.getKeywordData();

                        print("🧾 학력: $educationList");
                        print("📁 경력: $careerList");
                        print("⚙️ 채용조건: $jobPref");
                        print("🧠 키워드: $keywords");

                        // ✅ 서버 전송 payload 구성
                        final Map<String, dynamic> requestBody = {
                          "userId": widget.userId,
                        };

                        if (educationList != null &&
                            educationList.any((e) =>
                                e['school_name'] != null &&
                                e['school_name'].toString().isNotEmpty)) {
                          requestBody["educationList"] = educationList;
                        }

                        if (careerList != null && careerList.isNotEmpty) {
                          requestBody["careerList"] = careerList;
                        }

                        if (jobPref != null && jobPref.isNotEmpty) {
                          requestBody["jobPreferences"] = jobPref;
                        }

                        if (keywords != null && keywords.isNotEmpty) {
                          requestBody["keywords"] = keywords;
                        }

                        // ✅ 서버 전송
                        final url = Uri.parse(
                            "http://43.203.226.194:3000/update_user/${widget.userId}");
                        final response = await http.post(
                          url,
                          headers: {"Content-Type": "application/json"},
                          body: jsonEncode(requestBody),
                        );

                        // ✅ 응답 체크
                        if (response.statusCode != 200) {
                          if (!mounted) return;
                          throw Exception("전체 데이터 업데이트 실패");
                        }

                        // ✅ 저장 완료 팝업 + 페이지 이동
                        if (!mounted) return;
                        await msgbox(
                          context,
                          "저장 완료",
                          "유저 정보가 저장되었습니다.",
                          Icons.check_circle,
                          true,
                          () {
                            if (!mounted) return;
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    UserProfile(userId: widget.userId),
                              ),
                              (Route<dynamic> route) => false,
                            );
                          },
                        );
                      } catch (e) {
                        if (!mounted) return;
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
