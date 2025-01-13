import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/add_frame.dart';
import 'popup/popup_keyword.dart';
import 'components/input_bottom_navigation.dart';
import 'user_career_input_2.dart'; //유저 2페이지
import 'user_career_input_4.dart'; //유저 4페이지
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class UserCareerInputKeyWord extends StatefulWidget {
  const UserCareerInputKeyWord({Key? key}) : super(key: key);

  @override
  _UserCareerInputKeyWordState createState() => _UserCareerInputKeyWordState();
}

class _UserCareerInputKeyWordState extends State<UserCareerInputKeyWord> {
  bool _isDialogOpen = false;

  // 각 섹션별 선택 상태
  List<String> selectedLocations = []; // 업직종 관련 경험
  List<String> selectedJobs = []; // MBTI
  List<String> selectedStatuses = []; // 업직종 관련 어필
  final TextEditingController _taskController = TextEditingController();
  final TextEditingController _companyController = TextEditingController();
  final FocusNode _taskFocusNode = FocusNode();
  final FocusNode _companyFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _taskController.dispose();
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
      'jobExperience': selectedLocations,
      'mbti': selectedJobs,
      'appealStatus': selectedStatuses,
      'selfIntro': _taskController.text, // 자기소개 추가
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const UserCareerUploadFile(),
          ),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      body: Column(
        children: [
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "정보 입력!"),
          const Progress(
            maintext: "AI 매칭을 위한 키워드",
            subtext: "를 입력해주세요.",
            total: 4,
            current: 3,
            color: Color(0xFF7851A9),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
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
                      onAddFrame: () => _showPopupUserKeyword(
                          "jobexp", selectedLocations), // 기존 선택 항목 전달
                      dbKey: 'jobexp',
                    ),
                    _buildSection(
                      title: "MBTI",
                      addFrameText: "+ 키워드 추가하기",
                      selectedKeywords: selectedJobs,
                      onAddFrame: () =>
                          _showPopupUserKeyword("mbti", selectedJobs),
                      dbKey: 'mbti',
                    ),
                    _buildSection(
                      title: "업직종 관련 어필",
                      addFrameText: "+ 키워드 추가하기",
                      selectedKeywords: selectedStatuses,
                      onAddFrame: () =>
                          _showPopupUserKeyword("status", selectedStatuses),
                      dbKey: 'status',
                    ),
                    const SizedBox(height: 25),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20), // 좌우 간격 20 추가
                      child: TextField(
                        controller: _taskController,
                        focusNode: _taskFocusNode,
                        maxLength: 100,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black,
                        ),
                        maxLines: 5,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 10,
                          ),
                          labelText: '자기어필을 위한 소개를 작성해주세요!',
                          labelStyle: const TextStyle(
                            fontSize: 15,
                            color: Colors.grey,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          alignLabelWithHint: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
          InputBottomNavigationBar(previous: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const UserCareerInputJob(),
              ),
            );
          }, next: () {
            _saveKeywordData(); // 데이터 저장 호출

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const UserCareerUploadFile(),
              ),
            );
          }),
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

  Widget _buildSection(
      {required String title,
      required String addFrameText,
      required List<String> selectedKeywords,
      required String dbKey,
      required onAddFrame}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20), // 좌우 간격 유지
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
          const SizedBox(height: 10), // 타이틀과 키워드 목록 사이 간격

          // 키워드 목록
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: selectedKeywords.asMap().entries.map((entry) {
              final index = entry.key + 1;
              final keyword = entry.value;
              return Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 8), // 각 키워드의 상하 간격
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
                          '$index',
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
                            selectedKeywords.removeAt(index - 1);
                          });
                        },
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: const Color.fromARGB(255, 150, 0, 0),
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

          const SizedBox(height: 15), // 키워드 목록과 버튼 사이 간격

          // 키워드 추가 버튼
          AddFrame(
            text: addFrameText,
            limit: 3,
            currentCount: selectedKeywords.length,
            onAddFrame: () => _showPopupUserKeyword(dbKey, selectedKeywords),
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
