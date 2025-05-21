import 'dart:async';
import 'dart:io'; // Add this at the top of your file
import 'package:flutter/material.dart';
import 'components/text_combo_box.dart';
import 'components/career_textedit.dart';
import 'components/calendar.dart';
import 'package:intl/intl.dart';
import 'components/upload_img_user.dart';
import 'components/add_frame.dart';
import 'popup/popup_add_career.dart';
import 'components/input_bottom_navigation.dart';
import 'user_career_input_2.dart'; // 유저 2페이지
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data'; // ✅ Uint8List 사용 가능해짐
import 'components/upload_shortform.dart';

class UserCareerInput extends StatefulWidget {
  final String userId; // ✅ 이 줄 추가

  const UserCareerInput({Key? key, required this.userId}) : super(key: key);

  @override
  UserCareerInputState createState() => UserCareerInputState();
}

// State 클래스 이름을 public으로 변경
class UserCareerInputState extends State<UserCareerInput> {
  String selectedLevel = "중학교";
  String? selectedSubItem;
  String selectedDuration = "기간을 선택하세요";
  String? shortFormPath;
  String? shortformVideoUrl; // 서버 업로드 후 S3 URL (응답으로 받음)
  String? shortformVideoPath; // 실제 파일 경로

  List<String> items = ["졸업", "졸업 예정", "자퇴", "검정고시"];
  List<int> widgetGroupKeys = [];
  int currentKey = 0;
  int groupCount = 0;
  // 이미지 경로 저장
  List<String> idPhotoPaths = [];
  List<String> fullPhotoPaths = [];
  List<String> facePhotoPaths = [];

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
    final uid = prefs.getString('userId'); // ← null 이면 그대로 null
    debugPrint("[DART] _getUserId() → $uid"); // ★ 로그 추가
    return uid;
  }

  // 학력 데이터를 저장하는 메서드
  Future<void> _saveEducationToDatabase(Map<String, String?> edu) async {
    // (1) prefs 에서 꺼낸 직후
    final prefs = await SharedPreferences.getInstance();
    final rawUid = prefs.getString('userId');
    debugPrint("▶ rawUid from prefs  = $rawUid"); // ← 74 여야 정상

    // (2) 빈 문자열/NULL 차단
    if (rawUid == null || rawUid.trim().isEmpty) {
      throw Exception("userId가 없습니다. 로그인 확인");
    }
    final userId = rawUid.trim(); // "74"

    // (3) payload 작성
    final payload = {
      "userId": userId,
      "educationList": [
        edu.map((k, v) => MapEntry(k, v ?? "")),
      ],
    };
    debugPrint("▶ payload to POST    = ${jsonEncode(payload)}");

    // (4) 전송
    final resp = await http.post(
      Uri.parse("$serverUrl/saveEducation"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    debugPrint("◀ status  = ${resp.statusCode}");
    debugPrint("◀ body    = ${resp.body}");
    if (resp.statusCode != 200) throw Exception("학력 저장 실패");
  }

  // 경력 데이터를 저장하는 메서드
  Future<void> _saveCareerToDatabase(Map<String, String?> careerData) async {
    try {
      final userId = await _getUserId();
      if (userId == null) return;

      final requestData = {
        "userId": userId,
        "careerList": [
          careerData.map((k, v) => MapEntry(k, v ?? "")),
        ],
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

  Future<void> _uploadShortform(File file) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$serverUrl/uploadShortform'),
    );
    request.fields['userId'] = userId!;
    request.fields['fileType'] = 'shortform';
    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    if (response.statusCode == 200) {
      final resp = await http.Response.fromStream(response);
      final json = jsonDecode(resp.body);
      setState(() {
        shortformVideoUrl = json['url']; // 저장
      });
    } else {
      print('업로드 실패: ${response.statusCode}');
    }
  }

  Future<bool> checkIfIDPhoto(Uint8List imageBytes) async {
    final base64Image = base64Encode(imageBytes);

    final response = await http.post(
      Uri.parse(
          'https://vision.googleapis.com/v1/images:annotate?key=267667576161-gugcudet50nuff4d1g3vi934nte15kgj.apps.googleusercontent.com'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "requests": [
          {
            "image": {"content": base64Image},
            "features": [
              {"type": "FACE_DETECTION", "maxResults": 1},
              {"type": "LABEL_DETECTION", "maxResults": 5}
            ]
          }
        ]
      }),
    );

    final data = jsonDecode(response.body);
    final labels = data['responses'][0]['labelAnnotations'];
    final faces = data['responses'][0]['faceAnnotations'];

    if (faces == null || faces.isEmpty) return false;

    final labelDesc =
        labels.map((l) => l['description'].toString().toLowerCase()).toList();
    if (labelDesc.contains('passport photo') ||
        labelDesc.contains('portrait')) {
      return true;
    }

    return false;
  }

  // _saveData() 함수: 학력, 경력, 이미지 데이터를 순차적으로 저장한 후 다음 페이지로 이동
  Future<void> _saveData() async {
    final String userId = widget.userId;
    final careerList = careers
        .where((c) =>
            c['company']?.toString().isNotEmpty == true &&
            c['task']?.toString().isNotEmpty == true &&
            c['duration']?.toString().isNotEmpty == true)
        .map((c) => {
              'company': c['company'],
              'task': c['task'],
              'duration': c['duration'],
            })
        .toList();

    try {
      // ✅ 1. 학력 저장
      if (educationData.isNotEmpty) {
        final eduResponse = await http.post(
          Uri.parse('$serverUrl/saveEducation'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userId': userId,
            'educationList': educationData,
          }),
        );

        if (eduResponse.statusCode != 200) {
          throw Exception('학력 저장 실패');
        }
      }

      // ✅ 2. 경력 저장
      if (careers.isNotEmpty) {
        final careerResponse = await http.post(
          Uri.parse('$serverUrl/career'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userId': userId,
            'careerList': careerList, // ✅ 이 부분이 핵심입니다
          }),
        );

        if (careerResponse.statusCode != 200) {
          throw Exception('경력 저장 실패');
        }
      }

      // ✅ 3. 이미지 업로드 (증명사진, 전신사진, 얼굴사진)
      await _uploadImages(idPhotoPaths, userId, 'id');
      await _uploadImages(fullPhotoPaths, userId, 'full');
      await _uploadImages(facePhotoPaths, userId, 'face');
    } catch (e) {
      debugPrint('저장 실패: $e');
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("저장 오류"),
          content: Text("데이터 저장 중 오류가 발생했습니다.\n${e.toString()}"),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("확인")),
          ],
        ),
      );
    }
    // ✅ 4. 숏폼 업로드 (영상 선택했을 때만)
    if (shortformVideoPath != null) {
      await _uploadShortform(File(shortformVideoPath!)); // ★ 추가
    }
  }

  Future<void> _uploadImages(
      List<String> imagePaths, String userId, String fileType) async {
    for (String path in imagePaths) {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$serverUrl/uploadFiles'),
      );
      request.fields['userId'] = userId;
      request.fields['fileType'] = fileType;
      request.files.add(await http.MultipartFile.fromPath('file', path));

      final response = await request.send();

      if (response.statusCode != 200) {
        throw Exception('$fileType 이미지 업로드 실패');
      }
    }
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
    // 학력 입력란이 하나도 없으면 기본 그룹 1개 자동 추가
    if (widgetGroupKeys.isEmpty) {
      widgetGroupKeys.add(currentKey++);
      educationData.add({
        'level': null,
        'state': null,
        'schoolName': null,
        'duration': null,
      });
      groupCount++; // 그룹 카운트 동기화
    }

    print(
        "Initialized widgetGroupKeys: $widgetGroupKeys, educationData: $educationData");
  }

  /// 여기에 추가 → [ 외부에서 학력/경력 데이터를 초기값으로 세팅하기 위한 메서드 ]
  void setData(Map<String, dynamic> userData) {
    // 학력 초기화
    setState(() {
      educationData.clear();
      widgetGroupKeys.clear();
      currentKey = 0;

      List<dynamic> educationList = userData['user_education'] ?? [];
      for (var edu in educationList) {
        educationData.add({
          'level': edu['level'],
          'state': edu['state'],
          'schoolName': edu['school_name'],
          'duration': edu['duration'],
        });
        widgetGroupKeys.add(currentKey++);
      }

      // 경력 초기화
      careers.clear();
      List<dynamic> careerList = userData['user_career'] ?? [];
      for (var career in careerList) {
        careers.add({
          'company': career['company'] ?? "",
          'task': career['task'] ?? "",
          'duration': career['duration'] ?? "",
        });
      }
    });
  }

  List<Map<String, String?>> getEducationList() {
    return educationData
        .where((edu) =>
            edu['level']?.isNotEmpty == true &&
            edu['state']?.isNotEmpty == true &&
            edu['schoolName']?.isNotEmpty == true &&
            edu['duration']?.isNotEmpty == true)
        .toList();
  }

  List<Map<String, String>> getCareerList() {
    print("[getCareerList] 현재 careers 리스트: $careers");

    return careers;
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
        const SizedBox(width: 20),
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
    // Material / ScrollView 없이 “내용”만!
    return Container(
        color: const Color(0xFFF3F3F3),
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "유저 기본 정보",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            Container(
              color: const Color(0xFFF3F3F3),
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ✅ 3개 사진 등록 위젯 가로 배치
                  Row(
                    children: [
                      Expanded(
                        child: UploadImg(
                          main: "증명사진",
                          sub: "정면 얼굴",
                          numbers: 1,
                          imageType: 'id',
                          onImagesSelected: (paths) {
                            setState(() {
                              idPhotoPaths = paths;
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: UploadImg(
                          main: "전신사진",
                          sub: "전체 몸이 보이게",
                          numbers: 1,
                          imageType: 'full',
                          onImagesSelected: (paths) {
                            setState(() {
                              fullPhotoPaths = paths;
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: UploadImg(
                          main: "얼굴사진",
                          sub: "셀카 또는 얼굴 중심",
                          numbers: 1,
                          imageType: 'face',
                          onImagesSelected: (paths) {
                            setState(() {
                              facePhotoPaths = paths;
                            });
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  UploadShortForm(
                    onShortformUploaded: (file) async {
                      // ★ File 을 받음
                      shortformVideoPath = file.path; // 로컬 경로 보관
                      await _uploadShortform(file); // ★ 즉시 업로드
                    },
                  ),
                  const SizedBox(height: 24),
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
        ));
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
