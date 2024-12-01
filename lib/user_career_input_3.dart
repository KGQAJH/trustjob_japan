import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/add_frame.dart';
import 'popup/popup_select_city.dart';
import 'popup/popup_select_job.dart';
import 'components/input_bottom_navigation.dart';




class UserCareerInputKeyWord extends StatefulWidget {
  const UserCareerInputKeyWord({Key? key}) : super(key: key);

  @override
  _UserCareerInputKeyWordState createState() => _UserCareerInputKeyWordState();
}

class _UserCareerInputKeyWordState extends State<UserCareerInputKeyWord> {
  bool _isDialogOpen = false;
  Set<String> selectedWorkTypes = {}; // 선택된 근무 형태 저장
  List<String> selectedLocations = []; // 선택된 위치 목록
  List<String> selectedJobs = []; // 선택된 업직종 목록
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

  void _showPopupAddCityCareer() async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    final result = await showDialog<String>(
      context: context,
      builder: (context) => const PopupSelectCity(),
    );

    if (mounted && result != null) {
      setState(() {
        if (selectedLocations.length >= 3) {
          selectedLocations.removeAt(0);
        }
        selectedLocations.add(result);
      });
    }

    _isDialogOpen = false;
  }

  void _showPopupAddJobCareer() async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    final result = await showDialog<String>(
      context: context,
      builder: (context) => const PopupSelectJob(),
    );

    if (mounted && result != null) {
      setState(() {
        if (selectedJobs.length >= 3) {
          selectedJobs.removeAt(0);
        }
        selectedJobs.add(result);
      });
    }

    _isDialogOpen = false;
  }

  Widget _buildLocationFrame() {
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

  Widget _buildJobFrame() {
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
                      onAddFrame: _showPopupAddCityCareer,
                      child: _buildLocationFrame(),
                    ),
                    const SizedBox(height: 20),
                    _buildSection(
                      title: "MBTI",
                      addFrameText: "+ 키워드 추가하기",
                      onAddFrame: _showPopupAddJobCareer,
                      child: _buildJobFrame(),
                    ),
                    const SizedBox(height: 20),
                    _buildSection(
                      title: "업직종 관련 어필",
                      addFrameText: "+ 키워드 추가하기",
                      onAddFrame: _showPopupAddJobCareer,
                      child: _buildJobFrame(),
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

  Widget _buildSection({
    required String title,
    required String addFrameText,
    required VoidCallback onAddFrame,
    required Widget child,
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
                  currentCount: 0,
                  onAddFrame: onAddFrame,
                ),
                const SizedBox(height: 10),
                child,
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
