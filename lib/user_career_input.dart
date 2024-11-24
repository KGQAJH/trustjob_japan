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
  String selectedLevel = "중학교";
  String? selectedSubItem;
  String selectedDuration = "기간을 선택하세요";
  List<String> items = ["졸업", "졸업 예정", "자퇴", "검정고시"];
  List<int> widgetGroupKeys = [];
  int currentKey = 0;
  int groupCount = 0;
  

  final int groupLimit = 2;

  int careerCount = 0;
  final int careerLimit = 3;
  List<Map<String, String>> careers = [];
  bool _isDialogOpen = false;

  @override
  void initState() {
    super.initState();
  }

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
        items = _getItems(value);
        selectedSubItem = null;
      });
    }
  }

  Widget _buildWidgetGroup({bool hasRemoveButton = false, required int key}) {
    return Column(
      key: ValueKey(key),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ComboBox(
          mainText: "최종학력",
          subText: "클릭하여 선택",
          items: ["중학교", "고등학교", "대학교", "대학원"],
          onItemSelected: _onMainComboBoxChanged,
        ),
        ComboBox(
          mainText: "상태",
          subText: "선택하세요",
          items: items,
          initialValue: selectedSubItem,
          onItemSelected: (value) {
            setState(() {
              selectedSubItem = value;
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

  void _addGroup() {
    setState(() {
      if (groupCount < 2) {
        widgetGroupKeys.add(currentKey++);
        groupCount++;
      }
    });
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

  Widget _buildCareerItem(Map<String, String> career, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 5),
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFC2C2C2), width: 0.5),
          color: Colors.white,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Text(
                        "회사명",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      SizedBox(width: 70),
                      Expanded(
                        child: Text(
                          career['company']!,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            color: Colors.black,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _showPopupAddCareer(existingCareer: career, index: index);
                      },
                      child: const Icon(
                        Icons.edit,
                        color: Colors.grey,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          careers.removeAt(index);
                          careerCount--;
                        });
                      },
                      child: const Icon(
                        Icons.delete,
                        color: Colors.grey,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  "근무 기간",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                SizedBox(width: 52),
                Text(
                  career['duration']!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  "담당 업무",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                SizedBox(width: 50),
                Text(
                  career['task']!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
            total: 4,
            current: 1,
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
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                      child: UploadImg(
                        main: "프로필 이미지 업로드",
                        sub: "추가",
                        numbers: 1,
                      ),
                    ),
                    const SizedBox(height: 30),
                    _buildWidgetGroup(hasRemoveButton: false, key: -1),
                    const SizedBox(height: 30),
                    ...widgetGroupKeys.map((key) => _buildWidgetGroup(
                          hasRemoveButton: true,
                          key: key,
                        )),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 25),
                      child: AddFrame(
                        text: "+ 학력 추가하기",
                        limit: 2,
                        currentCount: groupCount,
                        onAddFrame: _addGroup,
                      ),
                    ),
                    const SizedBox(height: 0),
                    ...careers.asMap().entries.map((entry) => _buildCareerItem(entry.value, entry.key)).toList(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 25),
                      child: AddFrame(
                        text: "+ 경력 추가하기",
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