import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PopupAddCareer extends StatefulWidget {
  final Map<String, String>? existingCareer;

  const PopupAddCareer({Key? key, this.existingCareer}) : super(key: key);

  @override
  State<PopupAddCareer> createState() => _PopupAddCareerState();
}

class _PopupAddCareerState extends State<PopupAddCareer>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;

  final TextEditingController _taskController = TextEditingController();
  final TextEditingController _companyController = TextEditingController();
  final FocusNode _taskFocusNode = FocusNode();
  final FocusNode _companyFocusNode = FocusNode();

  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime(2000, 1, 1),
    end: DateTime.now(),
  );

  String? _displayText;
  bool _isCurrentlyWorking = false; // 체크박스 상태 변수

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _animationController.forward();
    _displayText = "근무 기간을 선택해주세요";

    if (widget.existingCareer != null) {
      _companyController.text = widget.existingCareer!['company'] ?? '';
      _taskController.text = widget.existingCareer!['task'] ?? '';
      _displayText = widget.existingCareer!['duration'] ?? "근무 기간을 선택해주세요";

      // "재직 중" 상태 초기화
      if (_displayText?.contains("재직 중") ?? false) {
        _isCurrentlyWorking = true;
        _selectedDateRange = DateTimeRange(
          start:
              DateFormat('yyyy. MM. dd').parse(_displayText!.split(' ~ ')[0]),
          end: DateTime.now(),
        );
      } else {
        final dates = _displayText?.split(' ~ ') ?? [];
        if (dates.length == 2) {
          _selectedDateRange = DateTimeRange(
            start: DateFormat('yyyy. MM. dd').parse(dates[0]),
            end: DateFormat('yyyy. MM. dd').parse(dates[1]),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _taskController.dispose();
    _companyController.dispose();
    _taskFocusNode.dispose();
    _companyFocusNode.dispose();
    super.dispose();
  }

  Future<void> _showDateRangePicker() async {
    if (_isCurrentlyWorking) {
      // "재직 중" 상태에서는 날짜 선택 불가
      return;
    }

    DateTimeRange? picked = await showDateRangePicker(
      context: context,
      initialDateRange: _selectedDateRange,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.blue,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
              secondary: Colors.blue,
              onSecondary: Colors.white,
            ),
            dialogBackgroundColor: Colors.white,
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.blue,
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaleFactor: 1.0,
            ),
            child: Container(
              height: MediaQuery.of(context).size.height * 0.7,
              child: child!,
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDateRange = picked;
        _updateDisplayText();
      });
    }
  }

  void _updateDisplayText() {
    if (_isCurrentlyWorking) {
      // "재직 중" 체크 시 텍스트를 "입사일 ~ 재직 중"으로 설정
      _displayText =
          "${DateFormat('yyyy. MM. dd').format(_selectedDateRange.start)} ~ 재직 중";
    } else {
      // "재직 중" 해제 시 입사일과 퇴사일로 표시
      _displayText =
          "${DateFormat('yyyy. MM. dd').format(_selectedDateRange.start)} ~ ${DateFormat('yyyy. MM. dd').format(_selectedDateRange.end)}";
    }
  }

  void _closePopup() {
    if (mounted) {
      Navigator.pop(context);
    }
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
                child: IntrinsicHeight(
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
                        _buildHeader(),
                        _buildContent(),
                        _buildFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle,
            color: Color.fromARGB(255, 0, 0, 0),
            size: 24,
          ),
          const SizedBox(width: 8),
          const Text(
            '경력사항',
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

  Widget _buildContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '회사명',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 2),
              Baseline(
                baseline: 12,
                baselineType: TextBaseline.alphabetic,
                child: const Icon(
                  Icons.fiber_manual_record,
                  color: Colors.red,
                  size: 8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _companyController,
            focusNode: _companyFocusNode,
            style: const TextStyle(
              fontSize: 15,
              color: Colors.black,
            ),
            decoration: InputDecoration(
              hintText: '회사명을 입력해주세요',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '근무 기간',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 2),
              Baseline(
                baseline: 12,
                baselineType: TextBaseline.alphabetic,
                child: const Icon(
                  Icons.fiber_manual_record,
                  color: Colors.red,
                  size: 8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: _showDateRangePicker,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFBDBDBD)),
                borderRadius: BorderRadius.circular(5),
                color: Colors.white,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _displayText ?? "근무 기간을 선택해주세요",
                    style: TextStyle(
                      fontSize: 15,
                      color: _displayText == "근무 기간을 선택해주세요"
                          ? Colors.grey
                          : Colors.black,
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
          const SizedBox(height: 5),
          Row(
            children: [
              Checkbox(
                value: _isCurrentlyWorking,
                onChanged: (bool? value) {
                  setState(() {
                    _isCurrentlyWorking = value ?? false;
                    _updateDisplayText();
                  });
                },
              ),
              const Text(
                '재직 중',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey, // 폰트 색상을 회색으로 변경
                ),
              )
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '담당 업무',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 2),
              Baseline(
                baseline: 12,
                baselineType: TextBaseline.alphabetic,
                child: const Icon(
                  Icons.fiber_manual_record,
                  color: Colors.red,
                  size: 8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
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
              labelText: '담당하신 업무를 간략하게 적어주세요!',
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
    );
  }

  Widget _buildFooter() {
    return Padding(
        padding: const EdgeInsets.all(20),
        child: ElevatedButton(
          onPressed: () {
            if (_companyController.text.isEmpty ||
                _displayText == null ||
                _taskController.text.isEmpty) {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('입력 오류'),
                  content: const Text('모든 필드를 입력해주세요.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('확인'),
                    ),
                  ],
                ),
              );
              return;
            }

            if (mounted) {
              Navigator.pop(context, {
                'company': _companyController.text,
                'duration': _isCurrentlyWorking
                    ? "${DateFormat('yyyy. MM. dd').format(_selectedDateRange.start)} ~ 재직 중"
                    : _displayText!,
                'task': _taskController.text,
              });
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Color.fromARGB(255, 0, 0, 0),
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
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
        ));
  }
}
