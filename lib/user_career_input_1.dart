import 'dart:async';
import 'dart:io'; // Add this at the top of your file

import 'package:flutter/material.dart';
import 'components/text_combo_box.dart';
import 'components/career_textedit.dart';
import 'components/calendar.dart';
import 'package:intl/intl.dart';
import 'components/upload_img.dart';
import 'components/add_frame.dart';
import 'popup/popup_add_career.dart';
import 'components/input_bottom_navigation.dart';
import 'user_career_input_2.dart'; // 유저 2페이지
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class UserCareerInput extends StatefulWidget {
  const UserCareerInput({Key? key}) : super(key: key);

  @override
  UserCareerInputState createState() => UserCareerInputState();
}

// State 클래스 이름을 public으로 변경
class UserCareerInputState extends State<UserCareerInput> {
  String selectedLevel = "중학교";
  String? selectedSubItem;
  String selectedDuration = "기간을 선택하세요";
  List<String> items = ["졸업", "졸업 예정", "자퇴", "검정고시"];
  List<int> widgetGroupKeys = [];
  int currentKey = 0;
  int groupCount = 0;
  List<String> selectedImages = []; // 선택된 이미지 경로 저장

  final int groupLimit = 2;

  int careerCount = 0;
  final int careerLimit = 3;
  List<Map<String, String>> careers = [];
  // 학력 상태 리스트
  List<Map<String, String?>> educationData = [];
  bool _isDialogOpen = false;

  // 서버 URL
  final String serverUrl = "http://43.203.226.194:3000/user_career_input1";

  bool _isSaving = false;

  Future<String?> _getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) {
      print("유저 ID가 존재하지 않습니다. 로그인이 필요합니다.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인 상태를 확인해주세요.")),
      );
    } else {
      print("현재 저장된 유저 ID: $userId");
    }
    return userId;
  }

  // 학력 데이터를 저장하는 메서드
  Future<void> _saveEducationToDatabase(
      Map<String, String?> educationData) async {
    try {
      final userId = await _getUserId();
      if (userId == null) return;

      final requestData = {
        "userId": userId,
        ...educationData.map((key, value) => MapEntry(key, value ?? "")),
      };

      final url = Uri.parse("$serverUrl/saveEducation");

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestData),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception("학력 데이터 저장 실패");
      }
    } catch (e) {
      throw e;
    }
    print("[_saveEducationToDatabase] 학력 데이터 저장 완료");
  }

  // 경력 데이터를 저장하는 메서드
  Future<void> _saveCareerToDatabase(Map<String, String?> careerData) async {
    try {
      final userId = await _getUserId();
      if (userId == null) return;

      final requestData = {
        "userId": userId,
        ...careerData.map((key, value) => MapEntry(key, value ?? "")),
      };

      final url = Uri.parse("$serverUrl/career");

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestData),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception("경력 데이터 저장 실패");
      }
    } catch (e) {
      throw e;
    }
    print("[_saveCareerToDatabase] 경력 데이터 저장 완료");
  }

  // 이미지를 업로드하는 메서드
  Future<void> _uploadImageToDatabase(String imagePath) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("로그인 상태를 확인해주세요.")),
        );
        return;
      }

      final fileType = "portfolio";
      final file = File(imagePath);
      if (!file.existsSync()) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("이미지 파일이 존재하지 않습니다.")),
        );
        return;
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse("$serverUrl/uploadFiles"),
      );

      request.fields['userId'] = userId;
      request.fields['fileType'] = fileType;
      request.files.add(await http.MultipartFile.fromPath('file', imagePath));

      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode != 200) {
        throw Exception("이미지 업로드 실패");
      }
    } catch (e) {
      throw e;
    }
  }

  // _saveData() 함수: 학력, 경력, 이미지 데이터를 순차적으로 저장한 후 다음 페이지로 이동
  Future<void> _saveData() async {
    if (educationData.isNotEmpty) {
      for (var education in educationData) {
        await _saveEducationToDatabase(education);
      }
    }
    if (careers.isNotEmpty) {
      for (var career in careers) {
        await _saveCareerToDatabase(career);
      }
    }
    if (selectedImages.isNotEmpty) {
      for (var imagePath in selectedImages) {
        await _uploadImageToDatabase(imagePath);
      }
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const UserCareerInputJob(),
      ),
    );
  }

  // 외부에서 호출할 수 있는 public 메서드
  Future<void> saveDataToServer() async {
    setState(() {
      _isSaving = true;
    });
    try {
      await _saveData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("데이터 저장 중 오류가 발생했습니다. 다시 시도해주세요.")),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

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
    print(
        "Initialized widgetGroupKeys: $widgetGroupKeys, educationData: $educationData");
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

  // 수정된 부분: CareerTextEdit 위젯을 Material로 감싸서 Material 위젯 계층을 보장
  Widget _buildWidgetGroup({required bool hasRemoveButton, required int key}) {
    int index = widgetGroupKeys.indexOf(key);
    if (index == -1 || index >= educationData.length) {
      print("Invalid key: $key is not allowed.");
      return Container();
    }
    Map<String, String?> currentData = educationData[index];
    final TextEditingController schoolNameController = TextEditingController(
      text: currentData['schoolName'],
    );
    return Column(
      key: ValueKey(key),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ComboBox(
          key: ValueKey("level-$index"),
          mainText: "최종학력",
          subText: currentData['level'] ?? " 선택하세요",
          items: ["중학교", "고등학교", "대학교", "대학원"],
          onItemSelected: (value) {
            setState(() {
              currentData['level'] = value;
              educationData[index]['level'] = value;
              print("Updated level: $value");
              print("Updated educationData: $educationData");
            });
          },
        ),
        ComboBox(
          key: ValueKey("state-$index-${currentData['level']}"),
          mainText: "상태",
          subText: currentData['state'] ?? "선택하세요",
          items: _getItems(currentData['level'] ?? ""),
          onItemSelected: (value) {
            setState(() {
              currentData['state'] = value;
              educationData[index]['state'] = value;
              print("Updated state: ${currentData['state']}");
            });
          },
        ),
        // TextField가 포함된 CareerTextEdit을 Material로 감쌈
        Material(
          color: Colors.transparent,
          child: CareerTextEdit(
            mainText: "학교명",
            subText: currentData['schoolName'] ?? "최종학력 학교명 입력",
            controller: schoolNameController,
            onChanged: (value) {
              setState(() {
                currentData['schoolName'] = value;
                educationData[index]['schoolName'] = value;
                print("Updated educationData: $educationData");
              });
            },
          ),
        ),
        CareerDurationPicker(
          onDateRangeSelected: (range) {
            if (range != null) {
              final formattedDuration =
                  "${DateFormat('yyyy-MM-dd').format(range.start)} ~ ${DateFormat('yyyy-MM-dd').format(range.end)}";
              setState(() {
                currentData['duration'] = formattedDuration;
                educationData[index]['duration'] = formattedDuration;
                print("Updated duration: $formattedDuration");
                print("Updated educationData: $educationData");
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
                          widgetGroupKeys.removeAt(index);
                          educationData.removeAt(index);
                          groupCount--;
                          print(
                              "Removed group. Keys: $widgetGroupKeys, Data: $educationData");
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
                          widgetGroupKeys.removeAt(index);
                          educationData.removeAt(index);
                          groupCount--;
                          print(
                              "Removed group. Keys: $widgetGroupKeys, Data: $educationData");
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
        widgetGroupKeys.add(currentKey++);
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

  void _showPopupAddCareer(
      {Map<String, String>? existingCareer, int? index}) async {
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
                        _showPopupAddCareer(
                            existingCareer: career, index: index);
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
                      career['duration']!.split('~')[0].trim(),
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
                            color: Colors.black)),
                    career['duration']!.contains("재직 중")
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF7851A9),
                              border: Border.all(
                                  color: const Color.fromARGB(255, 82, 17, 162),
                                  width: 0.3),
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
                            career['duration']!.split('~')[1].trim(),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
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
                  numbers: 3,
                  onImagesSelected: (images) {
                    setState(() {
                      selectedImages = images;
                    });
                  },
                ),
              ),
              const SizedBox(height: 30),
              ...(widgetGroupKeys.isNotEmpty
                  ? widgetGroupKeys
                      .map((key) => _buildWidgetGroup(
                            hasRemoveButton: true,
                            key: key,
                          ))
                      .toList()
                  : [
                      _buildWidgetGroup(
                        hasRemoveButton: false,
                        key: widgetGroupKeys.isEmpty
                            ? currentKey++
                            : widgetGroupKeys.first,
                      )
                    ]),
              const SizedBox(height: 0),
              ...careers
                  .asMap()
                  .entries
                  .map((entry) => _buildCareerItem(entry.value, entry.key))
                  .toList(),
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
      ],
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
