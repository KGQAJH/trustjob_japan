import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/text_combo_box.dart';
import 'components/textedit_txt.dart';
import 'components/calendar.dart';
import 'package:intl/intl.dart';


class UserCareerInput extends StatefulWidget {
  const UserCareerInput({Key? key}) : super(key: key);

  @override
  _UserCareerInputState createState() => _UserCareerInputState();
}

class _UserCareerInputState extends State<UserCareerInput> {
  String selectedLevel = "중학교"; // 상위 ComboBox에서 선택된 학력 수준
  String? selectedSubItem; // 하위 ComboBox에서 선택된 값
  String selectedDuration = "기간을 선택하세요";
  List<String> items = ["졸업", "졸업 예정", "자퇴", "검정고시"]; // 하위 ComboBox 항목

  // 학력 수준에 따른 항목 반환
  List<String> _getItems(String level) {
    switch (level) {
      case "중학교":
      case "고등학교":
        return ["졸업", "졸업 예정", "자퇴", "검정고시"];
      case "대학교":
      case "대학원":
        return ["졸업", "졸업 예정", "자퇴", "휴학"];
      default:
        return [];
    }
  }

  void _onMainComboBoxChanged(String? value) {
    if (value != null) {
      setState(() {
        selectedLevel = value;
        items = _getItems(value); // 하위 ComboBox 항목 업데이트
        selectedSubItem = null; // 서브 콤보박스 값 초기화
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
            maintext: "기본정보",
            subtext: "를 입력해주세요.",
            total: 5,
            current: 1,
            color: Color(0xFF7851A9), // 보라색
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF3F3F3),
                padding: const EdgeInsets.symmetric(vertical: 0),
                child: Column(
                  children: [
                    const SizedBox(height: 30),
                    // 상위 ComboBox
                    ComboBox(
                      mainText: "최종학력",
                      subText: "클릭하여 선택",
                      items: ["중학교", "고등학교", "대학교", "대학원"], // 선택 항목
                      onItemSelected: _onMainComboBoxChanged,
                    ),
                    // 하위 ComboBox
                    ComboBox(
                      mainText: "졸업 상태",
                      subText: "선택하세요",
                      items: items, // 동적으로 변경된 하위 항목
                      initialValue: selectedSubItem, // 초기값 전달
                      onItemSelected: (value) {
                        setState(() {
                          selectedSubItem = value; // 서브 콤보박스 선택값 업데이트
                        });
                      },
                    ),
                    TextEdit(mainText: "학교명", subText: "최종학력 학교명 입력"),
                    CareerDurationPicker(
                      onDateRangeSelected: (range) {
                        if (range != null) {
                          setState(() {
                            selectedDuration =
                                "${DateFormat('yyyy-MM-dd').format(range.start)} ~ ${DateFormat('yyyy-MM-dd').format(range.end)}";
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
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
