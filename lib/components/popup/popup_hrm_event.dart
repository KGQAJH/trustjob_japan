import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class PopupHrmEvent extends StatefulWidget {
  final DateTime date;
  final int userId;
  final String corpId;
  final Map<String, dynamic>? initialEventData;

  const PopupHrmEvent({
    super.key,
    required this.date,
    required this.userId,
    required this.corpId,
    this.initialEventData,
  });

  @override
  State<PopupHrmEvent> createState() => _PopupHrmEventState();
}

class _PopupHrmEventState extends State<PopupHrmEvent> {
  final TextEditingController _titleController = TextEditingController();

  final List<String> _eventTypes = ['휴가', '출근', '휴직', '일반'];
  String _selectedType = '휴가';

  final List<String> _settings = ['부분 지정', '하루 종일'];
  String _selectedSetting = '부분 지정';

  int _startHour = 9;
  int _startMinute = 0;
  String _startPeriod = '오전';

  int _endHour = 18;
  int _endMinute = 0;
  String _endPeriod = '오후';

  Future<void> _submitEvent() async {
    final dateStr = widget.date.toIso8601String().split("T")[0];
    final url = Uri.parse("${AppConfig.apiBaseUrl}/hrm/calendar/request");
    final startTime = _convertTo24Hour(_startHour, _startMinute, _startPeriod);
    final endTime = _convertTo24Hour(_endHour, _endMinute, _endPeriod);

    final body = {
      "userId": widget.userId,
      "companyId": widget.corpId,
      "eventType": _selectedType,
      "eventDate": dateStr,
      "title": _selectedType == '일반' ? _titleController.text : _selectedType,
      "isAllDay": _selectedSetting == '하루 종일',
      "startTime": _selectedSetting == '하루 종일' ? '00:00' : startTime,
      "endTime": _selectedSetting == '하루 종일' ? '23:59' : endTime,
    };

    try {
      final res = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      if (res.statusCode == 200) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("요청이 제출되었습니다.")));
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("요청 실패: ${res.statusCode}")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("오류 발생: $e")));
    }
  }

  @override
  void initState() {
    super.initState();
    _applyInitialEventData(); // ✏️ 수정 모드 초기화 실행
  }

  String _convertTo24Hour(int hour, int minute, String period) {
    int adjustedHour = period == '오후' ? (hour % 12) + 12 : hour % 12;
    final h = adjustedHour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _applyInitialEventData() {
    final ev = widget.initialEventData;
    if (ev == null) return;

    _selectedType = ev['event_type'] ?? '일반';

    if (_selectedType == '일반') {
      _titleController.text = ev['title'] ?? '';
    }

    final start = ev['start_time']?.toString();
    final end = ev['end_time']?.toString();

    if (start != null && end != null) {
      final startTime = TimeOfDay(
        hour: int.tryParse(start.split(":")[0]) ?? 0,
        minute: int.tryParse(start.split(":")[1]) ?? 0,
      );
      final endTime = TimeOfDay(
        hour: int.tryParse(end.split(":")[0]) ?? 0,
        minute: int.tryParse(end.split(":")[1]) ?? 0,
      );

      _startHour = startTime.hour % 12 == 0 ? 12 : startTime.hour % 12;
      _startMinute = startTime.minute;
      _startPeriod = startTime.hour < 12 ? '오전' : '오후';

      _endHour = endTime.hour % 12 == 0 ? 12 : endTime.hour % 12;
      _endMinute = endTime.minute;
      _endPeriod = endTime.hour < 12 ? '오전' : '오후';

      final startMinutes = startTime.hour * 60 + startTime.minute;
      final endMinutes = endTime.hour * 60 + endTime.minute;
      final duration = endMinutes - startMinutes;

      if (_selectedType == '출근') {
        _selectedSetting = '부분 지정';
      } else if (_selectedType == '휴가' || _selectedType == '휴직') {
        _selectedSetting = duration >= 720 ? '하루 종일' : '부분 지정';
      } else {
        _selectedSetting = duration >= 720 ? '하루 종일' : '부분 지정';
      }
    }
  }

  Widget _buildCategoryRow(String label, List<String> items,
      String selectedItem, void Function(String) onSelected) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 70,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.black)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items
                .map((item) => RawChip(
                      label: Text(item),
                      selected: selectedItem == item,
                      onSelected: (_) => setState(() => onSelected(item)),
                      selectedColor: Color.fromARGB(255, 0, 0, 0),
                      backgroundColor: Colors.grey[200],
                      showCheckmark: true,
                      checkmarkColor: Colors.white,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                      visualDensity:
                          const VisualDensity(horizontal: -4, vertical: 0),
                      side: BorderSide.none,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        color: selectedItem == item
                            ? Colors.white
                            : Colors.grey[800],
                        fontWeight: FontWeight.normal,
                      ),
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildWheelPicker(
      int count, int initialIndex, void Function(int) onSelected) {
    final controller = FixedExtentScrollController(initialItem: initialIndex);

    return Expanded(
      child: SizedBox(
        height: 120,
        child: Stack(
          children: [
            const Positioned(
              top: 40,
              left: 0,
              right: 0,
              height: 40,
              child: ColoredBox(color: Color(0xFFD9CFF0)),
            ),
            NotificationListener<ScrollNotification>(
              onNotification: (_) => true, // 방지용
              child: ListWheelScrollView.useDelegate(
                itemExtent: 40,
                perspective: 0.003,
                diameterRatio: 1.2,
                physics: const FixedExtentScrollPhysics(),
                controller: controller,
                onSelectedItemChanged: onSelected,
                childDelegate: ListWheelChildBuilderDelegate(
                  builder: (context, index) {
                    // 👇 컨트롤러 위치로 현재 선택값 판단
                    final isSelected = controller.selectedItem == index;
                    return Center(
                      child: Text(
                        '$index',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: isSelected ? Colors.black : Colors.grey,
                        ),
                      ),
                    );
                  },
                  childCount: count,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmPmPicker(String selected, void Function(String) onSelected) {
    final options = ['오전', '오후'];
    return Expanded(
      child: SizedBox(
        height: 120,
        child: Stack(
          children: [
            // ✅ 중앙 보라색 선택 줄 배경
            const Positioned(
              top: 40,
              left: 0,
              right: 0,
              height: 40,
              child: ColoredBox(color: Color(0xFFD9CFF0)),
            ),
            // ✅ Picker 내용
            ListWheelScrollView.useDelegate(
              itemExtent: 40,
              perspective: 0.003,
              diameterRatio: 1.2,
              physics: const FixedExtentScrollPhysics(),
              onSelectedItemChanged: (i) => onSelected(options[i]),
              controller: FixedExtentScrollController(
                  initialItem: options.indexOf(selected)),
              childDelegate: ListWheelChildBuilderDelegate(
                builder: (context, index) => Center(
                  child: Text(
                    options[index],
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: options[index] == selected
                          ? Colors.black
                          : Colors.grey,
                    ),
                  ),
                ),
                childCount: options.length,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeRow() {
    return SizedBox(
      height: 120,
      child: Row(
        children: [
          // 🟣 왼쪽 Picker 그룹
          Expanded(
            flex: 4,
            child: Stack(
              children: [
                const Positioned(
                  top: 40,
                  left: 0,
                  right: 0,
                  height: 40,
                  child: ColoredBox(color: Color(0xFFD9CFF0)),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildWheelPicker(
                        13,
                        _startHour % 12 == 0 ? 12 : _startHour % 12,
                        (val) =>
                            setState(() => _startHour = val == 0 ? 12 : val)),
                    const Text(':',
                        style: TextStyle(fontSize: 18, color: Colors.black)),
                    _buildWheelPicker(60, _startMinute,
                        (val) => setState(() => _startMinute = val)),
                    _buildAmPmPicker(_startPeriod,
                        (val) => setState(() => _startPeriod = val)),
                  ],
                ),
              ],
            ),
          ),

          // ⚪ 중간 구분자
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child:
                Text('~', style: TextStyle(fontSize: 16, color: Colors.black)),
          ),

          // 🟣 오른쪽 Picker 그룹
          Expanded(
            flex: 4,
            child: Stack(
              children: [
                const Positioned(
                  top: 40,
                  left: 0,
                  right: 0,
                  height: 40,
                  child: ColoredBox(color: Color(0xFFD9CFF0)),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildWheelPicker(
                        13,
                        _endHour % 12 == 0 ? 12 : _endHour % 12,
                        (val) =>
                            setState(() => _endHour = val == 0 ? 12 : val)),
                    const Text(':',
                        style: TextStyle(fontSize: 18, color: Colors.black)),
                    _buildWheelPicker(60, _endMinute,
                        (val) => setState(() => _endMinute = val)),
                    _buildAmPmPicker(
                        _endPeriod, (val) => setState(() => _endPeriod = val)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final String formattedDate = DateFormat('yyyy년 M월 d일').format(widget.date);

    return Scaffold(
        backgroundColor: Colors.black54,
        body: Center(
            child: Material(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: screenWidth * 0.85,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.event,
                            color: Color.fromARGB(255, 0, 0, 0), size: 24),
                        const SizedBox(width: 8),
                        Text('$formattedDate 이벤트 요청',
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color.fromARGB(255, 0, 0, 0))),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildCategoryRow('항목', _eventTypes, _selectedType,
                        (val) => _selectedType = val),
                    if (_selectedType == '일반')
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(
                                width: 70,
                                child: Text(
                                  '이벤트명',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Colors.black, // ✅ 폰트 색상을 검정색으로 고정
                                  ),
                                ),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _titleController,
                                  style: const TextStyle(
                                      color: Colors.black, fontSize: 14),
                                  decoration: const InputDecoration(
                                    hintText: '내용 입력',
                                    hintStyle: TextStyle(color: Colors.grey),
                                    border: InputBorder.none,
                                    isDense: true, // 높이 줄임
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    _buildCategoryRow('설정', _settings, _selectedSetting,
                        (val) => _selectedSetting = val),
                    if (_selectedSetting != '하루 종일') ...[
                      const SizedBox(height: 24),
                      const Text('시간 설정',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.black)),
                      const SizedBox(height: 12),
                      _buildTimeRow(),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Color.fromARGB(255, 0, 0, 0),
                              side: const BorderSide(
                                  color: Color.fromARGB(255, 0, 0, 0)),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.zero),
                            ),
                            child: const Text("취소"),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _submitEvent,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color.fromARGB(255, 0, 0, 0),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.zero),
                            ),
                            child: const Text("요청",
                                style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    )
                  ]),
            ),
          ),
        )));
  }
}
