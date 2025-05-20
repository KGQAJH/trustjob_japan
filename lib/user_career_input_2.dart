import 'package:flutter/material.dart';
import 'components/add_frame.dart';
import 'popup/popup_select_city.dart';
import 'popup/popup_select_job.dart';
import 'components/input_bottom_navigation.dart';
import 'popup/popup_work_input.dart'; // PopupWorkInput 파일을 import합니다.
import 'user_career_input_1.dart'; //유저 1페이지
import 'user_career_input_3.dart'; //유저 3페이지
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class UserCareerInputJob extends StatefulWidget {
  const UserCareerInputJob({Key? key}) : super(key: key);

  @override
  UserCareerInputJobState createState() => UserCareerInputJobState();
}

class UserCareerInputJobState extends State<UserCareerInputJob> {
  bool _isDialogOpen = false;
  Set<String> selectedWorkTypes = {}; // 선택된 근무 형태 저장
  final List<String> workTypes = ["알바", "정규직", "계약직", "파견직", "인턴"]; // 근무 형태 리스트
  List<String> selectedLocations = []; // 선택된 위치 목록
  List<String> selectedJobs = []; // 선택된 업직종 목록
  String _selectedWorkPeriod = "";
  String _selectedWorkDate = "";
  String _selectedWorkPay = "";

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      selectedWorkTypes = Set<String>.from(parseList(jobPref['work_types']));
      selectedLocations = parseList(jobPref['locations']);
      selectedJobs = parseList(jobPref['jobs']);

      _selectedWorkPeriod = jobPref['period'] ?? "";
      String rawDate = jobPref['date']?.toString() ?? "";
      _selectedWorkDate =
          rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      _selectedWorkPay = jobPref['pay']?.toString() ?? "";
    });
  }

  Map<String, String> _workingConditions = {
    "근무기간": "",
    "근무일시": "",
    "급여": "",
  };

  List<String> parseList(dynamic raw) {
    try {
      // JSON 문자열이면 디코드
      if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).toList();
          }
        } catch (_) {
          // 쉼표로만 나눈 일반 문자열로 처리
          return raw.split(',').map((e) => e.trim()).toList();
        }
      }

      // 이미 List<String>이거나 List<dynamic>이 들어온 경우
      if (raw is List) {
        return raw
            .expand((item) {
              try {
                // 이중 인코딩된 항목 처리: '["정규직"]' 같은 것
                final decoded = jsonDecode(item);
                if (decoded is List) {
                  return decoded;
                } else {
                  return [decoded.toString()];
                }
              } catch (_) {
                return [item.toString()];
              }
            })
            .map((e) => e.toString().trim())
            .toList();
      }
    } catch (e) {
      print("parseList 오류: $e");
    }

    return [];
  }

  Future<void> _saveJobData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인이 필요합니다.")),
      );
      print("유저 ID 없음 - 데이터 저장 중단");
      return;
    }

    final jobData = {
      'userId': userId,
      'workTypes': selectedWorkTypes.toList(),
      'locations': selectedLocations,
      'jobs': selectedJobs,
      'workingConditions': {
        'period': _selectedWorkPeriod,
        'date': _selectedWorkDate,
        'pay': _selectedWorkPay,
      },
    };

    print("전송할 데이터: $jobData");

    try {
      final response = await http.post(
        Uri.parse(
            'http://43.203.226.194:3000/user_career_input2/saveJobData'), // 실제 서버 주소
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(jobData),
      );

      if (response.statusCode == 200) {
        print("근무 정보 저장 성공!");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("근무 정보가 저장되었습니다.")),
        );
      } else {
        print("저장 실패: ${response.body}");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      print("서버 오류 발생: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  Map<String, dynamic> getJobPreferences() {
    return {
      "work_types": selectedWorkTypes.toList(),
      "locations": selectedLocations,
      "jobs": selectedJobs,
      "period": _selectedWorkPeriod,
      "date": _selectedWorkDate,
      "pay": _selectedWorkPay,
    };
  }

  @override
  void initState() {
    super.initState();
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

  Future<void> saveJobData() async {
    await _saveJobData();
  }

  @override
  Widget build(BuildContext context) {
    // 상위 스크롤뷰에서 감싸주므로 여기선 내용만 반환
    return Container(
      color: const Color(0xFFF3F3F3),
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // (선택) 이 제목은 통합 페이지에서 이미 보여주면 삭제해도 됩니다
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(
              '유저 기본 정보',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),

          const SizedBox(height: 30),

          // 근무 위치
          _buildSection(
            title: '근무위치',
            addFrameText: '+ 위치 추가하기',
            onAddFrame: _showPopupAddCityCareer,
            child: _buildLocationFrame(),
          ),
          const SizedBox(height: 20),

          // 업직종
          _buildSection(
            title: '업직종',
            addFrameText: '+ 업종 추가하기',
            onAddFrame: _showPopupAddJobCareer,
            child: _buildJobFrame(),
          ),
          const SizedBox(height: 20),

          // 근무 형태 & 기간
          _buildWorkTypeSelection(),
          const SizedBox(height: 20),
          _buildWorkWriteSelection(),

          const SizedBox(height: 50), // 하단 여유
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

  Widget _buildWorkWriteSelection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 55),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(context, "근무 조건"),
          const SizedBox(height: 8),
          _buildConditionContainer([
            _buildConditionRow("근무기간", _selectedWorkPeriod),
            _buildConditionRow("근무일시", _selectedWorkDate),
            _buildConditionRow("급여", _selectedWorkPay),
          ]),
        ],
      ),
    );
  }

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
            // PopupWorkInput 팝업 열기
            final result = await showDialog<Map<String, String>>(
              context: context,
              builder: (BuildContext context) {
                return const PopupWorkInput();
              },
            );

            // 팝업 결과 처리
            // 반환된 데이터를 처리합니다.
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
        children: children, // This should accept List<Widget>
      ),
    );
  }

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

  Widget _buildWorkTypeSelection() {
    return Padding(
      // 🔸 좌우 여백을 55 → 70 으로 확대
      padding: const EdgeInsets.symmetric(horizontal: 70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '근무형태',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),

          const SizedBox(height: 16), // 🔸 제목 아래 간격 10 → 16

          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: workTypes.map((type) {
              final isSelected = selectedWorkTypes.contains(type);

              // 각각의 버튼 컨테이너
              final btn = GestureDetector(
                onTap: () {
                  setState(() {
                    isSelected
                        ? selectedWorkTypes.remove(type)
                        : selectedWorkTypes.add(type);
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    // 🔸 내부 패딩 확대
                    horizontal: 12, // 10 → 18
                    vertical: 8, // 6  → 10
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF7851A9)
                        : const Color(0xFFC2C2C2),
                    borderRadius:
                        BorderRadius.circular(8), // 5 → 8, 모서리도 살짝 더 둥글게
                  ),
                  child: Text(
                    type,
                    style: TextStyle(
                      fontSize: 15, // 🔸 글자 크기 14 → 15
                      fontWeight: FontWeight.bold,
                      color:
                          isSelected ? Colors.white : const Color(0xFF9D9D9D),
                    ),
                  ),
                ),
              );

              // 🔸 버튼 사이에 SizedBox 로 20px 간격
              return Row(
                children: [btn, const SizedBox(width: 20)],
              );
            }).toList(),
          ),

          const SizedBox(height: 32), // 🔸 섹션 하단 간격 20 → 32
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
