import 'package:flutter/material.dart';
import 'components/add_frame.dart';
import 'popup/popup_keyword.dart';
import 'components/input_bottom_navigation.dart';
import 'user_career_input_2.dart'; //유저 2페이지
import 'user_career_input_4.dart'; //유저 4페이지
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'profile_user.dart';

class UserCareerInputKeyWord extends StatefulWidget {
  const UserCareerInputKeyWord({Key? key}) : super(key: key);

  @override
  UserCareerInputKeyWordState createState() => UserCareerInputKeyWordState();
}

class UserCareerInputKeyWordState extends State<UserCareerInputKeyWord> {
  bool _isDialogOpen = false;

  // 각 섹션별 선택 상태
  List<String> selectedLocations = []; // 업직종 관련 경험
  List<String> selectedJobs = []; // MBTI
  List<String> selectedStatuses = []; // 업직종 관련 어필
  final TextEditingController _introController1 = TextEditingController();
  final TextEditingController _introController2 = TextEditingController();
  final TextEditingController _introController3 = TextEditingController();
  final TextEditingController _companyController = TextEditingController();
  final FocusNode _taskFocusNode = FocusNode();
  final FocusNode _companyFocusNode = FocusNode();
  String? selectedHeight;
  String? selectedBody;
  String? selectedFace;

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      selectedLocations =
          List<String>.from(keywordData['job_experience'] ?? []);
      selectedJobs = List<String>.from(keywordData['mbti'] ?? []);
      selectedStatuses = List<String>.from(keywordData['appeal_status'] ?? []);
      _introController1.text = keywordData['self_intro'] ?? "";
      _introController2.text = keywordData['self_intro2'] ?? "";
      _introController3.text = keywordData['self_intro3'] ?? "";
      selectedHeight = keywordData['height'] ?? "";
      selectedBody = keywordData['body'] ?? "";
      selectedFace = keywordData['face'] ?? "";
    });
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _introController1.dispose();
    _introController2.dispose();
    _introController3.dispose();
    _companyController.dispose();
    _taskFocusNode.dispose();
    _companyFocusNode.dispose();
    super.dispose();
  }

  /// 1. 서버로 데이터 전송하는 API 호출 메서드 추가
  Future<void> _saveKeywordData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    // 서버로 전송할 데이터 구성
    final keywordData = {
      'userId': userId,
      'job_experience': selectedLocations,
      'mbti': selectedJobs,
      'appeal_status': selectedStatuses,
      'self_intro': _introController1.text, // 자기소개 추가
      'self_intro2': _introController2.text, // 자기소개 추가
      'self_intro3': _introController3.text, // 자기소개 추가
      'height': selectedHeight,
      'body': selectedBody,
      'face': selectedFace,
    };

    print("전송할 데이터: $keywordData");

    try {
      final response = await http.post(
        Uri.parse(
            'http://43.203.226.194:3000/user_career_input3/saveKeywordData'), // 서버 주소 입력
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(keywordData),
      );

      if (response.statusCode == 200) {
        print("키워드 정보 저장 성공!");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => UserProfile(userId: userId),
          ),
          (Route<dynamic> route) => false,
        );
      } else {
        print("저장 실패: ${response.body}");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      print("서버 오류 발생: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  Map<String, dynamic> getKeywordData() {
    return {
      "job_experience": selectedLocations,
      "mbti": selectedJobs,
      "appeal_status": selectedStatuses,
      "self_intro": _introController1.text,
      "self_intro2": _introController2.text,
      "self_intro3": _introController3.text,
      "height": selectedHeight ?? "",
      "body": selectedBody ?? "",
      "face": selectedFace ?? "",
    };
  }

  void _showPopupForLocations() async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => PopupKeyWordInput(
        dbKey: 'jobexp',
        initialSelectedItems: selectedLocations, // 선택된 항목 리스트 전달
      ),
    );

    if (mounted && result != null) {
      setState(() {
        for (var keyword in result) {
          if (!selectedLocations.contains(keyword) &&
              selectedLocations.length < 3) {
            selectedLocations.add(keyword);
          }
        }
      });
    }

    _isDialogOpen = false;
  }

  void _showPopupForJobs() async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => PopupKeyWordInput(
        dbKey: 'mbti',
        initialSelectedItems: selectedLocations, // 선택된 항목 리스트 전달
      ),
    );

    if (mounted && result != null) {
      setState(() {
        for (var keyword in result) {
          if (!selectedJobs.contains(keyword) && selectedJobs.length < 3) {
            selectedJobs.add(keyword);
          }
        }
      });
    }

    _isDialogOpen = false;
  }

  void _showPopupForStatuses() async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => PopupKeyWordInput(
        dbKey: 'status',
        initialSelectedItems: selectedLocations, // 선택된 항목 리스트 전달
      ),
    );

    if (mounted && result != null) {
      setState(() {
        for (var keyword in result) {
          if (!selectedStatuses.contains(keyword) &&
              selectedStatuses.length < 3) {
            selectedStatuses.add(keyword);
          }
        }
      });
    }

    _isDialogOpen = false;
  }

  Widget _buildJobCategoryFrame() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: selectedLocations.asMap().entries.map((entry) {
        final index = entry.key + 1;
        final location = entry.value;

        return Padding(
          padding: const EdgeInsets.only(left: 30, bottom: 8.0),
          child: Container(
            width: 300,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: ShapeDecoration(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                side: const BorderSide(width: 0.5, color: Color(0xFFBDBDBD)),
                borderRadius: BorderRadius.circular(0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 10),
                    Container(
                      width: 35,
                      height: 20,
                      decoration: ShapeDecoration(
                        color: const Color(0xFF7851A9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$index',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      location,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      selectedLocations.removeAt(index - 1);
                    });
                  },
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMbtiFrame() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: selectedJobs.asMap().entries.map((entry) {
        final index = entry.key + 1;
        final job = entry.value;

        return Padding(
          padding: const EdgeInsets.only(left: 30, bottom: 8.0),
          child: Container(
            width: 300,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: ShapeDecoration(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                side: const BorderSide(width: 0.5, color: Color(0xFFBDBDBD)),
                borderRadius: BorderRadius.circular(0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 10),
                    Container(
                      width: 35,
                      height: 20,
                      decoration: ShapeDecoration(
                        color: const Color(0xFF7851A9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$index',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      job,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      selectedJobs.removeAt(index - 1);
                    });
                  },
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMyStatusFrame() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: selectedJobs.asMap().entries.map((entry) {
        final index = entry.key + 1;
        final job = entry.value;

        return Padding(
          padding: const EdgeInsets.only(left: 30, bottom: 8.0),
          child: Container(
            width: 300,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: ShapeDecoration(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                side: const BorderSide(width: 0.5, color: Color(0xFFBDBDBD)),
                borderRadius: BorderRadius.circular(0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 10),
                    Container(
                      width: 35,
                      height: 20,
                      decoration: ShapeDecoration(
                        color: const Color(0xFF7851A9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$index',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      job,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      selectedJobs.removeAt(index - 1);
                    });
                  },
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> saveKeywordData() async {
    await _saveKeywordData();
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold / SingleChildScrollView / Expanded 제거
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "기업 기본 정보",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        // 본문
        Container(
          color: const Color(0xFFF3F3F3),
          padding: const EdgeInsets.symmetric(vertical: 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 30),
              _buildSection(
                title: "업직종 관련 경험",
                addFrameText: "+ 키워드 추가하기",
                selectedKeywords: selectedLocations,
                dbKey: 'jobexp',
              ),
              _buildSection(
                title: "MBTI",
                addFrameText: "+ 키워드 추가하기",
                selectedKeywords: selectedJobs,
                dbKey: 'mbti',
              ),
              _buildSection(
                title: "업직종 관련 어필",
                addFrameText: "+ 키워드 추가하기",
                selectedKeywords: selectedStatuses,
                dbKey: 'status',
              ),
              const SizedBox(height: 25),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _introController1,
                  focusNode: _taskFocusNode,
                  maxLength: 100,
                  style: const TextStyle(fontSize: 15, color: Colors.black),
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: '자기어필을 위한 소개를 작성해주세요!',
                    labelStyle:
                        const TextStyle(fontSize: 15, color: Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _introController2,
                  focusNode: _taskFocusNode,
                  maxLength: 100,
                  style: const TextStyle(fontSize: 15, color: Colors.black),
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: '자기어필을 위한 소개를 작성해주세요!',
                    labelStyle:
                        const TextStyle(fontSize: 15, color: Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _introController3,
                  focusNode: _taskFocusNode,
                  maxLength: 100,
                  style: const TextStyle(fontSize: 15, color: Colors.black),
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: '자기어필을 위한 소개를 작성해주세요!',
                    labelStyle:
                        const TextStyle(fontSize: 15, color: Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              _buildSelectableChips(
                title: "키 선택",
                options: ['~140', '150', '160', '170', '180', '190', '200'],
                selectedValue: selectedHeight,
                onSelect: (val) => selectedHeight = val,
              ),
              _buildSelectableChips(
                title: "몸매 선택",
                options: ['마른', '날씬한', '퉁퉁한', '뚱뚱한', '글래머', '근육질'],
                selectedValue: selectedBody,
                onSelect: (val) => selectedBody = val,
              ),
              _buildSelectableChips(
                title: "얼굴형 선택",
                options: ['달걀형', '긴얼굴형', '둥근형', '각진형', '역삼각형'],
                selectedValue: selectedFace,
                onSelect: (val) => selectedFace = val,
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSelectableChips({
    required String title,
    required List<String> options,
    required String? selectedValue,
    required Function(String) onSelect,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            children: options.map((option) {
              final isSelected = selectedValue == option;
              return ChoiceChip(
                label: Text(option),
                selected: isSelected,
                onSelected: (_) => setState(() => onSelect(option)),
                selectedColor: const Color(0xFF7851A9),
                backgroundColor: Colors.grey[200],
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _showPopupUserKeyword(String dbKey, List<String> existingItems) async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => PopupKeyWordInput(
        dbKey: dbKey,
        initialSelectedItems: existingItems, // 기존 선택된 항목 전달
      ),
    );

    if (mounted && result != null) {
      setState(() {
        if (dbKey == 'jobexp') {
          selectedLocations = result; // 업직종 관련 경험
        } else if (dbKey == 'mbti') {
          selectedJobs = result; // MBTI
        } else if (dbKey == 'status') {
          selectedStatuses = result; // 업직종 관련 어필
        }
      });
    }

    _isDialogOpen = false;
  }

  Widget _buildSection({
    required String title,
    required String addFrameText,
    required List<String> selectedKeywords,
    required String dbKey,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 섹션 타이틀
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 10),

          // 키워드 목록
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: selectedKeywords.asMap().entries.map((entry) {
              final index = entry.key;
              final keyword = entry.value;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(5),
                    border:
                        Border.all(color: const Color(0xFFBDBDBD), width: 0.5),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 35,
                        height: 20,
                        decoration: BoxDecoration(
                          color: const Color(0xFF7851A9),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          keyword,
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedKeywords.removeAt(index);
                          });
                        },
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(
                            color: Color.fromARGB(255, 150, 0, 0),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.remove,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 15),

          // 키워드 추가 버튼
          AddFrame(
            text: addFrameText,
            limit: 3,
            currentCount: selectedKeywords.length,
            onAddFrame: () {
              _showPopupUserKeyword(dbKey, selectedKeywords);
            },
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
