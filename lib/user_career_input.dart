import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/text_combo_box.dart';
import 'components/textedit_txt.dart';
import 'components/calendar.dart';
import 'package:intl/intl.dart';
import 'components/upload_img.dart';
import 'components/add_frame.dart';
import 'popup/popup_add_career.dart';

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
  List<int> widgetGroupKeys = []; // 추가된 그룹 고유 키 리스트
  int currentKey = 0; // 고유 키 생성용 카운터
  int groupCount = 0; // 추가된 그룹의 개수

  final int groupLimit = 2; // 학력 그룹 최대 추가 가능 수

  // 경력 추가를 위한 변수
  int careerCount = 0; // 현재 추가된 경력의 수
  final int careerLimit = 3; // 경력 추가 최대 개수

  @override
  void initState() {
    super.initState();
  }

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

  // 그룹화된 위젯을 생성하는 메서드
  Widget _buildWidgetGroup({bool hasRemoveButton = false, required int key}) {
    return Column(
      key: ValueKey(key), // 고유 키를 사용하여 위젯 식별
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ComboBox(
          mainText: "최종학력",
          subText: "클릭하여 선택",
          items: ["중학교", "고등학교", "대학교", "대학원"], // 선택 항목
          onItemSelected: _onMainComboBoxChanged,
        ),
        ComboBox(
          mainText: "상태",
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
        if (hasRemoveButton)
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.only(right: 5),
              height: 42,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        widgetGroupKeys.remove(key);
                        groupCount--;
                      });
                    },
                    child: const Icon(
                      Icons.remove_circle,
                      color: Colors.red,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 5),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        widgetGroupKeys.remove(key);
                        groupCount--;
                      });
                    },
                    child: const Text(
                      "제거",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.red,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // 그룹 추가 함수
  void _addGroup() {
    setState(() {
      if (groupCount < 2) {
        widgetGroupKeys.add(currentKey++); // 고유 키 생성 및 추가
        groupCount++;
      }
    });
  }

    // 경력 추가 팝업을 표시하는 메서드
  void showPopupAddCareer(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true, // 화면 전체를 덮도록 설정
    backgroundColor: Colors.transparent, // 모달 배경 투명
    builder: (BuildContext context) {
      return FractionallySizedBox(
        heightFactor: 0.7, // 화면 높이의 90% 사용
        child: PopupAddCareer(),
      );
    },
  );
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
                    UploadImg(
                      main: "프로필 이미지 업로드",
                      sub: "추가",
                      numbers:1,
                    ),
                    const SizedBox(height: 30),
                    _buildWidgetGroup(hasRemoveButton: false, key: -1),
                    const SizedBox(height: 30),
                    ...widgetGroupKeys.map((key) => _buildWidgetGroup(
                          hasRemoveButton: true,
                          key: key,
                        )),
                    AddFrame(
                      text: "+ 학력 추가하기",
                      limit: 2,
                      currentCount:groupCount,
                      onAddFrame: _addGroup,
                      ),
                    SizedBox(height: 30),
                    AddFrame(
                      text: "+ 경력 추가하기",
                      limit: 3,
                      currentCount: 1,
                      onAddFrame: () {
                        if (1 < 3) {
                          setState(() {
                            careerCount++;
                          });
                          showPopupAddCareer(context); // 경력 추가 팝업 호출
                        }
                      }
                    )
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
