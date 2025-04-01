import 'package:flutter/material.dart';

class PopupAddEvent extends StatefulWidget {
  final DateTime date;
  final Function(String title, TimeOfDay? start, TimeOfDay? end, bool isAllDay) onSubmit;

  const PopupAddEvent({super.key, required this.date, required this.onSubmit});

  @override
  State<PopupAddEvent> createState() => _PopupAddEventState();
}

class _PopupAddEventState extends State<PopupAddEvent>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;

  final TextEditingController _titleController = TextEditingController();
  bool _isAllDay = false;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 300), vsync: this)..forward();
    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    _titleController.dispose();
    super.dispose();
  }

  List<DropdownMenuItem<int>> _buildHourItems() =>
      List.generate(24, (i) => DropdownMenuItem(value: i, child: Text('$i시')));

  List<DropdownMenuItem<int>> _buildMinuteItems() =>
      List.generate(7, (i) => DropdownMenuItem(value: i * 10, child: Text('${i * 10}분')));

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    int? _startHour = _startTime?.hour;
    int? _startMinute = _startTime?.minute;
    int? _endHour = _endTime?.hour;
    int? _endMinute = _endTime?.minute;

    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Scaffold(
        backgroundColor: Colors.black54,
        body: GestureDetector(
          onTap: () {},
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: _offsetAnimation,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: screenWidth,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(25),
                      topRight: Radius.circular(25),
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.event, color: Color(0xFF7851A9), size: 24),
                          SizedBox(width: 8),
                          Text(
                            '이벤트 추가',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF7851A9)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: '이벤트 제목',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      Row(
                        children: [
                          Checkbox(
                            value: _isAllDay,
                            onChanged: (val) => setState(() => _isAllDay = val!),
                          ),
                          const Text("종일", style: TextStyle(color: Colors.black))
                        ],
                      ),
                      if (!_isAllDay) ...[
                        const Text("시간 선택", style: TextStyle(color: Colors.black)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DropdownButton<int>(
                              value: _startHour,
                              hint: const Text('시작 시'),
                              items: _buildHourItems(),
                              onChanged: (val) => setState(() => _startTime = TimeOfDay(hour: val!, minute: _startTime?.minute ?? 0)),
                            ),
                            DropdownButton<int>(
                              value: _startMinute,
                              hint: const Text('시작 분'),
                              items: _buildMinuteItems(),
                              onChanged: (val) => setState(() => _startTime = TimeOfDay(hour: _startTime?.hour ?? 0, minute: val!)),
                            ),
                            const Text("~", style: TextStyle(color: Colors.black)),
                            DropdownButton<int>(
                              value: _endHour,
                              hint: const Text('종료 시'),
                              items: _buildHourItems(),
                              onChanged: (val) => setState(() => _endTime = TimeOfDay(hour: val!, minute: _endTime?.minute ?? 0)),
                            ),
                            DropdownButton<int>(
                              value: _endMinute,
                              hint: const Text('종료 분'),
                              items: _buildMinuteItems(),
                              onChanged: (val) => setState(() => _endTime = TimeOfDay(hour: _endTime?.hour ?? 0, minute: val!)),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            widget.onSubmit(
                              _titleController.text,
                              _isAllDay ? null : _startTime,
                              _isAllDay ? null : _endTime,
                              _isAllDay,
                            );
                              Navigator.pop(context); // ✅ rootNavigator 제거
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff7851a9),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            '등록',
                            style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                      )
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