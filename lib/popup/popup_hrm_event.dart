import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class PopupHrmEvent extends StatefulWidget {
  final DateTime date;
  final int userId;
  final String corpId;

  const PopupHrmEvent({
    super.key,
    required this.date,
    required this.userId,
    required this.corpId,
  });

  @override
  State<PopupHrmEvent> createState() => _PopupHrmEventState();
}

class _PopupHrmEventState extends State<PopupHrmEvent>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;

  final TextEditingController _titleController = TextEditingController();
  bool _isAllDay = false;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  final List<String> _eventTypes = ['휴가', '일반', '휴직', '출근'];
  String _selectedType = '일반';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 300), vsync: this)..forward();
    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _submitEvent() async {
    final String dateStr = widget.date.toIso8601String().split("T")[0];
    final url = Uri.parse("http://43.203.226.194:3000/hrm/calendar/request");

    final body = {
      "userId": widget.userId,
      "companyId": widget.corpId,
      "eventType": _selectedType,
      "eventDate": dateStr,
      "title": _titleController.text,
      "isAllDay": _isAllDay,
      "startTime": _isAllDay ? null : "${_startTime?.hour.toString().padLeft(2, '0')}:${_startTime?.minute.toString().padLeft(2, '0')}",
      "endTime": _isAllDay ? null : "${_endTime?.hour.toString().padLeft(2, '0')}:${_endTime?.minute.toString().padLeft(2, '0')}",
    };

    try {
      final res = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      if (res.statusCode == 200) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("요청이 제출되었습니다.")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("요청 실패: ${res.statusCode}")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("오류 발생: $e")),
      );
    }
  }

  List<DropdownMenuItem<int>> _buildHourItems() =>
      List.generate(24, (i) => DropdownMenuItem(value: i, child: Text('$i시', style: const TextStyle(color: Colors.black))));

  List<DropdownMenuItem<int>> _buildMinuteItems() =>
      List.generate(6, (i) => DropdownMenuItem(value: i * 10, child: Text('${i * 10}분', style: const TextStyle(color: Colors.black))));

  @override
  Widget build(BuildContext context) {
    int? _startHour = _startTime?.hour;
    int? _startMinute = _startTime?.minute;
    int? _endHour = _endTime?.hour;
    int? _endMinute = _endTime?.minute;

    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Scaffold(
        backgroundColor: Colors.black54,
        body: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: MediaQuery.of(context).size.width * 0.85, // 좌우 여백 생기도록 조정
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(0),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.event, color: Color(0xFF7851A9), size: 24),
                        SizedBox(width: 8),
                        Text(
                          '이벤트 요청',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF7851A9),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: _selectedType,
                            dropdownColor: Colors.white,
                            style: const TextStyle(color: Colors.black),
                            items: _eventTypes.map((type) => DropdownMenuItem(
                              value: type,
                              child: Text(type, style: const TextStyle(color: Colors.black)),
                            )).toList(),
                            onChanged: (val) => setState(() => _selectedType = val!),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (_selectedType == '일반')
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: _titleController,
                              style: const TextStyle(color: Colors.black),
                              decoration: const InputDecoration(
                                labelText: '제목',
                                border: OutlineInputBorder(),
                                labelStyle: TextStyle(color: Colors.black),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 4), // ✅ 왼쪽으로 더 붙임
                          child: Transform.scale(
                            scale: 0.95,
                            child: Checkbox(
                              value: _isAllDay,
                              onChanged: (val) => setState(() => _isAllDay = val!),
                            ),
                          ),
                        ),
                        const Text("종일", style: TextStyle(color: Colors.black)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            dropdownColor: Colors.white,
                            hint: const Text('시작 시', style: TextStyle(color: Colors.black)),
                            value: _startHour,
                            items: _buildHourItems(),
                            onChanged: _isAllDay
                                ? null
                                : (val) => setState(() =>
                                    _startTime = TimeOfDay(hour: val!, minute: _startTime?.minute ?? 0)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            dropdownColor: Colors.white,
                            hint: const Text('시작 분', style: TextStyle(color: Colors.black)),
                            value: _startMinute,
                            items: _buildMinuteItems(),
                            onChanged: _isAllDay
                                ? null
                                : (val) => setState(() =>
                                    _startTime = TimeOfDay(hour: _startTime?.hour ?? 0, minute: val!)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text("~", style: TextStyle(color: Colors.black)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            dropdownColor: Colors.white,
                            hint: const Text('종료 시', style: TextStyle(color: Colors.black)),
                            value: _endHour,
                            items: _buildHourItems(),
                            onChanged: _isAllDay
                                ? null
                                : (val) => setState(() =>
                                    _endTime = TimeOfDay(hour: val!, minute: _endTime?.minute ?? 0)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            dropdownColor: Colors.white,
                            hint: const Text('종료 분', style: TextStyle(color: Colors.black)),
                            value: _endMinute,
                            items: _buildMinuteItems(),
                            onChanged: _isAllDay
                                ? null
                                : (val) => setState(() =>
                                    _endTime = TimeOfDay(hour: _endTime?.hour ?? 0, minute: val!)),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submitEvent,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff7851a9),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(0),
                          ),
                        ),
                        child: const Text(
                          '요청',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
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
    );
  }
}
