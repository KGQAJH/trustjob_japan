import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/add_frame.dart';
import 'popup/popup_add_career.dart';
import 'components/input_bottom_navigation.dart';


class UserCareerInputJob extends StatefulWidget {
  const UserCareerInputJob({Key? key}) : super(key: key);

  @override
  _UserCareerInputState createState() => _UserCareerInputState();
}

class _UserCareerInputState extends State<UserCareerInputJob> {
  

  final int groupLimit = 2;
  

  int careerCount = 0;
  final int careerLimit = 3;
  List<Map<String, String>> careers = [];
  // 학력 상태 리스트
  List<Map<String, String?>> educationData = [];
  bool _isDialogOpen = false;

  @override
  void initState() {
    super.initState();
  }


  void _showPopupAddCareer({Map<String, String>? existingCareer, int? index}) async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => PopupAddCareer(
        existingCareer: existingCareer,
      ),
    );

    _isDialogOpen = false;

    if (result != null && mounted) {
      setState(() {
        if (index != null) {
          careers[index] = result;
        } else {
          careers.add(result);
          careerCount++;
        }
      });
    }
  }
            

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      body: Column(
        children: [
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "이력서 정보 입력!"),
          const Progress(
            maintext: "희망 근무조건",
            subtext: "을 입력해주세요.",
            total: 4,
            current: 2,
            color: Color(0xFF7851A9),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF3F3F3),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 30),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 25),
                      child: AddFrame(
                        text: "+ 위치 추가하기",
                        limit: careerLimit,
                        currentCount: careers.length,
                        onAddFrame: () {
                          if (careers.length < careerLimit) {
                            _showPopupAddCareer();
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 25),
                      child: AddFrame(
                        text: "+ 업직종 추가하기",
                        limit: careerLimit,
                        currentCount: careers.length,
                        onAddFrame: () {
                          if (careers.length < careerLimit) {
                            _showPopupAddCareer();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          InputBottomNavigationBar(
              previous: null,
              next: null,),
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