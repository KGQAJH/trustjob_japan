import 'package:flutter/material.dart';
import 'corp_career_input_1.dart';
import 'corp_career_input_2.dart';
import 'corp_career_input_3.dart';
import 'corp_career_input_4.dart';
import 'popup/popup_complete_corp.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'popup/msgbox_movement.dart';
import 'match_card_all_list_corp.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class CombinedCorpCareerPage extends StatefulWidget {
  final String corpId;
  final bool isEditMode;

  const CombinedCorpCareerPage({
    Key? key,
    required this.corpId,
    this.isEditMode = false,
  }) : super(key: key);

  @override
  _CombinedCorpCareerPageState createState() => _CombinedCorpCareerPageState();
}

class _CombinedCorpCareerPageState extends State<CombinedCorpCareerPage> {
  // 각 하위 페이지의 State에 접근하기 위한 GlobalKey (State 클래스는 public이어야 합니다)
  final GlobalKey<CorpCareerInputState> corpCareerInputKey =
      GlobalKey<CorpCareerInputState>();
  final GlobalKey<CorpCareerInputDataState> corpCareerInputDataKey =
      GlobalKey<CorpCareerInputDataState>();
  final GlobalKey<CorpCareerInputTargetState> corpCareerInputTargetKey =
      GlobalKey<CorpCareerInputTargetState>();
  final GlobalKey<CorpCareerInputKeyWordState> corpCareerInputKeyWordKey =
      GlobalKey<CorpCareerInputKeyWordState>();

  @override
  void initState() {
    super.initState();

    if (widget.isEditMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fetchCorpCareerData();
      });
    }
  }

  Future<void> _fetchCorpCareerData() async {
    final url =
        Uri.parse("http://43.203.226.194:3000/InquireCorp/${widget.corpId}");
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final jsonResult = jsonDecode(response.body);
      final data = jsonResult['data'];

      print("📦 서버 전체 응답: $data");

      corpCareerInputKey.currentState?.setData(data['users']);
      corpCareerInputDataKey.currentState?.setData(data['corp_intro']);
      corpCareerInputTargetKey.currentState?.setData(data['job_preferences']);
      corpCareerInputKeyWordKey.currentState?.setData(data['user_keywords']);
    } else {
      print("❌ 기업 정보 요청 실패: ${response.statusCode}");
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
                  CorpCareerInput(key: corpCareerInputKey),
                  const SizedBox(height: 20),
                  CorpCareerInputData(key: corpCareerInputDataKey),
                  const SizedBox(height: 20),
                  CorpCareerInputTarget(key: corpCareerInputTargetKey),
                  const SizedBox(height: 20),
                  CorpCareerInputKeyWord(key: corpCareerInputKeyWordKey),
                  const SizedBox(height: 50),
                  // 저장하기 버튼 – 각 페이지의 public 저장 메서드를 순차 호출 후 CompletePopup_corp 노출
                  ElevatedButton(
                    onPressed: () async {
                      try {
                        final corpId = widget.corpId;

                        // (1) 각 위젯에서 값 수집
                        final intro = {
                          "corp_introduce": corpCareerInputDataKey
                                  .currentState?.corpIntroduce ??
                              "",
                          "corp_different": corpCareerInputDataKey
                                  .currentState?.corpDifferent ??
                              "",
                        };

                        final jobPreferences = {
                          "selected_work_types": corpCareerInputTargetKey
                                  .currentState?.selectedWorkTypes
                                  .toList() ??
                              [],
                          "selected_locations": corpCareerInputTargetKey
                                  .currentState?.selectedLocations ??
                              [],
                          "selected_jobs": corpCareerInputTargetKey
                                  .currentState?.selectedJobs ??
                              [],
                          "work_period": corpCareerInputTargetKey
                                  .currentState?.workPeriod ??
                              "",
                          "work_date":
                              corpCareerInputTargetKey.currentState?.workDate ??
                                  "",
                          "work_pay":
                              corpCareerInputTargetKey.currentState?.workPay ??
                                  "",
                          "gender_no_pref":
                              corpCareerInputTargetKey.currentState?.gender ??
                                  2,
                          "career_no_pref":
                              corpCareerInputTargetKey.currentState?.career ??
                                  2,
                          "nationality_no_pref": corpCareerInputTargetKey
                                  .currentState?.nationality ??
                              2,
                          "worker_age": corpCareerInputTargetKey
                                  .currentState?.birthYear ??
                              "",
                        };

                        final userKeywords = {
                          "job_experience": corpCareerInputKeyWordKey
                                  .currentState?.selectedLocations ??
                              [],
                          "mbti": corpCareerInputKeyWordKey
                                  .currentState?.selectedJobs ??
                              [],
                          "appeal_status": corpCareerInputKeyWordKey
                                  .currentState?.selectedStatuses ??
                              [],
                          "self_intro": corpCareerInputKeyWordKey
                                  .currentState?.taskController.text ??
                              "",
                        };

                        // (2) 조건에 따라 필요한 데이터만 담기
                        final Map<String, dynamic> requestBody = {
                          "corpId": corpId,
                        };

                        if (intro.values.any((v) => v.isNotEmpty)) {
                          requestBody["intro"] = intro;
                        }

                        if (jobPreferences.values
                            .any((v) => v != null && v.toString().isNotEmpty)) {
                          requestBody["job_preferences"] = jobPreferences;
                        }

                        if (userKeywords.values
                            .any((v) => v != null && v.toString().isNotEmpty)) {
                          requestBody["user_keywords"] = userKeywords;
                        }

                        // (3) 전송
                        final url = Uri.parse(
                            "http://43.203.226.194:3000/update_corp/$corpId");
                        final response = await http.post(
                          url,
                          headers: {'Content-Type': 'application/json'},
                          body: jsonEncode(requestBody),
                        );

                        print("✅ 전송 데이터: $requestBody");
                        print(
                            "✅ 응답 상태: ${response.statusCode}, 내용: ${response.body}");

                        // (4) 결과 처리
                        if (response.statusCode == 200) {
                          await msgbox(
                            context,
                            "저장 완료",
                            "회사 정보가 저장되었습니다.",
                            Icons.check_circle,
                            true,
                            () {
                              Navigator.pushNamedAndRemoveUntil(
                                context,
                                '/profile_corp',
                                (Route<dynamic> route) => false,
                                arguments: {"corpId": corpId},
                              );
                            },
                          );
                        } else {
                          throw Exception("서버 오류 발생: ${response.body}");
                        }
                      } catch (e) {
                        print("❌ 저장 중 오류 발생: $e");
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
