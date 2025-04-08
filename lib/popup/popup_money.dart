import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class PopupAddSalary extends StatefulWidget {
  final Map<String, dynamic> salaryInfo;

  const PopupAddSalary({super.key, required this.salaryInfo});

  @override
  State<PopupAddSalary> createState() => _PopupAddSalaryState();
}

class _PopupAddSalaryState extends State<PopupAddSalary>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;
  final NumberFormat _formatter = NumberFormat('#,###');
  Map<String, dynamic> currentSalary = {};
  int userId = 0;
  String userName = '';

  late DateTime selectedMonth;
  late DateTime now;

  @override
  void initState() {
    super.initState();
    now = DateTime.now();
    selectedMonth = DateTime(now.year, now.month - 1);

    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    )..forward();

    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    userId = (widget.salaryInfo['userId'] as int?) ?? 0; // ✅ null safe
    _fetchSalary();
  }


  Future<void> _fetchSalary() async {
    final year = selectedMonth.year;
    final monthStr = selectedMonth.month.toString().padLeft(2, '0');
    final monthParam = "$year-$monthStr";

    final url =
        "http://43.203.226.194:3000/hrm/salary-detail/$userId?month=$monthParam";
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          currentSalary = data['details'] ?? {};
        });
      } else {
        print("[ERROR] 조회 실패: ${res.statusCode}");
      }
    } catch (e) {
      print("[EXCEPTION] API 오류: $e");
    }
  }

  void _changeMonth(int offset) async {
    final newDate = DateTime(selectedMonth.year, selectedMonth.month + offset);
    final minDate = DateTime(now.year, now.month - 3);
    final maxDate = DateTime(now.year, now.month);

    if (!newDate.isBefore(minDate) && !newDate.isAfter(maxDate)) {
      setState(() {
        selectedMonth = newDate;
      });
      await _fetchSalary();
    }
  }

  Widget _buildDetailSection(String title, Map<String, dynamic>? items) {
    if (items == null || items.isEmpty) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F2F2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: items.entries.map((e) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        e.key,
                        style:
                            const TextStyle(fontSize: 15, color: Colors.black),
                      ),
                    ),
                    Text(
                      '${_formatter.format(e.value)}원',
                      style:
                          const TextStyle(fontSize: 15, color: Colors.black),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSingleRow(String title, dynamic value,
      {bool emphasize = false}) {
    if (value == null || (value is String && value.isEmpty))
      return const SizedBox();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: emphasize ? 19 : 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
          Text(
            "${_formatter.format(value)}원",
            style: TextStyle(
              fontSize: emphasize ? 19 : 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final year = selectedMonth.year;
    final month = selectedMonth.month;
    final screenWidth = MediaQuery.of(context).size.width;
    final Map<String, dynamic> details = currentSalary;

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
                      Row(
                        children: [
                           if ((widget.salaryInfo['hours'] ?? 0) == 0) ...[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.yellow.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                "📢 근무 기록이 없습니다.",
                                style: TextStyle(color: Colors.black87, fontSize: 14),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],

                          // 지급/공제 영역
                          if (details["지급"] is Map<String, dynamic>)
                            _buildDetailSection("지급 내역", details["지급"]),
                          IconButton(
                            icon: const Icon(Icons.chevron_left,
                                color: Colors.black),
                            onPressed: () => _changeMonth(-1),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                "$year년 ${month.toString().padLeft(2, '0')}월 임금정보 - ${widget.salaryInfo['userName'] ?? ''}",
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF7851A9),
                                ),
                              ),
                            ),
                          ),
                          Text(
                            userName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right,
                                color: Colors.black),
                            onPressed: () => _changeMonth(1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (details["지급"] is Map<String, dynamic>)
                        _buildDetailSection("지급 내역", details["지급"]),
                      if (details["공제"] is Map<String, dynamic>)
                        _buildDetailSection("공제 내역", details["공제"]),
                      _buildSingleRow("공제 총액", details["공제 총액"],
                          emphasize: true),
                      _buildSingleRow("실지급액", details["실지급액"],
                          emphasize: true),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff7851a9),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            '확인',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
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
