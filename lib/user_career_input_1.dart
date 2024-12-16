import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/text_combo_box.dart';
import 'components/career_textedit.dart';
import 'components/calendar.dart';
import 'package:intl/intl.dart';
import 'components/upload_img.dart';
import 'components/add_frame.dart';
import 'popup/popup_add_career.dart';
import 'components/input_bottom_navigation.dart';
import 'user_career_input_2.dart'; //유저 2페이지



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
  // 학력 상태 리스트
  List<Map<String, String?>> educationData = [];
  bool _isDialogOpen = false;

  @override
  void initState() {
    super.initState();

    widgetGroupKeys.add(currentKey++);
    educationData.add({
      'level': null,
      'state': null,
      'schoolName': null,
      'duration': null,
    });

    print("Initialized widgetGroupKeys: $widgetGroupKeys, educationData: $educationData");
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
      selectedSubItem = null; // 상태 초기화
    });
  }
}

  Widget _buildWidgetGroup({required bool hasRemoveButton, required int key}) {
  int index = widgetGroupKeys.indexOf(key);

  if (index == -1 || index >= educationData.length) {
    print("Invalid key: $key is not allowed.");
    return Container(); // 기본 컨테이너 반환
  }

  Map<String, String?> currentData = educationData[index];
  final TextEditingController schoolNameController = TextEditingController(
    text: currentData['schoolName'],
  );

  return Column(
    key: ValueKey(key), // 그룹의 고유 키
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // 최종 학력 콤보박스
      ComboBox(
        key: ValueKey("level-$index"), // 고유 키 설정
        mainText: "최종학력",
        subText: currentData['level'] ?? " 선택하세요",
        items: ["중학교", "고등학교", "대학교", "대학원"],
        onItemSelected: (value) {
          setState(() {
            currentData['level'] = value; // 학력 변경
            currentData['state'] = null; // 상태 초기화
            print("Updated level: ${currentData['level']}, state reset to null");
          });
        },
      ),

      // 상태 콤보박스
      ComboBox(
        key: ValueKey("state-$index-${currentData['level']}"), // 학력 변경에 따른 고유 키 설정
        mainText: "상태",
        subText: currentData['state'] ?? "선택하세요",
        items: _getItems(currentData['level'] ?? ""), // 학력에 따라 상태 목록 설정
        onItemSelected: (value) {
          setState(() {
            currentData['state'] = value;
            print("Updated state: ${currentData['state']}");
          });
        },
      ),

      // 학교명 입력 필드
      CareerTextEdit(
        mainText: "학교명",
        subText: currentData['schoolName'] ?? "최종학력 학교명 입력",
        controller: schoolNameController,
        onChanged: (value) {
          setState(() {
            currentData['schoolName'] = value;
          });
        },
      ),

      // 기간 선택 필드
      CareerDurationPicker(
        onDateRangeSelected: (range) {
          if (range != null) {
            setState(() {
              currentData['duration'] =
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
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        int index = widgetGroupKeys.indexOf(key);
                        if (index != -1 && index < educationData.length) {
                          setState(() {
                            widgetGroupKeys.removeAt(index);
                            educationData.removeAt(index); // 동기화 유지
                            groupCount--;
                            print("Removed group. Keys: $widgetGroupKeys, Data: $educationData");
                          });
                        } else {
                          print("Invalid index for key: $key");
                        }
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
                        int index = widgetGroupKeys.indexOf(key);
                      if (index != -1 && index < educationData.length) {
                        setState(() {
                          widgetGroupKeys.removeAt(index);
                          educationData.removeAt(index); // 동기화 유지
                          groupCount--;
                          print("Removed group. Keys: $widgetGroupKeys, Data: $educationData");
                        });
                      } else {
                        print("Invalid index for key: $key");
                      }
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
    if (groupCount < groupLimit) {
      // 새로운 키 추가
      widgetGroupKeys.add(currentKey++);
      // 새로운 기본 데이터 추가
      educationData.add({
        'level': null,
        'state': null,
        'schoolName': null,
        'duration': null,
      });
      groupCount++;
      print("Added group. Keys: $widgetGroupKeys, Data: $educationData");
    } else {
      print("Group limit reached.");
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
                const SizedBox(width: 52),
                Row(
                  children: [
                    Text(
                      career['duration']!.split('~')[0].trim(), // 입사년도 추출
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.normal,
                        color: Colors.black,
                      ),
                    ),
                    const Text(" ~ ",
                    style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black
                    )
                    ), // 구분자 표시
                    career['duration']!.contains("재직 중") // "재직 중" 여부 확인
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF7851A9),
                              border: Border.all(color: const Color.fromARGB(255, 82, 17, 162), width: 0.3),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: const Text(
                              '재직 중',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color.fromARGB(255, 255, 255, 255),
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                          )
                        : Text(
                            career['duration']!.split('~')[1].trim(), // 퇴사년도 추출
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
                    ...(
                      widgetGroupKeys.isNotEmpty
                        ? widgetGroupKeys.map((key) => _buildWidgetGroup(
                            hasRemoveButton: true,
                            key: key,
                          )).toList() // map 결과를 리스트로 변환
                        : [
                            _buildWidgetGroup(
                              hasRemoveButton: false,
                              key: widgetGroupKeys.isEmpty ? currentKey++ : widgetGroupKeys.first,
                            )
                          ]
                      ),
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
          InputBottomNavigationBar(
            previous: null,
            next: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const UserCareerInputJob(),
                ),
              );
            }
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