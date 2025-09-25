import 'package:flutter/material.dart';

class TextEdit extends StatefulWidget {
  final String mainText; // 메인 텍스트
  final String subText; // 서브 텍스트
  final bool privacy; // 텍스트 숨김 여부
  final String? group; // 그룹 (옵션)
  final TextEditingController? controller; // 외부에서 컨트롤러를 전달받는 경우
  final bool readOnly; // ✅ 여기에 추가

  const TextEdit({
    Key? key,
    required this.mainText, // 필수
    required this.subText, // 필수
    this.privacy = false, // 기본값: 숨김 해제
    this.group, // 옵션
    this.controller,
    this.readOnly = false, // ✅ 기본값 false
  }) : super(key: key);

  @override
  _TextEditState createState() => _TextEditState();
}

class _TextEditState extends State<TextEdit> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  static final Map<String, String> _groupValues = {}; // 그룹별 입력 값 저장
  bool _showError = false;
  bool _showInfo = false; // 안내 메시지 표시 여부
  bool _hasUserTyped = false; // 사용자 입력 여부를 추적

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = FocusNode();

    // 포커스 이벤트 리스너
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && widget.group == 'sub') {
        // 포커스를 잃었을 때 sub 그룹 비교
        _compareValues();
      }
    });
  }

  void _compareValues() {
    final currentValue = _controller.text.trim();
    final mainValue = _groupValues['main']; // main 그룹 값 가져오기

    if (mainValue != null && currentValue != mainValue) {
      setState(() {
        _showError = true; // 값이 다르면 안내 메시지 표시
        _showInfo = false;
      });
    } else {
      setState(() {
        _showInfo = true; // 값이 같으면 안내 메시지 숨김
        _showError = false;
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
          padding: const EdgeInsets.symmetric(horizontal: 10), // 내부 패딩
          height: 42, // CareerDurationPicker와 동일한 높이
          decoration: BoxDecoration(
            color: Colors.white, // 내부 흰색 배경
            border: Border.all(color: const Color(0xFFF3F3F3), width: 1),
          ),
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
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(width: 16), // 메인 텍스트와 서브 텍스트 간격
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  obscureText: widget.privacy, // 텍스트 숨김 여부
                  readOnly: widget.readOnly, // ✅ 여기에 적용하면 끝!

                  onChanged: (value) {
                    debugPrint("값 변경: $value"); // 디버깅
                    setState(() {
                      _hasUserTyped = value.trim().isNotEmpty; // 사용자 입력 여부 업데이트
                      if (widget.group != null) {
                        _groupValues[widget.group!] = value; // 그룹별 값 저장
                      }
                    });
                  },
                  style: TextStyle(
                    color: _hasUserTyped
                        ? Colors.black // 입력값이 있으면 검은색
                        : const Color(0xFFC2C2C2), // 입력값이 없으면 서브 텍스트 색상
                    fontSize: 15,
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w400,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.subText, // 서브 텍스트를 hintText로 설정
                    hintStyle: const TextStyle(
                      color: Color(0xFFC2C2C2), // 서브 텍스트 색상
                      fontSize: 15,
                      fontFamily: 'NotoSansKR',
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true, // 줄 간격 줄이기
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 10), // 높이 조정
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_showError) // 오류 메시지 표시
          const Padding(
            padding: EdgeInsets.only(left: 40, top: 5),
            child: Row(
              children: [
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
                      fontFamily: 'NotoSansKR',
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_showInfo) // 일치 메시지 표시
          const Padding(
            padding: EdgeInsets.only(left: 40, top: 5),
            child: Row(
              children: [
                Icon(
                  Icons.check,
                  color: Color.fromARGB(255, 1, 141, 78),
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '암호가 일치합니다!',
                    style: TextStyle(
                      color: Color.fromARGB(255, 0, 157, 78),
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
          color: Color(0xFFF3F3F3), // 선 색상
          thickness: 1,
          indent: 40, // 좌측 여백
          endIndent: 40, // 우측 여백
        ),
      ],
    );
  }
}
