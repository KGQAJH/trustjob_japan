import 'package:flutter/material.dart';

class CareerTextEdit extends StatefulWidget {
  final String mainText; // 메인 텍스트
  final String subText; // 서브 텍스트
  final bool privacy; // 텍스트 숨김 여부
  final String? group; // 그룹 (옵션)
  final TextEditingController? controller; // 외부에서 컨트롤러를 전달받는 경우
  final Function(String)? onChanged; // onChanged 매개변수 추가
  final VoidCallback? onTap; // ✅ 추가: 클릭 이벤트 처리
  final bool readOnly; // 추가: 읽기 전용 여부
  final IconData? icon; // ✅ 아이콘 파라미터 추가

  const CareerTextEdit({
    Key? key,
    required this.mainText, // 필수
    required this.subText, // 필수
    this.privacy = false, // 기본값: 숨김 해제
    this.group, // 옵션
    this.controller,
    this.onChanged, // 추가
    this.onTap, // ✅ 추가: 클릭 이벤트
    this.readOnly = false,
    this.icon, // ✅ 선택적 아이콘
  }) : super(key: key);

  @override
  _CareerTextEditState createState() => _CareerTextEditState();
}

class _CareerTextEditState extends State<CareerTextEdit> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = FocusNode();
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
        GestureDetector(
          // ✅ 추가: 전체 영역 클릭 가능하도록 GestureDetector로 감싸기
          onTap: widget.onTap, // ✅ 클릭 시 외부에서 전달된 onTap 이벤트 실행
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 10), // 좌우 여백 추가
            padding: const EdgeInsets.symmetric(horizontal: 10), // 내부 패딩
            height: 42, // CareerDurationPicker와 동일한 높이
            decoration: BoxDecoration(
              color: Colors.white, // 내부 흰색 배경
              border: Border.all(
                  color: const Color.fromARGB(255, 3, 3, 3), width: 1),
              borderRadius: BorderRadius.circular(12), // ✅ 둥근 테두리 추가
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center, // 세로 중앙 정렬
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: Colors.grey),
                  const SizedBox(width: 10),
                ],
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
                    controller: _controller,
                    focusNode: _focusNode,
                    obscureText: widget.privacy, // 텍스트 숨김 여부
                    onChanged: widget.onChanged, // onChanged 연결
                    style: const TextStyle(
                      color: Colors.black, // 입력값 색상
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
                    readOnly: widget.readOnly, // readOnly 값에 따라 수정 불가 처리
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 15), // ✅ 아래 간격 추가
      ],
    );
  }
}
