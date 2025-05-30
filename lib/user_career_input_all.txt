import 'package:flutter/material.dart';
import 'user_career_input_1.dart';
import 'user_career_input_2.dart';
import 'user_career_input_3.dart';
import 'user_career_input_4.dart';
import 'popup/popup_complete.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'popup/msgbox_movement.dart';
import 'match_card_all_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserCareerAllPage extends StatefulWidget {
  const UserCareerAllPage({super.key});

  @override
  State<UserCareerAllPage> createState() => _UserCareerAllPageState();
}

class _UserCareerAllPageState extends State<UserCareerAllPage> {
  final userCareerInputKey = GlobalKey<UserCareerInputState>();
  final userCareerJobKey = GlobalKey<UserCareerInputJobState>();
  final userCareerKeyWordKey = GlobalKey<UserCareerInputKeyWordState>();
  final userCareerUploadKey = GlobalKey<UserCareerUploadFileState>();

  /* ★ 로그인한 userId를 로컬에서 읽어오기 */
  late Future<String> _userIdF;

  @override
  void initState() {
    super.initState();
    _userIdF = _loadUserId();
  }

  Future<String> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('userId') ?? '';
    if (uid.isEmpty) throw Exception('userId 없음');
    return uid;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _userIdF,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final userId = snapshot.data!; // 실제 userId 확보

        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            // ★ 노치·홈 인디케이터 보호
            child: Column(
              children: [
                const FixedBar(), // (1) 최상단 고정
                const TopNavigationBarNomalForm(title: "상세보기"),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),

                        /* ★ userId 채워서 전달 */
                        UserCareerInput(
                          key: userCareerInputKey,
                          userId: userId,
                        ),
                        const SizedBox(height: 20),
                        UserCareerInputJob(key: userCareerJobKey),
                        const SizedBox(height: 20),
                        UserCareerInputKeyWord(key: userCareerKeyWordKey),
                        const SizedBox(height: 20),
                        UserCareerUploadFile(key: userCareerUploadKey),
                        const SizedBox(height: 50),
                        ElevatedButton(
                          onPressed: () async {
                            try {
                              await userCareerInputKey.currentState
                                  ?.saveDataToServer();
                              await userCareerJobKey.currentState
                                  ?.saveJobData();
                              await userCareerKeyWordKey.currentState
                                  ?.saveKeywordData();
                              await userCareerUploadKey.currentState
                                  ?.uploadFilesToServer();

                              await msgbox(
                                context,
                                "저장 완료",
                                "회사 정보가 저장되었습니다.",
                                Icons.check_circle,
                                true,
                                () {
                                  Navigator.pushNamedAndRemoveUntil(
                                    context,
                                    '/loading',
                                    (_) => false,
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
          ),
        );
      },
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
