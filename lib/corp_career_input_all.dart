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

class CombinedCorpCareerPage extends StatelessWidget {
  CombinedCorpCareerPage({Key? key}) : super(key: key);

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
                        await corpCareerInputKey.currentState
                            ?.saveDataToServer();
                        await corpCareerInputDataKey.currentState
                            ?.saveIntroData();
                        await corpCareerInputTargetKey.currentState
                            ?.saveWorkConditions();
                        await corpCareerInputKeyWordKey.currentState
                            ?.saveCorpKeywordData();
                        // 저장 완료 후 msgbox를 호출하고, 확인 버튼 클릭 시 MatchCardAllListCorp 페이지로 이동
// ↙︎ 1) SharedPreferences 에서 corpId 가져오기
                        final prefs = await SharedPreferences.getInstance();
                        final corpId = prefs.getString('corpId') ?? "-1";

                        // ↙︎ 2) 저장 완료 알림만 띄우고, 확인 시 “매칭 리스트”로 직행
                        await msgbox(
                          context,
                          "저장 완료",
                          "회사 정보가 저장되었습니다.",
                          Icons.check_circle,
                          true,
                          () {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MatchCardAllListCorp(
                                  title: "내 모든 매칭 리스트",
                                  corpId: corpId, // ★ 반드시 실제 corpId 전달
                                ),
                              ),
                              (route) => false, // 스택 초기화 → 뒤로가기로 입력 페이지 안 돌아옴
                            );
                          },
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("저장 중 오류 발생")),
                        );
                      }
                    },
                    child: const Text("저장하기"),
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
