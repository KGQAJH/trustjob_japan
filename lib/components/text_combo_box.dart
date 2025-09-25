import 'package:flutter/material.dart';

class ComboBox extends StatefulWidget {
  final String mainText; // 메인 텍스트
  final String subText; // 서브 텍스트
  final List<String> items; // 드롭다운 항목
  final ValueChanged<String?>? onItemSelected; // 선택된 값 전달 콜백
  final String? initialValue; // 초기값
  final IconData? icon; // ✅ 아이콘 파라미터 추가

  const ComboBox({
    super.key,
    required this.mainText,
    required this.subText,
    required this.items,
    this.onItemSelected,
    this.initialValue,
    this.icon, // ✅ 선택적 아이콘
  });

  @override
  _ComboBoxState createState() => _ComboBoxState();
}

class _ComboBoxState extends State<ComboBox> {
  String? selectedItem; // 선택된 항목
  final GlobalKey _dropdownKey = GlobalKey(); // 드롭다운 키
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    selectedItem = widget.initialValue; // 초기값 설정
  }

  @override
  void didUpdateWidget(covariant ComboBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue) {
      setState(() {
        selectedItem = widget.initialValue; // 초기값 변경 시 업데이트
      });
    }
  }

  @override
  void dispose() {
    _removeOverlay();
    super.dispose();
  }

  void _toggleDropdown() {
    if (_overlayEntry != null) {
      _removeOverlay();
    } else {
      _createOverlay();
    }
  }

  void _createOverlay() {
    final RenderBox renderBox =
        _dropdownKey.currentContext!.findRenderObject() as RenderBox;
    final Offset offset = renderBox.localToGlobal(Offset.zero);
    final double fullWidth = renderBox.size.width; // 컴포넌트의 전체 가로 길이
    const double internalPadding = 10.0; // 컴포넌트 내부의 패딩
    const double externalMargin = 40.0; // 컴포넌트 외부의 마진 값

    // 드롭다운 목록의 가로 크기: 전체 너비에서 내부 패딩과 외부 마진을 뺀 값
    final double dropdownWidth =
        fullWidth - (internalPadding * 4) - externalMargin;

    // 드롭다운 위치: 컴포넌트의 시작 위치 + 외부 마진 + 내부 패딩
    final double dropdownLeft = offset.dx + externalMargin;

    _overlayEntry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // 외부 영역 터치 감지
          GestureDetector(
            onTap: _removeOverlay, // 다른 곳 터치 시 드롭다운 닫기
            behavior: HitTestBehavior.translucent,
            child: Container(
              color: Colors.transparent, // 투명한 전체 화면
            ),
          ),
          Positioned(
            left: dropdownLeft, // 목록이 컴포넌트와 정확히 정렬되도록 설정
            top: offset.dy + renderBox.size.height, // 컴포넌트 바로 아래에 위치
            width: dropdownWidth, // 드롭다운 목록의 너비 설정
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(
                  maxHeight: 300, // 원하는 값으로 조정
                ),
                width: dropdownWidth, // 목록 컨테이너의 너비 설정
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFF3F3F3)),
                  borderRadius: const BorderRadius.all(Radius.circular(0)),
                ),
                child: ListView(
                  padding: EdgeInsets.zero, // 내부 여백 제거
                  shrinkWrap: true,
                  children: widget.items
                      .map(
                        (item) => InkWell(
                          onTap: () {
                            setState(() {
                              selectedItem = item;
                            });
                            if (widget.onItemSelected != null) {
                              widget.onItemSelected!(item); // 선택된 값을 상위로 전달
                            }
                            _removeOverlay();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 10, horizontal: internalPadding),
                            child: Text(
                              item,
                              style: const TextStyle(
                                fontSize: 15,
                                color: Color(0xFF000000),
                                fontFamily: 'NotoSansKR',
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          key: _dropdownKey,
          onTap: _toggleDropdown,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 10), // 좌우 외부 마진
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 8), // 내부 패딩
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                  color: const Color.fromARGB(255, 3, 3, 3), width: 1),
              borderRadius: BorderRadius.circular(12), // ✅ 둥근 테두리 추가
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: Colors.grey),
                  const SizedBox(width: 10),
                ],
                Container(
                  width: 80,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.mainText,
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
                  child: Text(
                    selectedItem ?? widget.subText,
                    style: TextStyle(
                      color: selectedItem != null
                          ? const Color(0xFF000000)
                          : const Color(0xFFC2C2C2),
                      fontSize: 15,
                      fontFamily: 'NotoSansKR',
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_drop_down, color: Color(0xFFC2C2C2)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 15), // ✅ 아래 간격 추가
      ],
    );
  }
}
