import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/popup/popup_money.dart';
import '../../components/popup/popup_hrm_input.dart';
import '../../components/popup/popup_hrm_event.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../components/popup/popup_hrm_manager.dart'; // ✅ 추가
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../components/popup/msgbox.dart';
import '../../main.dart';
import '../../my_profile/corp/profile_corp.dart';
import '../../my_profile/user/profile_user.dart';
import '../../components/popup/popup_hrm_event_request.dart'; // ✅ 요청 승인 팝업

class HrmPage extends StatefulWidget {
  final int initialTabIndex;
  const HrmPage({super.key, this.initialTabIndex = 0});

  @override
  State<HrmPage> createState() => _HrmPageState();
}

class _HrmPageState extends State<HrmPage>
    with SingleTickerProviderStateMixin, RouteAware {
  late TabController _tabController;
  late final String corpId;
  late String _backRoute; // 'user' 또는 'corp' 중 하나
  bool isAdminAccess = false;
  String? userId; // userId 기반 접근을 위한 필드
  late String userRole; // 권한 판단용 (일반, 매니저, 관리자)
  bool _initialized = false;
  int _currentTabIndex = 1; // 기본값: 인력관리 탭
  List<Map<String, dynamic>> employeeList = [];
  List<bool> isExpanded = [];
  String corpName = "";
  DateTime focusedDay = DateTime.now();
  DateTime? selectedDay;
  final ScrollController _scrollController = ScrollController(); // 클래스 상단에 추가
  Map<DateTime, List<Map<String, dynamic>>> _eventDetails = {};

  final String baseUrl = 'https://api.itlab.io.kr';
  Map<DateTime, List<String>> _events = {};
  List<Map<String, dynamic>> pendingRequests = [];

  void _openRequestPopup() {
    if (corpId.isEmpty) return;
    showDialog(
      context: context,
      builder: (_) => PopupManageRequests(requests: pendingRequests),
    );
  }

  List<Map<String, dynamic>> _getEventsForDay(DateTime day) {
    final normalized = DateTime(day.year, day.month, day.day);
    return _eventDetails[normalized] ?? [];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool('event_popup_active', false);
      print("✅ didChangeDependencies에서 popup_active false 초기화");
    });

    if (!_initialized) {
      routeObserver.subscribe(this, ModalRoute.of(context)!);
      final args = ModalRoute.of(context)?.settings.arguments as Map?;

      final passedUserId = args?['userId']?.toString();
      final passedCorpId = args?['corpId']?.toString();

      if (passedUserId != null && passedUserId.isNotEmpty) {
        userId = passedUserId;
        _backRoute = 'user';
        print("✅ 전달받은 userId: $userId");
        _loadUserInfoFromServer(userId!);
      } else if (passedCorpId != null && passedCorpId.isNotEmpty) {
        corpId = passedCorpId;
        userRole = '관리자'; // ✅ 업체 계정은 항상 관리자 권한
        _backRoute = 'corp';
        _initializeData();
      } else {
        print("❌ userId 또는 corpId 전달되지 않음");
        msgbox(
          context,
          "접근 오류",
          "userId 또는 corpId가 전달되지 않아 페이지를 표시할 수 없습니다.",
          true,
          () => Navigator.pop(context),
        );
      }

      _tabController.index = _currentTabIndex;
      selectedDay = focusedDay;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    // RouteAware 구독 해제
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    super.didPopNext();

    print(
        "🔁 [didPopNext] 돌아왔을 때 _tabController.index: ${_tabController.index}");
    print("🔁 [didPopNext] 현재 _currentTabIndex: $_currentTabIndex");

    // ✅ 뒤로 돌아왔을 때 탭 인덱스 초기화 및 데이터 재불러오기 보장
    if (_currentTabIndex == 1 && employeeList.isEmpty) {
      print("🔁 [didPopNext] employeeList 비어있음. 강제 재로딩 실행");
      _initializeData();
    }
  }

  @override
  void initState() {
    super.initState();

    _resetPopupImmediately(); // ✅ 아래 정의된 함수 호출

    _tabController = TabController(
        length: 2, vsync: this, initialIndex: widget.initialTabIndex);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        _currentTabIndex = _tabController.index;

        if (_tabController.index == 0) {
          if (_backRoute == 'corp') {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => CorpProfile(corpId: corpId)),
              (route) => false,
            );
          } else if (_backRoute == 'user') {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      UserProfile(userId: userId!, currentUserType: 'user')),
              (route) => false,
            );
          }
        }
      }
    });
  }

  void _resetPopupImmediately() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('event_popup_active', false);
    print("✅ initState에서 popup_active 즉시 초기화 완료");
  }

  Future<void> _loadUserInfoFromServer(String userId) async {
    final url = '$baseUrl/hrm/employees/user/$userId/profile'; // ✅ 수정
    print('📡 호출 URL: $url');

    try {
      final res = await http.get(Uri.parse(url));
      print('📡 응답 코드: ${res.statusCode}');

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        corpId = data['corpId']?.toString() ?? '';
        userRole = data['role']?.toString() ?? '일반';
        print("📡 서버에서 받아온 user 정보: $data");
        print("📡 corpId: $corpId | userRole: $userRole");
        _initializeData();
      } else {
        print("❌ 사용자 정보 조회 실패: ${res.statusCode}");
      }
    } catch (e) {
      print("❌ 사용자 정보 로딩 에러: $e");
    }
  }

  void _initializeData() {
    _fetchCorpName();
    _fetchEmployees();
    _fetchCalendarEvents();
    _fetchRequests();
  }

  Future<void> _fetchEmployees() async {
    try {
      print("📡 직원 정보 요청 시작 (corpId: $corpId)");
      print("📌 직원 데이터 로드 완료");
      print(
          "📌 첫 번째 직원 샘플: ${employeeList.isNotEmpty ? employeeList[0] : '없음'}");
      print("📌 현재 userId: $userId");
      final uri = corpId.isNotEmpty
          ? Uri.parse('$baseUrl/hrm/employees/$corpId/list')
          : Uri.parse('$baseUrl/hrm/employees/user/$userId/info');
      final response = await http.get(uri);
      final json = jsonDecode(response.body); // 🔹 먼저 디코딩

      if (corpId.isNotEmpty) {
        setState(() {
          employeeList = List<Map<String, dynamic>>.from(json['employees']);
          isExpanded = List<bool>.filled(employeeList.length, false);
        });
      } else {
        setState(() {
          employeeList = [Map<String, dynamic>.from(json['employee'])]; // 단일 유저
          isExpanded = [true]; // 항상 펼쳐진 상태
        });
      }

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true && json['employees'] != null) {
          setState(() {
            employeeList = List<Map<String, dynamic>>.from(json['employees']);
            isExpanded =
                List<bool>.filled(employeeList.length, false); // ⬅️ 여기 추가!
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
      final res = await http.get(
          Uri.parse('$baseUrl/hrm/calendar?companyId=$corpId&month=$month'));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List events = data['events'] ?? [];
        final Map<DateTime, List<String>> parsed = {};
        final Map<DateTime, List<Map<String, dynamic>>> detailMap = {};

        for (var ev in events) {
          final dayStr = ev['event_date'] ?? '2000-01-01';
          final day = DateTime.tryParse(dayStr)?.toLocal();
          if (day == null) continue;
          final normalized = DateTime(day.year, day.month, day.day);

          final title = ev['title']?.toString() ?? '(제목 없음)';
          final type = ev['event_type']?.toString() ?? '';
          final username = ev['username']?.toString() ?? '';

          detailMap.putIfAbsent(normalized, () => []);
          final alreadyExists =
              detailMap[normalized]!.any((e) => e['event_type'] == type);
          if (alreadyExists) continue;

          parsed.putIfAbsent(normalized, () => []).add(title);
          detailMap[normalized]!.add(ev);
        }

        setState(() {
          _events.clear();
          _events.addAll(parsed);

          _eventDetails.clear();
          _eventDetails.addAll(detailMap);
          print("✅ [이벤트 불러오기 완료]");
          _eventDetails.forEach((k, v) {
            print("📆 ${k.toIso8601String()} → ${v.length}건");
          });

          print("✅ [선택일: ${selectedDay?.toIso8601String()}]");
        });
      } else {
        print("❌ 캘린더 이벤트 요청 실패: ${res.statusCode}");
      }
    } catch (e) {
      print("❌ 이벤트 불러오기 예외: $e");
    }
  }

  List<Map<String, dynamic>> _getMyEventsForDay(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    final events = _eventDetails[target] ?? [];
    return events
        .where((e) => e['user_id']?.toString() == userId?.toString())
        .toList();
  }

  Future<void> _fetchCalendarEventsByMonth(DateTime targetMonth) async {
    try {
      final month =
          "${targetMonth.year}-${targetMonth.month.toString().padLeft(2, '0')}";
      final res = await http.get(
          Uri.parse('$baseUrl/hrm/calendar?companyId=$corpId&month=$month'));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List events = data['events'] ?? [];

        final Map<DateTime, List<String>> parsed = {};
        final Map<DateTime, List<Map<String, dynamic>>> parsedDetail =
            {}; // ✅ detail도 추가

        for (var ev in events) {
          final dayStr = ev['event_date'] ?? '2000-01-01';
          final day = DateTime.tryParse(dayStr)?.toLocal();
          if (day == null) continue;

          final normalized = DateTime(day.year, day.month, day.day);
          final title = ev['title']?.toString() ?? '(제목 없음)';

          parsed.putIfAbsent(normalized, () => []).add(title);
          parsedDetail.putIfAbsent(normalized, () => []).add(ev); // ✅ 이벤트 상세 저장
        }

        setState(() {
          _events.clear();
          _events.addAll(parsed);

          _eventDetails.clear(); // ✅ 꼭 지우고 덮어쓰기
          _eventDetails.addAll(parsedDetail);
        });
      } else {
        print("❌ 월별 이벤트 요청 실패: ${res.statusCode}");
      }
    } catch (e) {
      print("❌ 월별 이벤트 불러오기 예외: $e");
    }
  }

  Future<void> _fetchRequests() async {
    try {
      final res =
          await http.get(Uri.parse('$baseUrl/requests?companyId=$corpId'));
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
      if (corpId.isEmpty) return;

      final res = await http.get(Uri.parse('$baseUrl/hrm/corp/$corpId/info'));

      print("🔍 회사 정보 응답 상태: ${res.statusCode}");
      print("📦 응답 내용: ${res.body}");

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          corpName = data['corp']['business_name'] ?? '';
          print("✅ 회사명: $corpName");
        });
      } else {
        print("회사 정보 조회 실패: ${res.statusCode}");
      }
    } catch (e) {
      print("회사 정보 조회 예외: $e");
    }
  }

  void _openSalaryPopup(int userId, String userName) async {
    final now = DateTime.now();
    final prevMonth = now.month == 1
        ? DateTime(now.year - 1, 12)
        : DateTime(now.year, now.month - 1);
    final month =
        "${prevMonth.year}-${prevMonth.month.toString().padLeft(2, '0')}";

    final url =
        "https://api.itlab.io.kr/hrm/salary-detail/$userId?month=$month";
    print("[DEBUG] 급여 상세 요청 URL: $url");

    try {
      final response = await http.get(Uri.parse(url));

      print("[DEBUG] 응답 상태 코드: ${response.statusCode}");
      print("[DEBUG] 응답 바디: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        showDialog(
          context: context,
          builder: (_) => PopupAddSalary(
            salaryInfo: {
              ...data, // 기존 응답 정보 모두 포함
              'userName': userName, // ✅ 이름 추가
            },
          ),
        );
      } else {
        print("[ERROR] 급여 상세 정보 요청 실패: ${response.statusCode}");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("급여 정보를 불러올 수 없습니다.")),
        );
      }
    } catch (e) {
      print("[EXCEPTION] 급여 팝업 호출 오류: $e");
    }
  }

  Future<void> _saveWorkStatusToServer(
      int userId, String corpId, Map<String, dynamic> data) async {
    try {
      /// 1️⃣ 근무 상태 저장
      final statusRes = await http.post(
        Uri.parse("https://api.itlab.io.kr/hrm/status/$userId/status"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "companyId": corpId,
          "status": data['status'],
          "startDate": data['startDate'],
          "endDate": data['endDate'],
          "quitDate": "", // 선택사항
          "workStartTime": data['workStartTime'],
          "workEndTime": data['workEndTime'],
          "role": data['role'],
        }),
      );

      print("📡 상태 저장 응답: ${statusRes.statusCode} | ${statusRes.body}");

      /// 2️⃣ 임금 정보 저장
      final salaryRes = await http.post(
        Uri.parse("https://api.itlab.io.kr/hrm/salaries"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "userId": userId,
          "companyId": corpId,
          "type": data['salaryType'],
          "baseAmount": int.tryParse(data['salaryAmount'] ?? "0") ?? 0,
          "incentive": int.tryParse(data['bonus'] ?? "0") ?? 0,

          // ❷ extraItems 필드 추가
          "extraItems": [
            if ((data['extra1'] ?? "").toString().isNotEmpty)
              {"name": "고정연장근무수당", "amount": int.tryParse(data['extra1']) ?? 0},
            if ((data['extra2'] ?? "").toString().isNotEmpty)
              {"name": "식대", "amount": int.tryParse(data['extra2']) ?? 0},
          ],
        }),
      );

      print("📡 임금 저장 응답: ${salaryRes.statusCode} | ${salaryRes.body}");

      /// 3️⃣ 수당 정보 저장 (고정연장근무수당, 식대)
      final extraItems = [];

      if ((data['extra1'] ?? "").toString().isNotEmpty) {
        extraItems.add(
            {"name": "고정연장근무수당", "amount": int.tryParse(data['extra1']) ?? 0});
      }

      if ((data['extra2'] ?? "").toString().isNotEmpty) {
        extraItems
            .add({"name": "식대", "amount": int.tryParse(data['extra2']) ?? 0});
      }

      final allowanceRes = await http.post(
        Uri.parse("https://api.itlab.io.kr/hrm/salaries/allowances"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "userId": userId,
          "companyId": corpId,
          "items": extraItems,
        }),
      );

      print("📡 수당 저장 응답: ${allowanceRes.statusCode} | ${allowanceRes.body}");
    } catch (e) {
      print("❌ 저장 중 예외 발생: $e");
    }
  }

  Future<void> _openWorkStatusPopup(int index) async {
    final userId = employeeList[index]['id'] as int;
    if (corpId.isEmpty && userRole != '관리자') return; // 관리자만 접근 허용

    await showDialog(
      context: context,
      builder: (_) => PopupWorkStatus(
        initialWorkInfo: {
          'status': employeeList[index]['status']?.toString() ?? '재직',
          'startDate': employeeList[index]['startDate']?.toString() ?? '',
          'endDate': employeeList[index]['endDate']?.toString() ?? '',
          'salaryType': employeeList[index]['salaryType']?.toString() ?? '시급',
          'salaryAmount': employeeList[index]['salary']?.toString() ?? '0',
          'bonus': employeeList[index]['bonus']?.toString() ?? '',
          'extra1': employeeList[index]['fixedOvertime']?.toString() ?? '',
          'extra2': employeeList[index]['foodAllowance']?.toString() ?? '',
          'workStartTime': employeeList[index]['workStart']?.toString() ?? '',
          'workEndTime': employeeList[index]['workEnd']?.toString() ?? '',
          'role': employeeList[index]['role']?.toString() ?? '일반',
          'breakTime': employeeList[index]['breakMinutes']?.toString() ?? '0',
        },
        onSubmit: (data) async {
          await _saveWorkStatusToServer(userId, corpId, data); // ✅ 서버 저장
          await _fetchEmployees(); // ✅ 다시 데이터 로드
          setState(() {}); // ✅ UI 갱신
        },
      ),
    );
  }

  String _formatDateString(String iso) {
    if (iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso);
      // DateFormat 생성자 사용: 두 번째 인자는 로케일
      return DateFormat('yyyy년 M월 d일', 'ko_KR').format(dt);
    } catch (e) {
      // 파싱 실패 시 원본 반환
      return iso;
    }
  }

  String _buildEmploymentText(Map<String, dynamic> emp) {
    final status = emp['status'] as String? ?? '';
    final startIso = emp['startDate'] as String? ?? '';
    final quitIso = emp['quitDate'] as String? ?? '';
    final leaveStartIso = emp['leaveStart'] as String? ?? '';
    final leaveEndIso = emp['leaveEnd'] as String? ?? '';

    switch (status) {
      case '재직':
        final start = _formatDateString(startIso);
        return '$start ~ 현재 재직 중';

      case '휴직':
        final ls = _formatDateString(leaveStartIso);
        final le = _formatDateString(leaveEndIso);
        return '$ls ~ $le (휴직)';

      case '퇴사': // 혹은 '퇴사'인지 실제 status 값과 맞춰주세요
        final qt = _formatDateString(quitIso);
        return '$qt에 퇴사 예정';

      default:
        return '상태 정보 없음';
    }
  }

  String _buildSalaryText(Map<String, dynamic> emp) {
    final type = emp['salaryType'] ?? '';
    final salaryStr = emp['salary']?.toString() ?? '0';
    final salary = int.tryParse(salaryStr) ?? 0;
    final bonus = int.tryParse(emp['bonus']?.toString() ?? '0') ?? 0;
    final fixedOvertime =
        int.tryParse(emp['fixedOvertime']?.toString() ?? '0') ?? 0;
    final foodAllowance =
        int.tryParse(emp['foodAllowance']?.toString() ?? '0') ?? 0;

    if (type == '시급') {
      return "시급 ${_formatKoreanMoney(salary)}원"; // 시급 표시
    } else if (type == '일급') {
      return "일급 ${_formatKoreanMoney(salary)}원"; // 일급 표시
    } else if (type == '연봉') {
      // 연봉을 월급으로 환산 후 고정연장근무수당 + 식대 추가
      final monthlySalary = (salary ~/ 12) + fixedOvertime + foodAllowance;
      return "월급 ${_formatKoreanMoney(monthlySalary)}원 (공제 제외)"; // 연봉을 월급으로 표시
    }
    return '';
  }

  String _formatKoreanMoney(int value) {
    final formatter = NumberFormat('#,###'); // 천단위 쉼표 처리
    return formatter.format(value);
  }

  Future<void> _resetEventPopupFlag() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('event_popup_active', false);
    print("✅ 팝업 상태 초기화 완료");
  }

  Future<void> _showAddEventPopup(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();

    if (prefs.getBool('event_popup_active') ?? false) {
      print("⛔ 이벤트 팝업 중이므로 자동 이동 중지");
      return;
    }

    await prefs.setBool('event_popup_active', true);

    try {
      await showDialog(
        context: context,
        builder: (_) => PopupHrmEvent(
          date: date,
          userId: int.parse(userId!),
          corpId: corpId,
        ),
      );
    } finally {
      await prefs.setBool('event_popup_active', false); // ✅ 무조건 초기화
      print("✅ 팝업 상태 false로 초기화됨");
    }

    if (userRole == '관리자' || userRole == '매니저') {
      _fetchRequests();
    }
  }

  @override
  Widget build(BuildContext context) {
    print("✅ [build()] 현재 탭 index: ${_tabController.index}");
    print("✅ [build()] 현재 선택된 인덱스(_currentTabIndex): $_currentTabIndex");

    return WillPopScope(
      onWillPop: () async {
        if (_backRoute == 'corp') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (_) => CorpProfile(
                      corpId: corpId,
                    )),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    UserProfile(userId: userId!, currentUserType: 'user')),
          );
        }
        return false; // 👉 기본 pop 방지
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            TopNavigationBarNomalForm(
              title: "관리 페이지",
              onBack: () {
                if (_backRoute == 'corp') {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => CorpProfile(
                              corpId: corpId,
                            )),
                  );
                } else {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => UserProfile(
                            userId: userId!, currentUserType: 'user')),
                  );
                }
              },
            ),
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                labelColor: Colors.black,
                unselectedLabelColor: Colors.grey,
                indicatorColor: Colors.black,
                tabs: const [
                  Tab(text: "정보"),
                  Tab(text: "일터"),
                ],
              ),
            ),
            Expanded(
              child: Builder(
                builder: (_) {
                  print("🔁 TabBarView 재생성 시도");
                  return TabBarView(
                    key: ValueKey(_currentTabIndex),
                    controller: _tabController,
                    children: [
                      const Center(child: Text("업체 정보 탭입니다.")),
                      _buildHrmTabContent(),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckInButton() {
    final myData = employeeList.firstWhere(
      (emp) => emp['id']?.toString() == userId,
      orElse: () => {},
    );

    final String? start = myData['workStart']?.toString();
    final String? end = myData['workEnd']?.toString();
    final String name = myData['userName']?.toString() ?? '이름없음';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // ✅ 선택된 날짜가 오늘이 아니면 버튼 숨김
    if (selectedDay?.year != now.year ||
        selectedDay?.month != now.month ||
        selectedDay?.day != now.day) {
      return const SizedBox.shrink();
    }

    bool hasAlreadyCheckedIn =
        _getMyEventsForDay(today).any((e) => e['event_type'] == "출근");
    bool isWorkTimeMissing =
        (start == null || start.isEmpty || end == null || end.isEmpty);

    String buttonText = "출근 하기";
    if (isWorkTimeMissing)
      buttonText = "설정 필요";
    else if (hasAlreadyCheckedIn) buttonText = "출근 완료";

    bool isDisabled = isWorkTimeMissing || hasAlreadyCheckedIn;

    String _formatTime(String timeStr) {
      try {
        final t = TimeOfDay(
          hour: int.parse(timeStr.split(":")[0]),
          minute: int.parse(timeStr.split(":")[1]),
        );
        return "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";
      } catch (_) {
        return timeStr;
      }
    }

    final formattedStart = _formatTime(start ?? '');
    final formattedEnd = _formatTime(end ?? '');

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: isDisabled
            ? Colors.grey.shade300
            : const Color.fromARGB(255, 0, 0, 0),
        foregroundColor: isDisabled ? Colors.grey.shade600 : Colors.white,
        disabledBackgroundColor: Colors.grey.shade300,
        disabledForegroundColor: Colors.grey.shade600,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
      onPressed: isDisabled
          ? null
          : () async {
              if ((start == null || start.isEmpty) ||
                  (end == null || end.isEmpty)) {
                msgbox(context, "오류", "출근시간이 설정되지 않았습니다.", true, () {});
                return;
              }

              final title = "$name 출근 ($formattedStart ~ $formattedEnd)";
              setState(() {
                selectedDay = today;
                if (_events.containsKey(today)) {
                  _events[today]!.add(title);
                } else {
                  _events[today] = [title];
                }
              });

              await _saveCheckInEventToServer(
                title: title,
                startTime: start,
                endTime: end,
                username: name,
              );

              msgbox(
                context,
                "출근 완료",
                "출근이 등록되었습니다.",
                true,
                () {},
              );
            },
      child: Text(
        buttonText,
        style: const TextStyle(
            fontWeight: FontWeight.bold, fontFamily: 'NotoSansKR'),
      ),
    );
  }

  Future<void> _saveCheckInEventToServer({
    required String title,
    required String? startTime,
    required String? endTime,
    required String username,
  }) async {
    if (title.isEmpty ||
        startTime == null ||
        endTime == null ||
        startTime.isEmpty ||
        endTime.isEmpty) {
      print("❌ 출근 이벤트 저장 실패: 필수값 누락");
      return;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day)
        .toIso8601String()
        .split('T')
        .first;

    final url = "https://api.itlab.io.kr/hrm/calendar";

    final response = await http.post(
      Uri.parse(url),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "userId": userId,
        "companyId": corpId,
        "eventType": "출근",
        "eventDate": today,
        "title": "",
        "startTime": startTime,
        "endTime": endTime,
        "username": username,
      }),
    );

    print("📡 출근 이벤트 저장 응답: ${response.statusCode} | ${response.body}");

    // ✅ 저장 후 UI 동기화
    final nowDate = DateTime.now();
    final normalizedToday = DateTime(nowDate.year, nowDate.month, nowDate.day);

    await _fetchCalendarEvents(); // DB에서 다시 받아오기

    setState(() {
      selectedDay = normalizedToday;
      focusedDay = normalizedToday;
    });
  }

  void _editMyEvent(DateTime date, Map<String, dynamic> eventData) async {
    await showDialog(
      context: context,
      builder: (_) => PopupHrmEvent(
        date: date,
        userId: int.parse(userId!),
        corpId: corpId,
        initialEventData: {
          "event_type": eventData['event_type'],
          "start_time": eventData['start_time'],
          "end_time": eventData['end_time'],
          "title": eventData['title'],
        },
      ),
    );

    _fetchCalendarEventsByMonth(date); // 팝업 닫힌 후 이벤트 새로고침
  }

  Widget _buildHrmTabContent() {
    final normalizedSelectedDay =
        DateTime(selectedDay!.year, selectedDay!.month, selectedDay!.day);
    final events = _eventDetails[normalizedSelectedDay] ?? [];

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) => true,
      child: GestureDetector(
        onVerticalDragUpdate: (details) {
          _scrollController.jumpTo(
            _scrollController.offset - details.delta.dy,
          );
        },
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  corpName.isEmpty
                      ? "직원 정보가 없습니다."
                      : "$corpName (${employeeList.length}명)",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                if (userId != null && employeeList.isNotEmpty)
                  _buildCheckInButton(), // ⬅️ 출근 버튼 추가
              ],
            ),
            const SizedBox(height: 10),

            if (employeeList.isNotEmpty) const SizedBox(height: 10),

            ...List.generate(employeeList.length, (index) {
              final emp = employeeList[index];
              final bool isMyCard =
                  userId != null && userId == emp['id']?.toString();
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                emp['status'],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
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

                            // ⚙ 설정 아이콘 - 관리자 권한만
                            if (isAdminAccess || userRole == '관리자')
                              GestureDetector(
                                onTap: () => _openWorkStatusPopup(index),
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  margin: const EdgeInsets.only(right: 6),
                                  decoration: const BoxDecoration(
                                    color: Color.fromARGB(255, 0, 0, 0),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Center(
                                    child: Icon(Icons.settings,
                                        color: Colors.white, size: 16),
                                  ),
                                ),
                              ),

                            // 💰 급여 아이콘 - 자기 자신 or 관리자
                            if (isAdminAccess || userRole == '관리자' || isMyCard)
                              GestureDetector(
                                onTap: () {
                                  final idStr = emp["id"]?.toString() ?? '';
                                  final userIdParsed = int.tryParse(idStr);
                                  final userName = emp["userName"] ?? '';

                                  if (userIdParsed != null) {
                                    _openSalaryPopup(userIdParsed, userName);
                                  } else {
                                    print("[ERROR] 유효하지 않은 userId: $idStr");
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text("유효하지 않은 사용자 ID입니다.")),
                                    );
                                  }
                                },
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  decoration: const BoxDecoration(
                                    color: Color.fromARGB(255, 0, 0, 0),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Center(
                                    child: Text(
                                      '\$',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ),

                            const SizedBox(width: 6),

                            // 📩 요청 아이콘 - 매니저 or 관리자
                            if (isAdminAccess ||
                                userRole == '매니저' ||
                                userRole == '관리자')
                              GestureDetector(
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder: (_) =>
                                        PopupEventRequest(corpId: corpId),
                                  );
                                },
                                child: Stack(
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: const BoxDecoration(
                                        color: Color.fromARGB(255, 0, 0, 0),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Center(
                                        child: Icon(Icons.mail,
                                            color: Colors.white, size: 16),
                                      ),
                                    ),
                                    if (pendingRequests.isNotEmpty)
                                      const Positioned(
                                        right: 2,
                                        top: 2,
                                        child: Text(
                                          '!',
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
                            if (isAdminAccess ||
                                userRole == '관리자' ||
                                userRole == '매니저' ||
                                isMyCard)
                              IconButton(
                                icon: Icon(
                                  isExpanded[index]
                                      ? Icons.keyboard_arrow_up
                                      : Icons.keyboard_arrow_down,
                                  color: Colors.black,
                                ),
                                onPressed: () {
                                  if (isAdminAccess ||
                                      userRole == '관리자' ||
                                      userRole == '매니저' ||
                                      isMyCard) {
                                    setState(() {
                                      isExpanded[index] = !isExpanded[index];
                                    });
                                  }
                                },
                              ),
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
                                Text(_buildEmploymentText(emp),
                                    style: const TextStyle(
                                        color: Colors.black,
                                        fontFamily: 'NotoSansKR')),
                                const SizedBox(height: 6),
                                Text(_buildSalaryText(emp),
                                    style: const TextStyle(
                                        color: Colors.black,
                                        fontFamily: 'NotoSansKR')),
                                const SizedBox(height: 6),
                                Text("권한 : ${emp['role'] ?? '일반'}",
                                    style: const TextStyle(
                                        color: Colors.black,
                                        fontFamily: 'NotoSansKR')),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (index != employeeList.length - 1)
                    const SizedBox(height: 15),
                ],
              );
            }),
            const SizedBox(height: 10),
            const Divider(thickness: 1),
            const SizedBox(height: 20),
            AbsorbPointer(
              absorbing: false,
              child: TableCalendar(
                locale: 'ko_KR',
                firstDay: DateTime(2015),
                lastDay: DateTime(2030),
                focusedDay: focusedDay,
                selectedDayPredicate: (day) => isSameDay(selectedDay, day),
                calendarFormat: CalendarFormat.month,
                eventLoader: (day) {
                  final target = DateTime(day.year, day.month, day.day);
                  final events = _eventDetails[target] ?? [];
                  return events
                      .map((e) => e['title']?.toString() ?? '')
                      .toList();
                },
                onDaySelected: (selected, focused) async {
                  if (isSameDay(selectedDay, selected)) {
                    await _showAddEventPopup(selected);
                  } else {
                    setState(() {
                      selectedDay = selected;
                      focusedDay = focused;
                    });
                  }
                },
                onPageChanged: (focused) {
                  focusedDay = focused;
                  _fetchCalendarEventsByMonth(focused);

                  // ✅ 오늘 날짜와 다른 달로 넘어갔다면 selectedDay도 해당 달 첫날로 변경
                  final now = DateTime.now();
                  if (focused.year != now.year || focused.month != now.month) {
                    setState(() {
                      selectedDay = DateTime(
                          focused.year, focused.month, 1); // or null도 가능
                    });
                  }
                },
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(
                    color: Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  leftChevronIcon:
                      Icon(Icons.chevron_left, color: Colors.black),
                  rightChevronIcon:
                      Icon(Icons.chevron_right, color: Colors.black),
                ),
                daysOfWeekHeight: 36,
                daysOfWeekStyle: const DaysOfWeekStyle(
                  weekdayStyle:
                      TextStyle(color: Colors.black, fontFamily: 'NotoSansKR'),
                  weekendStyle:
                      TextStyle(color: Colors.red, fontFamily: 'NotoSansKR'),
                ),
                calendarStyle: CalendarStyle(
                  defaultTextStyle: const TextStyle(
                      color: Colors.black, fontFamily: 'NotoSansKR'),
                  weekendTextStyle: const TextStyle(
                      color: Colors.red, fontFamily: 'NotoSansKR'),
                  outsideTextStyle: const TextStyle(
                      color: Colors.black38, fontFamily: 'NotoSansKR'),
                  todayDecoration: const BoxDecoration(
                    color: Color.fromARGB(255, 0, 0, 0),
                    shape: BoxShape.circle,
                  ),
                  todayTextStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  selectedDecoration: BoxDecoration(
                    border: Border.all(
                        color: Color.fromARGB(255, 0, 0, 0), width: 2),
                    shape: BoxShape.circle,
                    color: Colors.transparent,
                  ),
                  selectedTextStyle: const TextStyle(
                    color: Color.fromARGB(255, 0, 0, 0),
                    fontWeight: FontWeight.bold,
                  ),
                  markerDecoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                calendarBuilders: CalendarBuilders(
                  markerBuilder: (context, date, events) {
                    if (events.isEmpty) return null;
                    final Set<String> types = {}; // ✅ 이 위치로 이동
                    final List<Color> colors = [];

                    for (var event in events) {
                      final title = event?.toString() ?? '';

                      if (title.contains("휴가") && !types.contains("휴가")) {
                        types.add("휴가");
                        colors.add(Colors.yellow.shade400);
                      } else if (title.contains("휴직") &&
                          !types.contains("휴직")) {
                        types.add("휴직");
                        colors.add(Colors.orange.shade400);
                      } else if (title.contains("일반") &&
                          !types.contains("일반")) {
                        types.add("일반");
                        colors.add(Colors.green.shade400); // 연한 초록
                      }
                    }

                    // 📌 기본값(기타)로 파란색 하나라도 표시하고 싶다면
                    if (colors.isEmpty) {
                      colors.add(Colors.blue); // 파란색 기본 유지
                    }

                    return Positioned(
                      bottom: 1,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: colors
                            .map((color) => Container(
                                  width: 6,
                                  height: 6,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 1),
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.rectangle,
                                  ),
                                ))
                            .toList(),
                      ),
                    );
                  },
                  dowBuilder: (context, day) {
                    final text = DateFormat.E('ko_KR').format(day);
                    final isWeekend = day.weekday == DateTime.saturday ||
                        day.weekday == DateTime.sunday;
                    return Column(
                      children: [
                        const SizedBox(height: 6),
                        Center(
                          child: Text(
                            text,
                            style: TextStyle(
                              color: isWeekend ? Colors.red : Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(height: 1, color: Colors.grey.shade300),
                      ],
                    );
                  },
                ),
              ),
            ),

            // ✅ 이벤트 리스트 UI 변경
            if (selectedDay != null)
              Container(
                margin: const EdgeInsets.only(top: 20),
                padding: const EdgeInsets.all(16),
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat.yMMMMd('ko_KR').format(selectedDay!),
                          style: const TextStyle(
                            fontSize: 14, // ✅ 날짜 크기 줄임
                            color: Colors.black,
                          ),
                        ),
                        Text(
                          "총 ${_getEventsForDay(selectedDay!).length}건", // ✅ 이벤트 수
                          style: const TextStyle(
                              fontSize: 14, color: Colors.black54),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...events.map((event) {
                      final isMine =
                          event['user_id']?.toString() == userId?.toString();
                      final title = event['title']?.toString() ?? '';
                      final type = event['event_type']?.toString() ?? '';
                      final start = (event['start_time'] ?? '')
                          .toString()
                          .padRight(5)
                          .substring(0, 5);
                      final end = (event['end_time'] ?? '')
                          .toString()
                          .padRight(5)
                          .substring(0, 5);
                      final username = event['username']?.toString() ?? '';
                      final isGeneral = type == '일반';
                      String displayText;
                      if (event['is_all_day'] == 1 && type == "휴가") {
                        displayText = "$username 전일 휴가";
                      } else if (type == "일반") {
                        displayText = "$username $title ($start ~ $end)";
                      } else {
                        displayText = "$username $type ($start ~ $end)";
                      }

                      Color bgColor = const Color(0xFFF2F6FF);
                      if (type == "휴가")
                        bgColor = Colors.yellow.shade300;
                      else if (type == "휴직")
                        bgColor = Colors.orange.shade300;
                      else if (type == "일반") bgColor = Colors.green.shade100;

                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(12),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(displayText,
                                  style: const TextStyle(
                                      color: Colors.black,
                                      fontFamily: 'NotoSansKR')),
                            ),
                            Container(
                              width: 40,
                              height: 20,
                              alignment: Alignment.center,
                              child: isMine
                                  ? IconButton(
                                      icon: const Icon(Icons.edit,
                                          size: 18, color: Colors.black),
                                      padding: EdgeInsets.zero, // 아이콘만 딱 보이게
                                      constraints: const BoxConstraints(),
                                      onPressed: () {
                                        _editMyEvent(selectedDay!, {
                                          "event_type": type,
                                          "start_time": event['start_time'],
                                          "end_time": event['end_time'],
                                          "title": event['title'],
                                        });
                                      },
                                    )
                                  : const SizedBox(
                                      width: 18, height: 18), // 아이콘 크기만큼 더미 공간
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
          ]),
        ),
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
