import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class PopupEventRequest extends StatefulWidget {
  final String corpId;
  const PopupEventRequest({super.key, required this.corpId});

  @override
  State<PopupEventRequest> createState() => _PopupEventRequestState();
}

class _PopupEventRequestState extends State<PopupEventRequest>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;

  List<Map<String, dynamic>> _requests = [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        duration: const Duration(milliseconds: 300), vsync: this)
      ..forward();
    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _loadRequests();
  }

  Future<void> _loadRequests() async {
    final res = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/hrm/calendar/requests?corpId=${widget.corpId}'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      setState(() {
        _requests = List<Map<String, dynamic>>.from(data['requests'] ?? []);
      });
    }
  }

  Future<void> _approve(int requestId) async {
    final res = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/hrm/calendar/approve'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'requestId': requestId}),
    );
    if (res.statusCode == 200) {
      setState(() => _requests.removeWhere((e) => e['id'] == requestId));
    }
  }

  Future<void> _reject(int requestId) async {
    final res = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/hrm/calendar/reject'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'requestId': requestId}),
    );
    if (res.statusCode == 200) {
      setState(() => _requests.removeWhere((e) => e['id'] == requestId));
    }
  }

  String _getCategoryLabel(String type) {
    switch (type) {
      case '휴가':
        return '휴가 신청';
      case '휴직':
        return '휴직 신청';
      case '출근':
        return '출근 시간 조정';
      default:
        return '일반 스케쥴 요청';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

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
                          Icon(Icons.mail,
                              color: Color.fromARGB(255, 0, 0, 0), size: 24),
                          SizedBox(width: 8),
                          Text(
                            '요청된 일정',
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color.fromARGB(255, 0, 0, 0)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (_requests.isEmpty)
                        const Text("요청된 일정이 없습니다",
                            style: TextStyle(color: Colors.black))
                      else
                        ..._requests.map((e) => Container(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _getCategoryLabel(e['eventType']),
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${e['eventDate']} ${e['startTime'] ?? ''} ~ ${e['endTime'] ?? ''}',
                                          style: const TextStyle(
                                              color: Colors.black54),
                                        )
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        onPressed: () => _approve(e['id']),
                                        icon: const Icon(Icons.check,
                                            color: Colors.white),
                                        style: IconButton.styleFrom(
                                          backgroundColor: Colors.blue,
                                          shape: const CircleBorder(),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => _reject(e['id']),
                                        icon: const Icon(Icons.close,
                                            color: Colors.white),
                                        style: IconButton.styleFrom(
                                          backgroundColor: Colors.red,
                                          shape: const CircleBorder(),
                                        ),
                                      ),
                                    ],
                                  )
                                ],
                              ),
                            ))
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
