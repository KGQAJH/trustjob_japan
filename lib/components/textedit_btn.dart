import 'package:flutter/material.dart';
import 'dart:async';

class TextEditBtn extends StatefulWidget {
  final String labelText; // 레이블 텍스트
  final String hintText; // 힌트 텍스트
  final String buttonText; // 버튼 텍스트
  final String? guideText; // 안내 메시지 (옵션)
  final int? timer; // 타이머 (옵션)
  final TextEditingController? controller; // 외부에서 전달받은 컨트롤러
  final VoidCallback? onPressed; // 버튼 클릭 시 호출할 함수

  const TextEditBtn({
    super.key,
    required this.labelText,
    required this.hintText,
    required this.buttonText,
    this.guideText,
    this.timer,
    this.controller,
    this.onPressed,
  });

  // 입력값이 비어 있는지 확인하는 정적 메서드
  static bool isFilled(TextEditingController controller) {
    return controller.text.trim().isNotEmpty;
  }

  @override
  _TextEditBtnState createState() => _TextEditBtnState();
}

class _TextEditBtnState extends State<TextEditBtn> {
  late TextEditingController _internalController; // 내부 컨트롤러
  late FocusNode _focusNode;
  bool _showGuideMessage = false; // 안내 메시지 표시 여부
  int _remainingTime = 0; // 남은 시간
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _internalController = widget.controller ?? TextEditingController();
    _focusNode = FocusNode();
    if (widget.timer != null) {
      _remainingTime = widget.timer!;
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _internalController.dispose(); // 외부 컨트롤러가 없을 경우만 내부 컨트롤러 해제
    }
    _focusNode.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    setState(() {
      _remainingTime = widget.timer ?? 0;
      _showGuideMessage = true;
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime <= 1) {
        timer.cancel();
      }
      setState(() {
        _remainingTime--;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 40), // 좌우 여백
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          color: Colors.white, // 내부 배경 흰색
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 80, // 고정 너비
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.labelText,
                  style: const TextStyle(
                    color: Color(0xFF9E9E9E),
                    fontSize: 15,
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _internalController,
                  onChanged: (value) {
                    debugPrint('입력 중 값: $value'); // 사용자가 입력하는 값을 출력
                    if (widget.controller != null) {
                      widget.controller!.text = value; // 외부 컨트롤러와 동기화
                    }
                  },
                  focusNode: _focusNode,
                  style: const TextStyle(
                    color: Color(0xFF434343),
                    fontSize: 14,
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w400,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: const TextStyle(
                      color: Color(0xFFC2C2C2),
                      fontSize: 14,
                      fontFamily: 'NotoSansKR',
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: widget.onPressed ??
                    () {
                      if (widget.guideText != null) {
                        _startTimer();
                      }
                    },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF434343),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(2),
                    side: const BorderSide(color: Color(0xFF9E9E9E)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(5, 30),
                ),
                child: Text(
                  widget.buttonText,
                  style: const TextStyle(
                    color: Color(0xFF434343),
                    fontSize: 13,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.guideText != null) // 안내 메시지가 설정된 경우에만 표시
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: _showGuideMessage ? 40 : 0,
            padding: const EdgeInsets.only(left: 40),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${widget.guideText} ${_remainingTime > 0 ? '($_remainingTime초)' : ''}',
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 13,
                      fontFamily: 'NotoSansKR',
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const Divider(
          height: 1,
          color: Color(0xFFF3F3F3),
          thickness: 1,
          indent: 40,
          endIndent: 40,
        ),
      ],
    );
  }
}
