import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/add_frame.dart';
import 'popup/popup_select_city.dart';
import 'popup/popup_select_job.dart';
import 'components/input_bottom_navigation.dart';
import 'popup/popup_corp_work_input.dart'; // PopupWorkInput 파일
import 'corp_career_input_2.dart';    // 이전 페이지(예시)
import 'corp_career_input_4.dart';    // 다음 페이지(예시)
import 'components/textedit_check.dart'; // 기존의 TextEditCheck 위젯

class CorpCareerInputTarget extends StatefulWidget {
  const CorpCareerInputTarget({Key? key}) : super(key: key);

  @override
  _CorpCareerInputTargetState createState() => _CorpCareerInputTargetState();
}

class _CorpCareerInputTargetState extends State<CorpCareerInputTarget> {
  bool _isDialogOpen = false;

  /// "상관없음" 체크박스 상태
  bool _isGenderNoPref = false;      
  bool _isCareerNoPref = false;      
  bool _isNationalityNoPref = false; 

  /// 근무형태 관련
  Set<String> selectedWorkTypes = {};
  final List<String> workTypes = ["알바", "정규직", "계약직", "파견직", "인턴"];

  /// 위치/업직종 관련
  List<String> selectedLocations = [];
  List<String> selectedJobs = [];

  /// 채용 정보(기간, 근무일시, 급여)
  String _selectedWorkPeriod = "";
  String _selectedWorkDate = "";
  String _selectedWorkPay = "";

  Map<String, String> _workingConditions = {
    "나이": "",
    "최소근무": "",
    "출근날짜": "",
    "급여":"",
  };

  @override
  void initState() {
    super.initState();
  }

  /// 위치 추가 팝업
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

  /// 업직종 추가 팝업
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

  /// 희망 거주 위치 목록 표시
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

  /// 업직종 목록 표시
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

  /// (체크박스를 포함한 Row에 "전체" 가로/세로 간격을 주는 예시)
  Widget _buildGenderCheckBoxRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 0),
      child: Row(
        children: [
          Checkbox(
            value: _isGenderNoPref,
            onChanged: (bool? newValue) {
              setState(() {
                _isGenderNoPref = newValue ?? false;
              });
            },
          ),
          const Text(
            "상관없음",
            style: TextStyle(color: Colors.black),
          ),
        ],
      ),
    );
  }

  Widget _buildCareerCheckBoxRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 0),
      child: Row(
        children: [
          Checkbox(
            value: _isCareerNoPref,
            onChanged: (bool? newValue) {
              setState(() {
                _isCareerNoPref = newValue ?? false;
              });
            },
          ),
          const Text(
            "상관없음",
            style: TextStyle(color: Colors.black),
          ),
        ],
      ),
    );
  }

  Widget _buildNationalityCheckBoxRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 0),
      child: Row(
        children: [
          Checkbox(
            value: _isNationalityNoPref,
            onChanged: (bool? newValue) {
              setState(() {
                _isNationalityNoPref = newValue ?? false;
              });
            },
          ),
          const Text(
            "상관없음",
            style: TextStyle(color: Colors.black),
          ),
        ],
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
          const TopNavigationBarNomalForm(title: "업체 정보 등록!"),
          const Progress(
            maintext: "희망 채용 정보",
            subtext: "를 입력해주세요.",
            total: 4,
            current: 3,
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

                    /// (1) 성별
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextEditCheck(
                          mainText: "성별",
                          domesticText: "남자",
                          overseasText: "여자",
                          isDomesticSelected: true,
                        ),
                        _buildGenderCheckBoxRow(),
                      ],
                    ),
                    const SizedBox(height: 20),

                    /// (2) 경력
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextEditCheck(
                          mainText: "경력",
                          domesticText: "신입",
                          overseasText: "경력",
                          isDomesticSelected: true,
                        ),
                        _buildCareerCheckBoxRow(),
                      ],
                    ),
                    const SizedBox(height: 20),

                    /// (3) 국적
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextEditCheck(
                          mainText: "국적",
                          domesticText: "국내",
                          overseasText: "국외",
                          isDomesticSelected: true,
                        ),
                        _buildNationalityCheckBoxRow(),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 희망 거주 위치
                    _buildSection(
                      title: "희망 거주 위치",
                      addFrameText: "+ 위치 추가하기",
                      onAddFrame: _showPopupAddCityCareer,
                      child: _buildLocationFrame(),
                    ),
                    const SizedBox(height: 20),

                    // 지원자 업직종
                    _buildSection(
                      title: "지원자 업직종",
                      addFrameText: "+ 업종 추가하기",
                      onAddFrame: _showPopupAddJobCareer,
                      child: _buildJobFrame(),
                    ),
                    const SizedBox(height: 20),

                    // 근무형태
                    _buildWorkTypeSelection(),
                    const SizedBox(height: 20),

                    // 채용 정보 (기간/근무일시/급여)
                    _buildWorkWriteSelection(),
                    const SizedBox(height: 200),
                  ],
                ),
              ),
            ),
          ),
          InputBottomNavigationBar(
            previous: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const CorpCareerInputData(),
                ),
              );
            },
            next: () {
              // 체크박스 상태 확인 (DB 저장 시 활용)
              print("성별 - 상관없음: $_isGenderNoPref");
              print("경력 - 상관없음: $_isCareerNoPref");
              print("국적 - 상관없음: $_isNationalityNoPref");

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const CorpCareerInputKeyWord(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// 공통 섹션 레이아웃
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

  /// 채용 정보(기간, 근무일시, 급여) 섹션
  Widget _buildWorkWriteSelection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 55),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(context, "채용 정보"),
          const SizedBox(height: 8),
          _buildConditionContainer([
            _buildConditionRow("채용기간", _selectedWorkPeriod),
            _buildConditionRow("근무일시", _selectedWorkDate),
            _buildConditionRow("급여", _selectedWorkPay),
          ]),
        ],
      ),
    );
  }

  /// 채용 정보 헤더 (+ 팝업 열기 아이콘)
  Widget _buildSectionHeader(BuildContext context, String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        GestureDetector(
          onTap: () async {
            final result = await showDialog<Map<String, String>>(
              context: context,
              builder: (BuildContext context) {
                return const PopupWorkInput();
              },
            );
            if (result != null) {
              setState(() {
                _selectedWorkPeriod = result['period'] ?? "";
                _selectedWorkDate = result['date'] ?? "";
                _selectedWorkPay = result['pay'] ?? "";
              });
            }
          },
          child: const Icon(
            Icons.edit,
            color: Colors.grey,
            size: 20,
          ),
        ),
      ],
    );
  }

  /// 채용 정보(기간/근무일시/급여) 컨테이너
  Widget _buildConditionContainer(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: const Color(0xFFC2C2C2),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  /// 한 줄(채용기간, 근무일시 등) 표기
  Widget _buildConditionRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        children: [
          SizedBox(
            width: 59,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF9D9D9D),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  /// 근무형태(알바, 정규직, 계약직, 파견직, 인턴)
  Widget _buildWorkTypeSelection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 55),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "근무형태",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: workTypes.map((type) {
              final isSelected = selectedWorkTypes.contains(type);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      selectedWorkTypes.remove(type);
                    } else {
                      selectedWorkTypes.add(type);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF7851A9) : const Color(0xFFC2C2C2),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    type,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : const Color(0xFF9D9D9D),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

/// 상단 고정 바 (여백)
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
