// corp_career_input3.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/add_frame.dart';
import 'popup/popup_select_city.dart';
import 'popup/popup_select_job.dart';
import 'components/input_bottom_navigation.dart';
import 'popup/popup_corp_work_input.dart'; // PopupWorkInput 파일
import 'corp_career_input_2.dart'; // 이전 페이지(예시)
import 'corp_career_input_4.dart'; // 다음 페이지(예시)
import 'components/textedit_check.dart'; // 기존의 TextEditCheck 위젯
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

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

  /// 데이터 저장 중인지 여부를 나타내는 변수
  bool _isSaving = false; // 추가된 부분

  /// 근무 조건 데이터
  Map<String, dynamic> _targetData = {};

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
                      selectedLocations.removeAt(entry.key);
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
                      selectedJobs.removeAt(entry.key);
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

  /// 채용 정보(기간, 근무일시, 급여) 저장 메서드
  Future<void> _saveWorkConditionsToDatabase() async {
    try {
      final corpId = await _getcorpId();
      if (corpId == null) {
        print("[_saveWorkConditionsToDatabase] 유저 ID가 존재하지 않아 데이터 저장 불가.");
        return;
      }

      final workConditionsData = {
        "corpId": corpId,
        "gender_no_pref": _isGenderNoPref ? 1 : 0,
        "career_no_pref": _isCareerNoPref ? 1 : 0,
        "nationality_no_pref": _isNationalityNoPref ? 1 : 0,
        "selected_work_types": selectedWorkTypes.toList(),
        "selected_locations": selectedLocations,
        "selected_jobs": selectedJobs,
        "work_period": _selectedWorkPeriod,
        "work_date": _selectedWorkDate,
        "work_pay": _selectedWorkPay,
      };

      final url = Uri.parse(
          "http://43.203.226.194:3000/corp_career_input3/saveWorkConditions");
      print("[_saveWorkConditionsToDatabase] POST 요청 보내는 중: $url");

      final response = await http
          .post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(workConditionsData),
      )
          .timeout(const Duration(seconds: 15), onTimeout: () {
        print("[_saveWorkConditionsToDatabase] 요청 타임아웃 발생");
        throw TimeoutException("서버 응답이 없습니다.");
      });

      print(
          "[_saveWorkConditionsToDatabase] http.post 응답 도착: ${response.statusCode}, ${response.body}");

      if (response.statusCode == 200) {
        print("[_saveWorkConditionsToDatabase] 채용 정보 데이터 저장 성공");
      } else {
        print(
            "[_saveWorkConditionsToDatabase] 채용 정보 데이터 저장 실패: ${response.body}");
        throw Exception("채용 정보 데이터 저장 실패");
      }
    } on TimeoutException catch (e) {
      print("[_saveWorkConditionsToDatabase] 채용 정보 데이터 저장 중 타임아웃 발생: $e");
      throw e;
    } catch (e) {
      print("[_saveWorkConditionsToDatabase] 채용 정보 데이터 저장 중 오류 발생: $e");
      throw e;
    }

    print("[_saveWorkConditionsToDatabase] 채용 정보 데이터 저장 완료");
  }

  /// 사용자 ID 가져오기
  Future<String?> _getcorpId() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null) {
      print("유저 ID가 존재하지 않습니다. 로그인이 필요합니다.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인 상태를 확인해주세요.")),
      );
    } else {
      print("현재 저장된 유저 ID: $corpId");
    }
    return corpId;
  }

  /// 다음 버튼 클릭 시 호출
  void _onNextButtonPressed() async {
    print("=== 저장 버튼 클릭됨 ===");
    print("현재 채용 정보 데이터: $_targetData");
    print("현재 선택된 위치: $selectedLocations");
    print("현재 선택된 업종: $selectedJobs");
    print("근무형태: $selectedWorkTypes");
    print("채용기간: $_selectedWorkPeriod");
    print("근무일시: $_selectedWorkDate");
    print("급여: $_selectedWorkPay");

    setState(() {
      _isSaving = true; // 저장 시작
    });

    // 10초 후에도 _isSaving == true 라면, "아직 대기 중" 로그 출력
    Future.delayed(const Duration(seconds: 10), () {
      if (_isSaving) {
        print("[DEBUG] 10초 지났지만 아직 요청 대기 중입니다...");
      }
    });

    try {
      // 채용 정보 데이터 저장
      print("채용 정보 데이터 저장 시작");
      await _saveWorkConditionsToDatabase();
      print("채용 정보 데이터 저장 완료");

      print("모든 데이터 저장 완료. 다음 페이지로 이동합니다.");

      // 저장이 다 끝났으니 _isSaving = false
      setState(() {
        _isSaving = false;
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const CorpCareerInputKeyWord(),
        ),
      );
    } catch (e) {
      print("데이터 저장 중 오류 발생: $e");
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("데이터 저장 중 오류가 발생했습니다. 다시 시도해주세요.")),
      );
    }
  }

  /// 공통 섹션 레이아웃 (기존)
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
            value.isNotEmpty ? value : "입력 안 됨",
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
          Wrap(
            spacing: 10,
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF7851A9)
                        : const Color(0xFFC2C2C2),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    type,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color:
                          isSelected ? Colors.white : const Color(0xFF9D9D9D),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      body: Stack(
        children: [
          Column(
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
                  _onNextButtonPressed();
                },
              ),
            ],
          ),
          if (_isSaving)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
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
