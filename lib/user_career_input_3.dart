import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/add_frame.dart';
import 'popup/popup_keyword.dart';
import 'components/input_bottom_navigation.dart';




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


 void _showPopupForLocations() async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => PopupKeyWordInput(dbKey: 'jobexp'), // dbKey 전달
    );

    if (mounted && result != null) {
      setState(() {
        for (var keyword in result) {
          if (!selectedLocations.contains(keyword) && selectedLocations.length < 3) {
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
      builder: (context) => PopupKeyWordInput(dbKey: 'mbti'), // dbKey 전달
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
      builder: (context) => PopupKeyWordInput(dbKey: 'status'), // dbKey 전달
    );

    if (mounted && result != null) {
      setState(() {
        for (var keyword in result) {
          if (!selectedStatuses.contains(keyword) && selectedStatuses.length < 3) {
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
                      selectedKeywords: selectedLocations, // 섹션의 키워드 상태
                      onAddFrame: _showPopupForLocations, // 팝업 호출 메서드
                      dbKey: 'jobexp', // dbKey 전달
                    ),
                    _buildSection(
                      title: "MBTI",
                      addFrameText: "+ 키워드 추가하기",
                      selectedKeywords: selectedJobs,
                      onAddFrame: _showPopupForJobs,
                      dbKey: 'mbti',
                    ),
                    _buildSection(
                      title: "업직종 관련 어필",
                      addFrameText: "+ 키워드 추가하기",
                      selectedKeywords: selectedStatuses,
                      onAddFrame: _showPopupForStatuses,
                      dbKey: 'status',
                    ),


                    const SizedBox(height: 20),
                    TextField(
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
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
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
                  ],
                ),
              ),
            ),
          ),
          InputBottomNavigationBar(previous: null, next: null),
        ],
      ),
    );
  }

  void _showPopupUserKeyword(String dbKey) async {
  if (_isDialogOpen) return;
  _isDialogOpen = true;

  final result = await showDialog<List<String>>(
    context: context,
    builder: (context) => PopupKeyWordInput(dbKey: dbKey), // dbKey 전달
  );

  if (mounted && result != null) {
    setState(() {
      for (var keyword in result) {
        if (!selectedLocations.contains(keyword) && selectedLocations.length < 3) {
          selectedLocations.add(keyword);
        }
      }
    });
  }

  _isDialogOpen = false;
}



  Widget _buildSection({
    required String title,
    required String addFrameText,
    required List<String> selectedKeywords,
    required VoidCallback onAddFrame,
    required String dbKey, // dbKey 추가
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 55),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 25.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AddFrame(
                  text: addFrameText,
                  limit: 3,
                  currentCount: selectedKeywords.length, // 해당 섹션의 키워드 개수
                  onAddFrame: () => onAddFrame(dbKey), // dbKey 전달
                ),
                const SizedBox(height: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: selectedKeywords.asMap().entries.map((entry) {
                    final index = entry.key + 1;
                    final keyword = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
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
                          Text(
                            keyword,
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () {
                              setState(() {
                                selectedKeywords.removeAt(index - 1);
                              });
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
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
