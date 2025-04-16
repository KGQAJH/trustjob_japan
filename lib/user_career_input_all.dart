import 'package:flutter/material.dart';
import 'user_career_input_1.dart';
import 'user_career_input_2.dart';
import 'user_career_input_3.dart';
import 'user_career_input_4.dart';
import 'popup/popup_complete.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'popup/msgbox_movement.dart';
import 'match_card_all_list.dart';

class CombinedCareerPage extends StatelessWidget {
  CombinedCareerPage({Key? key}) : super(key: key);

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

                        // 저장 완료 후 msgbox를 호출하고, 확인 버튼 클릭 시 MatchCardAllListCorp 페이지로 이동
                        await msgbox(
                          context,
                          "저장 완료", // 제목
                          "회사 정보가 저장되었습니다.", // 메시지
                          Icons.check_circle, // 아이콘 (원하는 아이콘 선택)
                          true, // yesOnly: 확인 버튼만 노출
                          () {
                            // onYesPressed 콜백에서 '/loading' 경로로 이동
                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              '/loading', // 앱 엔트리 스크린 경로
                              (Route<dynamic> route) => false,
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
