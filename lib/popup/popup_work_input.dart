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
  late final AnimationController _animationController = AnimationController(
    duration: const Duration(milliseconds: 300),
    vsync: this,
  );

  late final Animation<Offset> _slideAnimation = Tween<Offset>(
    begin: const Offset(0, 1),
    end: Offset.zero,
  ).animate(CurvedAnimation(
    parent: _animationController,
    curve: Curves.easeOut,
  ));

  final TextEditingController _payController = TextEditingController();
  final FocusNode _payFocusNode = FocusNode();

  DateTime _selectedDate = DateTime.now();
  String _selectedPeriod = "1개월";
  bool _isNoPreferenceDate = false;
  bool _isNegotiablePay = false;

  @override
  void initState() {
    super.initState();
    _animationController.forward();
    _payFocusNode.addListener(() {
      setState(() {}); // 포커스 상태 변화 감지
    });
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

  Widget buildWorkingTime() {
    return ComboBox(
      mainText: "⏳재직기간", // 메인 텍스트
      subText: "희망 근무기간을 선택하세요.", // 서브 텍스트
      items: [
        "1개월",
        "2개월",
        "3개월",
        "4개월",
        "5개월",
        "6개월 이상",
      ], // 선택 항목
      onItemSelected: (value) {
        setState(() {
          _selectedPeriod = value!;
          print("Selected working time: $_selectedPeriod"); // 선택된 값 출력
        });
      },
    );
  }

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
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  "📆출근날짜",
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
                      if (_isNoPreferenceDate)
                        return; // "상관없음" 상태일 때 날짜 선택 비활성화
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
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontSize: 15,
                        color: _isNoPreferenceDate ? Colors.grey : Colors.black,
                      ),
                    ),
                  ),
                ),
                const Icon(
                  Icons.calendar_today,
                  size: 18,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 30),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Checkbox(
                value: _isNoPreferenceDate,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (value) {
                  setState(() {
                    _isNoPreferenceDate = value!;
                    if (_isNoPreferenceDate) {
                      _selectedDate = DateTime(2000, 1, 1); // 날짜 초기화
                    }
                  });
                },
              ),
              const SizedBox(width: 0),
              const Text(
                "상관없음",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF9E9E9E),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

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
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  "💰급여",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF9E9E9E),
                  ),
                ),
                const SizedBox(width: 40),
                Expanded(
                  child: TextField(
                    controller: _payController,
                    keyboardType: TextInputType.number,
                    enabled: !_isNegotiablePay, // 체크박스 체크 시 입력 불가
                    onChanged: (value) {
                      if (!_isNegotiablePay) {
                        final num =
                            int.tryParse(value.replaceAll(",", "")) ?? 0;
                        final formatted = NumberFormat("#,###").format(num);
                        setState(() {
                          _payController.value = TextEditingValue(
                            text: formatted,
                            selection: TextSelection.collapsed(
                                offset: formatted.length),
                          );
                        });
                      }
                    },
                    style: TextStyle(
                      color: _isNegotiablePay
                          ? Colors.grey // 체크박스 체크 시 회색
                          : Colors.black, // 기본 검정색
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Checkbox(
                value: _isNegotiablePay,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (value) {
                  setState(() {
                    _isNegotiablePay = value!;
                    if (_isNegotiablePay) {
                      _payController.text = "회사 내규에 따름"; // 체크 시 텍스트 설정
                    } else {
                      _payController.clear(); // 체크 해제 시 텍스트 초기화
                    }
                  });
                },
              ),
              const SizedBox(width: 0),
              const Text(
                "회사 내규에 따름",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF9E9E9E),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMainHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: const [
          Icon(
            Icons.check_circle,
            color: Color.fromARGB(255, 0, 0, 0),
            size: 24,
          ),
          SizedBox(width: 8),
          Text(
            '희망 근무조건',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color.fromARGB(255, 0, 0, 0),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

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
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(25),
                      topRight: Radius.circular(25),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMainHeader(),
                      SizedBox(height: 20),
                      buildWorkingTime(),
                      SizedBox(height: 20),
                      buildWorkFirstTime(),
                      SizedBox(height: 20),
                      buildWorkPaySet(),
                      SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () {
                          String? pay = _isNegotiablePay
                              ? null // "회사 내규에 따름"일 경우 null
                              : "${_payController.text.replaceAll(",", "")}0000"; // 입력된 값 원 단위로 변환
                          String date = _isNoPreferenceDate
                              ? "상관없음"
                              : DateFormat('yy-MM-dd').format(
                                  _selectedDate); // "상관없음"이 체크된 경우 true, 그렇지 않으면 선택된 날짜 출력

                          final result = {
                            'period': _selectedPeriod,
                            'date': _isNoPreferenceDate
                                ? "상관없음" // "상관없음"일 경우 true
                                : DateFormat('yy-MM-dd').format(_selectedDate),
                            'pay': pay ?? "회사 내규에 따름", // 급여가 null이면 "true"로 출력
                          };
                          // 데이터 반환
                          Navigator.pop(context, result); // 결과 데이터 반환
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color.fromARGB(255, 0, 0, 0),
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
