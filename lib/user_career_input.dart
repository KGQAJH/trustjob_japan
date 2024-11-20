import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/text_combo_box.dart';
import 'components/textedit_txt.dart';
import 'components/calendar.dart';
import 'package:intl/intl.dart';
import 'components/upload_img.dart';
import 'components/add_frame.dart';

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
  List<Widget> widgetGroups = []; // 추가된 그룹 리스트
  int groupCount = 0; // 추가된 그룹의 개수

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
  Widget _buildWidgetGroup({bool hasRemoveButton = false, int? index}) {
    return Column(
      key: index != null ? ValueKey(index) : null,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ComboBox(
          mainText: "최종학력",
          subText: "클릭하여 선택",
          items: ["중학교", "고등학교", "대학교", "대학원"], // 선택 항목
          onItemSelected: _onMainComboBoxChanged,
        ),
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
          if (hasRemoveButton) // 제거 버튼이 필요한 경우만 표시
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.only(right: 5), // 오른쪽 패딩
                height: 42, // 상단 프레임과 동일한 높이
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.center, // 상하 정렬 중앙으로 맞춤
                  children: [
                    const Icon(
                      Icons.remove_circle, // 원 안에 "-" 아이콘
                      color: Colors.red,
                      size: 18,
                    ),
                    const SizedBox(width: 5), // 아이콘과 텍스트 간 간격
                    const Text(
                      "제거",
                      style: TextStyle(
                        fontWeight: FontWeight.bold, // 텍스트 볼드 처리
                        fontSize: 14,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(width: 40), // 제거 버튼 우측 간격 추가
                  ]
                )
              )
            )
          ]
        );
      }

  // 그룹 추가 함수
  void _addGroup() {
    setState(() {
      if (groupCount < 2) { // 최대 2개의 그룹까지만 추가
        widgetGroups.add(_buildWidgetGroup(hasRemoveButton: true, index: groupCount));
        groupCount++;
      }
    });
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
                color: const Color(0xFFF3F3F3), // 기존 배경 유지
                padding: const EdgeInsets.symmetric(vertical: 0),
                child: Column(
                  children: [
                    const SizedBox(height: 30),
                    // UploadImg 컴포넌트 사용
                    UploadImg(
                      main: "프로필 이미지 업로드",
                      sub: "추가",
                      multi: false, // true로 설정 시 다중 업로드 가능
                    ),
                    const SizedBox(height: 30),
                    // 기본 그룹
                    _buildWidgetGroup(),
                    SizedBox(height: 30),
                    // 추가된 그룹 리스트 렌더링
                    ...widgetGroups,
                    if (groupCount < 2) // 그룹 개수가 2개 미만일 때만 버튼 표시
                      AddFrame(
                        text: "+ 학력 추가하기",
                        onAddFrame: _addGroup, // 그룹 추가 로직 연결
                      ),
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
