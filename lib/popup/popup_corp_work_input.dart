import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trustjob/components/text_combo_box.dart';

class PopupWorkInput extends StatefulWidget {
  final Map<String, String>? existingCareer;

  const PopupWorkInput({Key? key, this.existingCareer}) : super(key: key);

  @override
  State<PopupWorkInput> createState() => _PopupWorkInputState();
}

class _PopupWorkInputState extends State<PopupWorkInput>
    with SingleTickerProviderStateMixin {
  // ─────────────────────────────────────────
  // 1) Animation
  // ─────────────────────────────────────────
  late final AnimationController _animationController = AnimationController(
    duration: const Duration(milliseconds: 300),
    vsync: this,
  );

  late final Animation<Offset> _slideAnimation = Tween<Offset>(
    begin: const Offset(0, 1),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ),
  );

  // ─────────────────────────────────────────
  // 2) 기존 변수들
  // ─────────────────────────────────────────
  final TextEditingController _payController = TextEditingController();
  final FocusNode _payFocusNode = FocusNode();

  String _selectedPeriod = "1개월";   // 재직기간 콤보박스 값
  DateTime _selectedDate = DateTime.now();
  bool _isNoPreferenceDate = false;  // 출근날짜 "상관없음"
  bool _isNegotiablePay = false;     // 급여 "회사 내규에 따름"

  // ─────────────────────────────────────────
  // 3) 연령대
  // ─────────────────────────────────────────
  String? _selectedBirthYear; // 예: "2023년 (만 0세)"
  bool _isAgeOver = false;
  bool _isAgeUnder = false;

  @override
  void initState() {
    super.initState();
    _animationController.forward();
    _payFocusNode.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _animationController.dispose();
    _payController.dispose();
    super.dispose();
  }

  void _closePopup() {
    if (mounted) {
      Navigator.pop(context);
    }
  }

  // ─────────────────────────────────────────
  // 만 나이 계산
  // ─────────────────────────────────────────
  int _calculateInternationalAge(int birthYear) {
    final now = DateTime.now();
    final approxBirthDate = DateTime(birthYear, 1, 1);
    int age = now.year - approxBirthDate.year;
    final thisYearsBirthDate = DateTime(now.year, 1, 1);
    if (now.isBefore(thisYearsBirthDate)) {
      age--;
    }
    return age;
  }

  // ─────────────────────────────────────────
  // "YYYY년 (만 XX세)" 항목 생성
  // ─────────────────────────────────────────
  List<String> _buildYearItems() {
    final currentYear = DateTime.now().year;
    List<String> list = [];
    for (int y = currentYear; y >= 1945; y--) {
      final age = currentYear - y;
      list.add("$y년 (만 ${age}세)");
    }
    return list;
  }

  // ─────────────────────────────────────────
  // 재직기간 (기존)
  // ─────────────────────────────────────────
  Widget buildWorkingTime() {
    return ComboBox(
      mainText: "최소근무",
      subText: "선택",
      items: [
        "1개월",
        "2개월",
        "3개월",
        "4개월",
        "5개월",
        "6개월 이상",
      ],
      onItemSelected: (value) {
        setState(() {
          _selectedPeriod = value!;
        });
      },
    );
  }

  // ─────────────────────────────────────────
  // 출근날짜 (기존)
  // ─────────────────────────────────────────
  Widget buildWorkFirstTime() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 330,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFF3F3F3)),
              color: Colors.white,
            ),
            child: Row(
              children: [
                const Text(
                  "출근날짜",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF9E9E9E),
                  ),
                ),
                const SizedBox(width: 35),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      if (_isNoPreferenceDate) return;
                      final pickedDate = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                      );
                      if (pickedDate != null) {
                        setState(() => _selectedDate = pickedDate);
                      }
                    },
                    child: Text(
                      _isNoPreferenceDate
                          ? "상관없음"
                          : DateFormat('yy-MM-dd').format(_selectedDate),
                      style: TextStyle(
                        fontSize: 15,
                        color: _isNoPreferenceDate ? Colors.grey : Colors.black,
                      ),
                    ),
                  ),
                ),
                const Icon(Icons.calendar_today, size: 18, color: Colors.grey),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 30),
          child: Row(
            children: [
              Checkbox(
                value: _isNoPreferenceDate,
                onChanged: (value) {
                  setState(() {
                    _isNoPreferenceDate = value ?? false;
                    if (_isNoPreferenceDate) {
                      _selectedDate = DateTime(2000, 1, 1);
                    }
                  });
                },
              ),
              const Text(
                "상관없음",
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF9E9E9E),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────
  // 급여 (기존)
  // ─────────────────────────────────────────
  Widget buildWorkPaySet() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 330,
            padding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFF3F3F3)),
              color: Colors.white,
            ),
            child: Row(
              children: [
                const Text(
                  "급여",
                  style: TextStyle(
                    fontSize: 15,
                    color: Color(0xFF9E9E9E),
                  ),
                ),
                const SizedBox(width: 40),
                Expanded(
                  child: TextField(
                    controller: _payController,
                    keyboardType: TextInputType.number,
                    enabled: !_isNegotiablePay,
                    onChanged: (value) {
                      if (!_isNegotiablePay) {
                        final num = int.tryParse(value.replaceAll(",", "")) ?? 0;
                        final formatted = NumberFormat("#,###").format(num);
                        setState(() {
                          _payController.value = TextEditingValue(
                            text: formatted,
                            selection: TextSelection.collapsed(
                              offset: formatted.length,
                            ),
                          );
                        });
                      }
                    },
                    style: TextStyle(
                      color: _isNegotiablePay ? Colors.grey : Colors.black,
                    ),
                    decoration: const InputDecoration(
                      suffixText: "만원 이상",
                      hintText: "최소 금액 입력",
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 30),
          child: Row(
            children: [
              Checkbox(
                value: _isNegotiablePay,
                onChanged: (value) {
                  setState(() {
                    _isNegotiablePay = value ?? false;
                    if (_isNegotiablePay) {
                      _payController.text = "회사 내규에 따름";
                    } else {
                      _payController.clear();
                    }
                  });
                },
              ),
              const Text(
                "회사 내규에 따름",
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF9E9E9E),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────
  // 연령대 - "재직기간"과 같은 형태로!
  // 단일 콤보박스에 "연령대", 오른쪽에 "선택된 값"
  // ─────────────────────────────────────────
  Widget buildAgeComboBox() {
    return ComboBox(
      mainText: "나이",    // 재직기간과 완전히 동일한 UI
      subText: "선택",
      items: _buildYearItems(), // 예: "2023년 (만 0세)" ...
      onItemSelected: (value) {
        setState(() {
          _selectedBirthYear = value;
        });
      },
    );
  }

  Widget buildAgeWithCheckBox() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // (1) 콤보박스 (재직기간과 동일한 UI)
        ComboBox(
          mainText: "나이",    // 왼쪽 라벨
          subText: "선택",      // 선택 전 텍스트
          items: _buildYearItems(), // 항목: ["2023년 (만 0세)", "2022년 (만 1세)", ...]
          onItemSelected: (value) {
            setState(() {
              // 예) "2023년 (만 0세)"
              _selectedBirthYear = value;
            });
          },
        ),
        Padding(
          padding: const EdgeInsets.only(left: 30),
          child: Row(
            children: [
              // 이상
              Checkbox(
                value: _isAgeOver,
                onChanged: (bool? value) {
                  setState(() {
                    _isAgeOver = value ?? false;
                    if (_isAgeOver) _isAgeUnder = false;
                  });
                },
              ),
              const Text(
                "이상",
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF9E9E9E),
                ),
              ),
              // 이하
              Checkbox(
                value: _isAgeUnder,
                onChanged: (bool? value) {
                  setState(() {
                    _isAgeUnder = value ?? false;
                    if (_isAgeUnder) _isAgeOver = false;
                  });
                },
              ),
              const Text(
                "이하",
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF9E9E9E),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }



  // ─────────────────────────────────────────
  // 상단 헤더
  // ─────────────────────────────────────────
  Widget _buildMainHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: const [
          Icon(Icons.check_circle, color: Color(0xFF7851A9), size: 24),
          SizedBox(width: 8),
          Text(
            '희망 채용조건',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF7851A9),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return GestureDetector(
      onTap: _closePopup,
      child: Scaffold(
        backgroundColor: Colors.black54,
        body: GestureDetector(
          onTap: () {}, 
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: _slideAnimation,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: screenWidth,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(25),
                      topRight: Radius.circular(25),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 20),
                      _buildMainHeader(),
                      const SizedBox(height: 20),
                      buildAgeWithCheckBox(), // 나이이 (재직기간과 동일한 프레임)
                      const SizedBox(height: 20),
                      buildWorkingTime(),   // 재직기간
                      const SizedBox(height: 20),
                      buildWorkFirstTime(), // 출근날짜
                      const SizedBox(height: 20),
                      buildWorkPaySet(),    // 급여
                      const SizedBox(height: 20),

                      ElevatedButton(
                        onPressed: () {
                          // 1) 급여
                          String? pay = _isNegotiablePay
                              ? null
                              : "${_payController.text.replaceAll(",", "")}0000";

                          // 2) 출근날짜
                          String date = _isNoPreferenceDate
                              ? "상관없음"
                              : DateFormat('yy-MM-dd').format(_selectedDate);

                          // 3) 연령대
                          // ex) "2023년 (만 0세)"
                          String birthYear = _selectedBirthYear ?? "";

                          // 4) 이상/이하
                          String ageType = "";
                          if (_isAgeOver) {
                            ageType = "이상";
                          } else if (_isAgeUnder) {
                            ageType = "이하";
                          }

                          final result = {
                            'period': _selectedPeriod,
                            'date': date,
                            'pay': pay ?? "회사 내규에 따름",
                            'birthYear': birthYear,
                            'ageType': ageType,
                          };

                          Navigator.pop(context, result);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7851A9),
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(0),
                          ),
                        ),
                        child: const Text(
                          '등록',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      // ─────────────────────────────────────────
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
