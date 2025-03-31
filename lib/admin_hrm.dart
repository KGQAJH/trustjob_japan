import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'components/top_navigation_bar_nomal_form.dart';

class AdminHrmPage extends StatefulWidget {
  final int initialTabIndex;
  const AdminHrmPage({super.key, this.initialTabIndex = 0});

  @override
  State<AdminHrmPage> createState() => _AdminHrmPageState();
}

class _AdminHrmPageState extends State<AdminHrmPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> employeeList = [];
  String corpName = "";
  DateTime focusedDay = DateTime.now();
  DateTime? selectedDay;

  final Map<DateTime, List<String>> _events = {
    DateTime(2025, 3, 31): ['퍼블리싱QA1셀 주간회의', '아레스 이벤트/bm'],
    DateTime(2025, 3, 10): ['홍길동 휴가'],
  };

  List<String> _getEventsForDay(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    return _events[target] ?? [];
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTabIndex);
    _fetchEmployees();
    selectedDay = focusedDay;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _fetchEmployees() async {
    setState(() {
      corpName = "ABC 주식회사";
      employeeList = [
        {"id": 1, "name": "홍길동", "status": "재직"},
        {"id": 2, "name": "김철수", "status": "퇴직"},
        {"id": 3, "name": "이영희", "status": "휴직"},
      ];
    });
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "재직":
        return Colors.green;
      case "휴직":
        return Colors.orange;
      case "퇴직":
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getTooltipText(String status) {
    switch (status) {
      case "재직":
        return "25.03.13 ~ 재직 중";
      case "휴직":
        return "25.03.13 ~ 25.03.25 휴직";
      case "퇴직":
        return "퇴직 설정 이후 3일 이내 리스트에서 삭제됩니다.";
      default:
        return "";
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTabIndex,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            const FixedBar(),
            const TopNavigationBarNomalForm(title: "관리 페이지"),
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                labelColor: Colors.black,
                unselectedLabelColor: Colors.grey,
                indicatorColor: Colors.purple,
                onTap: (index) {
                  if (index == 0) {
                    Navigator.of(context).pop();
                  }
                },
                tabs: const [
                  Tab(text: "업체 정보"),
                  Tab(text: "인력 관리"),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  Center(child: Text("업체 정보 탭입니다.")),
                  _buildHrmTabContent(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHrmTabContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            corpName,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 20),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: employeeList.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final emp = employeeList[index];
              final statusColor = _getStatusColor(emp['status']);
              final tooltip = _getTooltipText(emp['status']);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.white,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            emp['status'],
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            emp['name'],
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        DropdownButton<String>(
                          value: emp['status'],
                          dropdownColor: Colors.white,
                          style: const TextStyle(color: Colors.black),
                          items: ["재직", "휴직", "퇴직"]
                              .map((e) => DropdownMenuItem(
                                    value: e,
                                    child: Center(child: Text(e)),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              emp['status'] = val!;
                            });
                          },
                        ),
                        TextButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("${emp['name']}의 상태가 저장되었습니다.")),
                            );
                          },
                          icon: const Icon(Icons.check, size: 18, color: Colors.black),
                          label: const Text("수정", style: TextStyle(color: Colors.black)),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                            color: Color(0xFF9B59B6),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Text(
                              '\$',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Stack(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: Color(0xFF9B59B6),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Icon(Icons.mail, color: Colors.white, size: 16),
                              ),
                            ),
                            const Positioned(
                              right: 2,
                              top: 2,
                              child: Text(
                                '0',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ]
                    ),
                  ),
                  if (tooltip.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 4),
                      child: Text(
                        tooltip,
                        style: const TextStyle(fontSize: 13, color: Colors.black),
                      ),
                    ),
                ],
              );
            },
          ),
          const Divider(thickness: 1),
          const SizedBox(height: 20),
          TableCalendar(
            locale: 'ko_KR',
            firstDay: DateTime(2015),
            lastDay: DateTime(2030),
            focusedDay: focusedDay,
            selectedDayPredicate: (day) => isSameDay(selectedDay, day),
            calendarFormat: CalendarFormat.month,
            eventLoader: _getEventsForDay,
            onDaySelected: (selected, focused) {
              setState(() {
                selectedDay = selected;
                focusedDay = focused;
              });
            },
            onPageChanged: (focused) {
              focusedDay = focused;
            },
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(
                color: Colors.black,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              leftChevronIcon: Icon(Icons.chevron_left, color: Colors.black),
              rightChevronIcon: Icon(Icons.chevron_right, color: Colors.black),
            ),
            calendarStyle: CalendarStyle(
              defaultTextStyle: const TextStyle(color: Colors.black),
              weekendTextStyle: const TextStyle(color: Colors.black),
              outsideTextStyle: const TextStyle(color: Colors.black),
              todayDecoration: const BoxDecoration(
                color: Colors.black,
                shape: BoxShape.circle,
              ),
              selectedDecoration: const BoxDecoration(
                color: Color(0xFF7851A9),
                shape: BoxShape.circle,
              ),
              selectedTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              markerDecoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, date, events) {
                if (events.isNotEmpty) {
                  return Positioned(
                    bottom: 1,
                    child: Container(
                      width: 24,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }
                return null;
              },
            ),
          ),
          if (selectedDay != null)
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.only(top: 20),
                padding: const EdgeInsets.all(16),
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 6,
                      offset: Offset(0, -2),
                    )
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat.yMMMMd('ko_KR').format(selectedDay!),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._getEventsForDay(selectedDay!).map(
                      (event) => Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F6FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          event,
                          style: const TextStyle(color: Colors.black),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
