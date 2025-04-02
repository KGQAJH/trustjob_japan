import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'popup/popup_money.dart';
import 'popup/popup_hrm_input.dart';
import 'popup/popup_hrm_event.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'popup/popup_hrm_manager.dart'; // ✅ 추가
import 'package:http/http.dart' as http;
import 'dart:convert';




class AdminHrmPage extends StatefulWidget {
  final int initialTabIndex;
  const AdminHrmPage({super.key, this.initialTabIndex = 0});

  @override
  State<AdminHrmPage> createState() => _AdminHrmPageState();
}

class _AdminHrmPageState extends State<AdminHrmPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final String corpId;
  String corpUsername = ""; // 🔹 추가
  int _currentTabIndex = 1; // 기본값: 인력관리 탭
  List<Map<String, dynamic>> employeeList = [];
  List<bool> isExpanded = [];
  String corpName = "";
  DateTime focusedDay = DateTime.now();
  DateTime? selectedDay;
  bool _initialized = false;


  final String baseUrl = 'http://43.203.226.194:3000';
  Map<DateTime, List<String>> _events = {};
  List<Map<String, dynamic>> pendingRequests = [];


  void _openRequestPopup() {
    showDialog(
      context: context,
      builder: (_) => PopupManageRequests(requests: pendingRequests),
    );
  }



  List<String> _getEventsForDay(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    return _events[target] ?? [];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final args = ModalRoute.of(context)?.settings.arguments;
      print("🧾 전달받은 args: $args");

      if (args is Map && args.containsKey('corpId')) {
        corpId = "corp${args['corpId'].toString().padLeft(9, '0')}";
        print("✅ corpId 초기화 완료: $corpId");
      } else {
        print("⚠️ corpId 전달되지 않음");
      }
      _fetchCorpName();         // ✅ 회사명 가져오기
      _fetchEmployees();        // ✅ 직원 리스트 가져오기
      _fetchCalendarEvents();
      _fetchRequests();
      selectedDay = focusedDay;

      _initialized = true;
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTabIndex);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        _currentTabIndex = _tabController.index;
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchEmployees() async {
  try {
    print("📡 직원 정보 요청 시작 (corpId: $corpId)");
    final response = await http.get(
      Uri.parse('http://43.203.226.194:3000/hrm/employees/$corpId/list')
    );
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      if (json['success'] == true && json['employees'] != null) {
        setState(() {
          employeeList = List<Map<String, dynamic>>.from(json['employees']);
          isExpanded = List<bool>.filled(employeeList.length, false); // ⬅️ 여기 추가!
        });
      } else {
        print("직원 정보 호출 실패: 응답 구조 오류");
      }
    } else {
      print("직원 정보 호출 실패: ${response.statusCode}");
    }
  } catch (e) {
    print("직원 정보 불러오기 예외: $e");
  }
}




  Future<void> _fetchCalendarEvents() async {
    try {
      final now = DateTime.now();
      final month = "${now.year}-${now.month.toString().padLeft(2, '0')}";
      final res = await http.get(Uri.parse('$baseUrl/calendar?companyId=$corpId&month=$month'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List events = data['events'] ?? [];
        final Map<DateTime, List<String>> parsed = {};
        for (var ev in events) {
          final day = DateTime.parse(ev['date']);
          parsed.putIfAbsent(day, () => []).add(ev['title']);
        }
        setState(() => _events.clear());
        setState(() => _events.addAll(parsed));
      }
    } catch (e) {
      print("이벤트 불러오기 실패: $e");
    }
  }

  Future<void> _fetchRequests() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/requests?companyId=$corpId'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List reqs = data['requests'] ?? [];
        setState(() => pendingRequests = List<Map<String, dynamic>>.from(reqs));
      }
    } catch (e) {
      print("요청 불러오기 실패: $e");
    }
  }

  Future<void> _fetchCorpName() async {
  try {
    final res = await http.get(Uri.parse('$baseUrl/hrm/corp/$corpId/info'));
    print("🔍 회사 정보 응답 상태: ${res.statusCode}");
    print("📦 응답 내용: ${res.body}");

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      setState(() {
        corpName = data['corp']['name'] ?? '';
        corpUsername = data['corp']['username'] ?? '';
        print("✅ 회사명: $corpName, 아이디: $corpUsername");
      });
    } else {
      print("회사 정보 조회 실패: ${res.statusCode}");
    }
  } catch (e) {
    print("회사 정보 조회 예외: $e");
  }
}





  Future<void> _openSalaryPopup(int index) async {
    final salaryRaw = employeeList[index]['salary'];

    // 예외 방어 코드 추가
    if (salaryRaw == null || salaryRaw is! List || salaryRaw.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${employeeList[index]['userName'] ?? '이름 없음'}의 임금 정보가 없습니다.")),
      );
      return;
    }

    final Map<String, String> salaryInfo = Map<String, String>.from(salaryRaw.first);

    await showDialog(
      context: context,
      builder: (_) => PopupAddSalary(salaryInfo: salaryInfo),
    );

    if (!mounted) return;
}



  Future<void> _openWorkStatusPopup(int index) async {
    await showDialog(
      context: context,
      builder: (_) => PopupWorkStatus(
        initialWorkInfo: {
          'status': employeeList[index]['status'].toString(),
          'startDate': employeeList[index]['startDate'] ?? '2025.03.01',
          'endDate': employeeList[index]['endDate'] ?? '',
          'note': '',
        },
        onSubmit: (data) {
          setState(() {
            employeeList[index]['status'] = data['status'];
          });
        },
      ),
    );
  }

  String _buildEmploymentText(Map<String, dynamic> emp) {
    String status = emp['status'] ?? '';
    String start = emp['startDate'] ?? '25.03.31';
    String end = emp['endDate'] ?? '';
    switch (status) {
      case '재직':
        return "$start ~ 현재 재직 중";
      case '퇴직':
        return "$start 이후 리스트에서 삭제됩니다.";
      case '휴직':
        return "$start ~ $end";
      default:
        return '';
    }
  }

  String _buildSalaryText(Map<String, dynamic> emp) {
    final type = emp['salaryType'] ?? '';
    final salary = emp['salary']?.toString() ?? '';
    if (type == '시급') return "시급 $salary원";
    if (type == '월급') return "월급 $salary원";
    if (type == '연봉') return "연봉 $salary원";
    return '';
  }



    Future<void> _showAddEventPopup(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('event_popup_active', true); // ✅ 팝업 시작

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => PopupAddEvent(
      date: date,
      onSubmit: (title, start, end, isAllDay) {
        // ✅ 팝업 내부에서 pop하지 않고, 외부에서 처리
        Navigator.of(context).pop({
          'title': title,
          'start': start,
          'end': end,
          'isAllDay': isAllDay,
        });
      },
    ),
  );

    await prefs.setBool('event_popup_active', false); // ✅ 팝업 종료

    if (result != null && result['title']?.isNotEmpty == true) {
      setState(() {
        final target = DateTime(date.year, date.month, date.day);
        final eventText = _buildEventText(result);
        if (_events.containsKey(target)) {
          _events[target]!.add(eventText);
        } else {
          _events[target] = [eventText];
        }
      });
    }
  }

// ✅ 클래스 내부에 따로 정의
String _buildEventText(Map<String, dynamic> data) {
  if (data['isAllDay'] == true) return data['title'];

  final start = data['start'] as TimeOfDay?;
  final end = data['end'] as TimeOfDay?;

  if (start == null || end == null) return data['title'];

  return '${data['title']} (${start.format(context)}~${end.format(context)})';
}




  String _buildMonthlySalaryText(Map<String, dynamic> emp) {
    final type = emp['salaryType'] ?? '';
    final salaryStr = emp['salary']?.toString() ?? '0';
    final bonusStr = emp['bonus']?.toString() ?? '0';

    int salary = int.tryParse(salaryStr) ?? 0;
    int bonus = int.tryParse(bonusStr) ?? 0;

    int total = 0;
    if (type == '시급') {
      total = salary * 160 + bonus;
    } else if (type == '월급') {
      total = salary + bonus;
    } else if (type == '연봉') {
      total = (salary ~/ 12) + bonus;
    }

    return "총 급여 ${_formatKoreanMoney(total)}원";
  }


  String _formatKoreanMoney(int value) {
    int man = (value % 100000000) ~/ 10000;
    int baek = value ~/ 100000000;
    return '${baek > 0 ? '$baek백 ' : ''}${man > 0 ? '$man만 ' : ''}${value % 10000}';
  }

  @override
  Widget build(BuildContext context) {
    _tabController.index = _currentTabIndex;

    return Scaffold(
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
                const Center(child: Text("업체 정보 탭입니다.")),
                _buildHrmTabContent(),
              ],
            ),
          ),
        ],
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
          corpUsername.isEmpty
              ? "로딩 중..."
              : "$corpUsername (${employeeList.length}명)",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),

        const SizedBox(height: 0),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: employeeList.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final emp = employeeList[index];
            final statusColor = _getStatusColor(emp['status']);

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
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
                              emp['userName'] ?? '',
                              style: const TextStyle(
                                color: Colors.black,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _openWorkStatusPopup(index),
                            child: Container(
                              width: 28,
                              height: 28,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: const BoxDecoration(
                                color: Color(0xFF9B59B6),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Icon(Icons.settings, color: Colors.white, size: 16),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _openSalaryPopup(index),
                            child: Container(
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
                          ),
                          // 편지 아이콘
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: _openRequestPopup, // ✅ 팝업 호출
                            child: Stack(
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
                                    '2', // ✅ 요청 수
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          IconButton(
                            icon: Icon(
                              isExpanded[index] ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                              color: Colors.black,
                            ),
                            onPressed: () {
                              setState(() {
                                isExpanded[index] = !isExpanded[index];
                              });
                            },
                          )
                        ],
                      ),
                      if (isExpanded[index])
                      Container(
                        margin: const EdgeInsets.only(top: 10),
                        padding: const EdgeInsets.all(12),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F7F7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_buildEmploymentText(emp), style: const TextStyle(color: Colors.black)),
                            const SizedBox(height: 6),
                            Text(_buildSalaryText(emp), style: const TextStyle(color: Colors.black)),
                            const SizedBox(height: 6),
                            Text(_buildMonthlySalaryText(emp), style: const TextStyle(color: Colors.black)),
                            const SizedBox(height: 6),
                            Text("권한: ${emp['role'] ?? '일반'}", style: const TextStyle(color: Colors.black)),
                          ],
                        ),
                      )
                    ],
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
          eventLoader: (day) {
            final target = DateTime(day.year, day.month, day.day);
            return _events[target] ?? [];
          },
          onDaySelected: (selected, focused) async {
            setState(() {
              selectedDay = selected;
              focusedDay = focused;
            });

            // 이벤트 추가 팝업 열기
            await _showAddEventPopup(selected);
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
  }

class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
