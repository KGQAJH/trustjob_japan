import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CareerDurationPicker extends StatefulWidget {
  final ValueChanged<DateTimeRange?>? onDateRangeSelected;
  final IconData? icon; // ✅ 아이콘 파라미터 추가

  const CareerDurationPicker({
    Key? key,
    this.onDateRangeSelected,
    this.icon, // ✅ 선택적 아이콘
  }) : super(key: key);

  @override
  State<CareerDurationPicker> createState() => _CareerDurationPickerState();
}

class _CareerDurationPickerState extends State<CareerDurationPicker> {
  DateTime? _startDate; // 시작일
  DateTime? _endDate; // 종료일

  // 날짜 포맷
  String _formatDate(DateTime? date) {
    if (date == null) return "";
    return DateFormat('yyyy-MM-dd').format(date);
  }

  // 캘린더 다이얼로그 호출
  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light(), // 캘린더 테마 (라이트 모드)
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      if (widget.onDateRangeSelected != null) {
        widget.onDateRangeSelected!(picked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _selectDateRange(context),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10), // 좌우 외부 마진
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 8), // 내부 패딩
        decoration: BoxDecoration(
          color: Colors.white,
          border:
              Border.all(color: const Color.fromARGB(255, 3, 3, 3), width: 1),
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
              width: 80, // 메인 텍스트 고정 너비
              alignment: Alignment.centerLeft,
              child: const Text(
                "기간 선택", // 메인 텍스트
                style: TextStyle(
                  color: Color(0xFF9E9E9E),
                  fontSize: 15,
                  fontFamily: 'NotoSansKR',
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 16), // 메인 텍스트와 서브 텍스트 간격
            Expanded(
              child: Text(
                _startDate != null && _endDate != null
                    ? "${_formatDate(_startDate)} ~ ${_formatDate(_endDate)}"
                    : "기간을 선택하세요",
                style: TextStyle(
                  color: _startDate != null && _endDate != null
                      ? Colors.black // 값이 선택된 경우 검정색
                      : const Color(0xFFC2C2C2), // 값이 없는 경우 회색
                  fontSize: 15,
                  fontFamily: 'NotoSansKR',
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const Icon(Icons.calendar_today, color: Color(0xFFC2C2C2)),
          ],
        ),
      ),
    );
  }
}
