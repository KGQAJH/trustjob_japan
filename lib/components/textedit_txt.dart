import 'package:flutter/material.dart';

class TextEdit extends StatefulWidget {
  final String mainText; // 메인 텍스트
  final String subText; // 서브 텍스트
  final bool privacy; // 텍스트 숨김 여부
  final String? group; // 그룹 (옵션)
  final TextEditingController? controller; // 외부에서 컨트롤러를 전달받는 경우

  const TextEdit({
    Key? key,
    required this.mainText, // 필수
    required this.subText, // 필수
    this.privacy = false, // 기본값: 숨김 해제
    this.group, // 옵션
    this.controller,
  }) : super(key: key);

  // 입력값이 비어 있는지 확인하는 정적 메서드
  static bool isFilled(TextEditingController controller) {
    return controller.text.trim().isNotEmpty;
  }

  @override
  _TextEditState createState() => _TextEditState();
}

class _TextEditState extends State<TextEdit> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _hasUserTyped = false; // 사용자 입력 여부
  static final Map<String, String> _groupValues = {}; // 그룹별 입력 값 저장
  bool _showError = false; // 안내 메시지 표시 여부

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController(text: widget.subText);
    _focusNode = FocusNode();

    _focusNode.addListener(() {
      if (_focusNode.hasFocus && !_hasUserTyped) {
        // 포커스를 받을 때 서브 텍스트 제거
        setState(() {
          if (_controller.text == widget.subText) {
            _controller.clear();
          }
        });
      } else if (!_focusNode.hasFocus && _controller.text.isEmpty) {
        // 포커스를 잃었고 텍스트가 비어 있으면 서브 텍스트 복원
        setState(() {
          _controller.text = widget.subText;
          _hasUserTyped = false;
        });
      } else if (!_focusNode.hasFocus && widget.group != null && widget.group == 'sub') {
        // sub 그룹에 대해서만 비교 수행
        _compareValues();
      }
    });
  }

  void _compareValues() {
    final currentValue = _controller.text;
    final mainValue = _groupValues['main']; // main 그룹 값 가져오기

    if (mainValue != null && currentValue != mainValue) {
      setState(() {
        _showError = true; // 값이 다르면 안내 메시지 표시
      });
    } else {
      setState(() {
        _showError = false; // 값이 같으면 안내 메시지 숨김
      });
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 40), // 좌우 여백 추가
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          color: Colors.white, // 내부 흰색 배경
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center, // 세로 중앙 정렬
            children: [
              Container(
                width: 80, // 메인 텍스트의 고정 너비
                alignment: Alignment.centerLeft, // 텍스트 정렬
                child: Text(
                  widget.mainText, // 외부에서 전달받은 메인 텍스트
                  style: const TextStyle(
                    color: Color(0xFF9E9E9E),
                    fontSize: 15,
                    fontFamily: 'NotoSans',
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(width: 16), // 메인 텍스트와 서브 텍스트 간격
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  obscureText: widget.privacy && _hasUserTyped, // 입력 중일 때만 숨김
                  onChanged: (value) {
                    setState(() {
                      _hasUserTyped = value.isNotEmpty;
                      if (widget.group != null) {
                        _groupValues[widget.group!] = value; // 그룹별 값 저장
                      }
                    });
                  },
                  style: TextStyle(
                    color: _hasUserTyped
                        ? Colors.black // 텍스트가 입력된 경우 검은색
                        : const Color(0xFFC2C2C2), // 기본 회색
                    fontSize: 14,
                    fontFamily: 'NotoSans',
                    fontWeight: FontWeight.w400,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true, // 줄 간격 줄이기
                    contentPadding: EdgeInsets.symmetric(vertical: 5),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_showError) // 오류 메시지 표시
          Padding(
            padding: const EdgeInsets.only(left: 40, top: 5),
            child: Row(
              children: const [
                Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '입력값이 일치하지 않습니다.',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 13,
                      fontFamily: 'NotoSans',
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const Divider(
          height: 1,
          color: Color(0xFFF3F3F3), // 선 색상
          thickness: 1,
          indent: 40, // 좌측 여백
          endIndent: 40, // 우측 여백
        ),
      ],
    );
  }
}
