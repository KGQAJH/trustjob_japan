import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'main.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class InfoPageCorp extends StatefulWidget {
  final String corpId; // 전달받은 userId
  final String userId;

  const InfoPageCorp({
    Key? key,
    required this.userId,
    required this.corpId,
  }) : super(key: key);

  @override
  _InfoPageCorpState createState() => _InfoPageCorpState();
}

class _InfoPageCorpState extends State<InfoPageCorp> {
  bool isLoading = false; // 데이터 로딩 없음
  bool isHeartSelected = false;
  bool _isApplied = false;
  bool _isSubmitting = false;

  Map<String, dynamic> basicInfo = {};
  Map<String, dynamic> intro = {};
  Map<String, dynamic> recruitmentInfo = {};
  Map<String, dynamic> keywordsInfo = {};

  /// SharedPreferences에서 로드한 corpId를 저장할 수도 있음
  String? _userIdFromStorage;

  @override
  void initState() {
    super.initState();
    _loadUserId();
    fetchCorpData(widget.corpId).then((_) {
      checkFavoriteStatus(); // 🔥 userId 로드 후 호출
    });
  }

  /// SharedPreferences로부터 userId 로드 + 기업 데이터 조회
  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    String? savedUserId = prefs.getString('userId');

    setState(() {
      // 우선순위: widget → SharedPreferences
      _userIdFromStorage =
          widget.userId.isNotEmpty ? widget.userId : (savedUserId ?? '');
    });

    print("✅ 로드된 userId: $_userIdFromStorage");

    if (_userIdFromStorage == null || _userIdFromStorage!.isEmpty) {
      print("❌ userId 없음. 데이터 조회 불가");
      return;
    }

    // 기업 정보 조회 API
    final corpId = widget.corpId;
    final url = Uri.parse('http://15.165.253.125:3000/InquireCorp/$corpId');

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final jsonResult = jsonDecode(response.body);
        if (jsonResult['success'] == true) {
          final data = jsonResult['data'];
          setState(() {
            basicInfo = data['users'] ?? {};
            intro = data['corp_intro'] ?? {};
            recruitmentInfo = data['job_preferences'] ?? {};
            keywordsInfo = data['user_keywords'] ?? {};
            isLoading = false;
          });
        } else {
          setState(() => isLoading = false);
        }
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      print("❌ 기업 정보 조회 실패: $e");
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchCorpData(String corpId) async {
    final prefs = await SharedPreferences.getInstance();
    final savedUserId = prefs.getString('userId') ?? "";

    setState(() {
      // ✅ userId가 위젯에서 오면 우선 사용
      if (widget.userId.isNotEmpty) {
        _userIdFromStorage = widget.userId;
      } else if (savedUserId.isNotEmpty) {
        _userIdFromStorage = savedUserId;
      } else {
        _userIdFromStorage = ""; // fallback
      }
    });

    debugPrint("✅ 로드된 userId: $_userIdFromStorage");
  }

  Future<void> _applyToCompany() async {
    setState(() {
      _isSubmitting = true;
    });

    final corpId = widget.corpId;
    final userId = _userIdFromStorage;

    if (userId == null || userId.isEmpty) {
      debugPrint("❌ [지원 요청 실패] userId가 없습니다.");
      setState(() => _isSubmitting = false);
      return;
    }

    final url = Uri.parse('http://15.165.253.125:3000/user_apply/apply');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId, 'corp_id': corpId}),
      );

      debugPrint("📡 [지원하기] 요청됨: user_id=$userId, corp_id=$corpId");
      debugPrint("📥 [응답 상태코드]: ${response.statusCode}");
      debugPrint("📥 [응답 바디]: ${response.body}");

      if (response.statusCode == 200) {
        // ✅ 지원 성공 → 알람 전송 요청 추가
        final alarmUrl = Uri.parse("http://15.165.253.125:3000/alarm/notify");

        final alarmResp = await http.post(
          alarmUrl,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'user_id': userId, 'corp_id': corpId}),
        );

        if (alarmResp.statusCode == 200) {
          debugPrint("🔔 [알람 전송 성공]");
        } else {
          debugPrint("❗ [알람 전송 실패] 상태코드: ${alarmResp.statusCode}");
        }

        setState(() => _isApplied = true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("지원에 실패했습니다. 상태코드: ${response.statusCode}")),
        );
      }
    } catch (e) {
      debugPrint("❌ [지원 요청 실패]: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("지원 요청 중 오류가 발생했습니다.")),
      );
    }

    setState(() => _isSubmitting = false);
  }

  Future<void> checkFavoriteStatus() async {
    final userId = _userIdFromStorage ?? widget.userId;
    final corpId = widget.corpId;

    if (userId.isEmpty || corpId.isEmpty) {
      debugPrint("❌ user_id 또는 corp_id가 비어 있습니다.");
      return;
    }

    final url = Uri.parse(
        'http://15.165.253.125:3000/user_apply/check?user_id=$userId&corp_id=$corpId');

    try {
      final response = await http.get(url);
      debugPrint("📡 [지원 여부 확인] userId=$userId, corpId=$corpId");
      debugPrint("📥 [상태코드]: ${response.statusCode}");
      debugPrint("📥 [응답]: ${response.body}");

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['success'] == true && result['applied'] == true) {
          setState(() {
            _isApplied = true;
          });
        }
      }
    } catch (e) {
      debugPrint("❌ [지원 여부 확인 실패]: $e");
    }
  }

  /// 1) 값이 리스트인지 문자열인지 구분해서 문자열로 변환
  /// 2) 문자열이 JSON 배열 형태라면 파싱 후 .join(", ")
  String _convertToDisplayString(dynamic value) {
    if (value == null) return '';

    // 1) 만약 List라면 대괄호 없이 표시
    if (value is List) {
      return value.join(", ");
    }

    // 2) 문자열인 경우
    if (value is String) {
      // 혹시 문자열이 '["알바","인턴"]'처럼 JSON 배열 형태인지 확인
      if (value.trim().startsWith('[') && value.trim().endsWith(']')) {
        try {
          final parsed = jsonDecode(value);
          if (parsed is List) {
            // 정상적으로 파싱되면 .join(", ")
            return parsed.join(", ");
          }
        } catch (e) {
          // 파싱 실패 → 그냥 원본 문자열 반환
        }
      }
      // 그냥 일반 문자열이면 그대로 반환
      return value;
    }

    // 그 외 타입
    return '';
  }

  /// 전화번호 포맷팅: 010-####-####
  String _formatPhoneNumber(dynamic phoneValue) {
    if (phoneValue == null) return '';
    String phone = phoneValue.toString();

    // 숫자만 추출
    phone = phone.replaceAll(RegExp(r'\D'), '');
    // 예) 01032128229 → 010-3212-8229
    if (phone.length == 11) {
      return '${phone.substring(0, 3)}-${phone.substring(3, 7)}-${phone.substring(7, 11)}';
    } else if (phone.length == 10) {
      // 10자리 경우(예: 02x-xxx-xxxx)
      return '${phone.substring(0, 3)}-${phone.substring(3, 6)}-${phone.substring(6, 10)}';
    }
    // 그 외 → 원본 반환
    return phoneValue.toString();
  }

  /// 생년월일 포멧팅
  String _formatDateString(dynamic dateValue) {
    if (dateValue == null) return '';
    if (dateValue is! String) return dateValue.toString();

    final raw = dateValue.trim();
    // 파싱 시도
    try {
      final parsedDate = DateTime.parse(raw);
      // 연-월-일만 추출
      final year = parsedDate.year.toString().padLeft(4, '0');
      final month = parsedDate.month.toString().padLeft(2, '0');
      final day = parsedDate.day.toString().padLeft(2, '0');
      return '$year-$month-$day';
    } catch (e) {
      // 파싱 실패 → 그냥 앞부분만 잘라내기
      // 혹은 raw.split("T")[0] 같은 간단한 방법
      if (raw.contains('T')) {
        return raw.split('T')[0]; // "1989-08-20"
      }
      return raw; // 파싱 실패 시 원본
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  const FixedBar(),
                  const TopNavigationBarNomalForm(title: "업체 정보"),
                  _buildUserImage(context),
                  const SizedBox(height: 20),
                  _buildUserDetails(context),
                ],
              ),
            ),
    );
  }

  Widget _buildUserImage(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Stack(
      children: [
        Container(
          width: screenWidth,
          height: screenHeight * 0.4,
          color: Colors.grey[300],
          child:
              Icon(Icons.person, size: screenWidth * 0.4, color: Colors.grey),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            width: screenWidth,
            height: 120,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  const Color.fromARGB(255, 0, 0, 0).withOpacity(0.5),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: screenHeight * 0.02,
          left: screenWidth * 0.03,
          child: Container(
            color: Colors.black54,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Text(
              "${basicInfo['corp_name'] ?? ''}",
              style: const TextStyle(color: Colors.white, fontSize: 20, fontFamily: 'NotoSansKR'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUserDetails(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // [기본 정보]
          _buildInfoSection(
            context,
            title: "업체 정보",
            editRoute: '/career_corp_input_1',
            children: [
              _buildDetailRow(
                  Icons.cake, "업체명", _formatDateString(basicInfo['corp_name'])),
              _buildDivider(),
              _buildDetailRow(Icons.location_on, "주소",
                  _convertToDisplayString(basicInfo['corp_location'])),
            ],
          ),
          const SizedBox(height: 30),

          // [학력]
          _buildInfoSection(
            context,
            title: "업체 소개",
            editRoute: '/career_corp_input_2',
            children: [
              _buildDetailRow(Icons.school, "소개",
                  _convertToDisplayString(intro['corp_introduce'])),
              _buildDivider(),
              _buildDetailRow(Icons.event, "차별점",
                  _convertToDisplayString(intro['corp_different'])),
            ],
          ),
          const SizedBox(height: 30),

          // [채용 조건]
          _buildInfoSection(
            context,
            title: "채용 조건",
            editRoute: '/career_corp_input_3',
            children: [
              _buildDetailRow(
                  Icons.assignment,
                  "채용 형태",
                  _convertToDisplayString(
                      recruitmentInfo['selected_work_types'])),
              _buildDivider(),
              _buildDetailRow(
                  Icons.location_on,
                  "근무지",
                  _convertToDisplayString(
                      recruitmentInfo['selected_locations'])),
              _buildDivider(),
              _buildDetailRow(Icons.work_outline, "직종",
                  _convertToDisplayString(recruitmentInfo['selected_jobs'])),
              _buildDivider(),
              _buildDetailRow(
                Icons.timelapse,
                "최소 기간",
                recruitmentInfo['period'] != null
                    ? "${recruitmentInfo['work_period']}"
                    : "",
              ),
              _buildDivider(),
              _buildDetailRow(Icons.date_range, "출근 날짜",
                  _convertToDisplayString(recruitmentInfo['work_date'])),
              _buildDivider(),
              _buildDetailRow(
                Icons.monetization_on,
                "희망 연봉",
                (recruitmentInfo['work_pay'] != null)
                    ? "${recruitmentInfo['work_pay']}만원"
                    : "",
              ),
            ],
          ),
          const SizedBox(height: 30),

          // [키워드]
          _buildInfoSection(
            context,
            title: "키워드",
            editRoute: '/career_corp_input_3',
            children: [
              _buildDetailRow(Icons.code, "기술",
                  _convertToDisplayString(keywordsInfo['job_experience'])),
              _buildDivider(),
              _buildDetailRow(Icons.psychology, "MBTI",
                  _convertToDisplayString(keywordsInfo['mbti'])),
              _buildDivider(),
              _buildDetailRow(Icons.star, "강점",
                  _convertToDisplayString(keywordsInfo['appeal_status'])),
              _buildDivider(),
              _buildDetailRow(Icons.person_outline, "소개",
                  _convertToDisplayString(keywordsInfo['self_intro'])),
            ],
          ),
          const SizedBox(height: 50),
          // ✅ [지원하기] 버튼 추가
          SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isApplied || _isSubmitting ? null : _applyToCompany,
                style: ButtonStyle(
                  backgroundColor: MaterialStateProperty.resolveWith<Color>(
                    (Set<MaterialState> states) {
                      if (_isApplied) return Colors.red; // ✅ 지원완료 시 빨간 배경
                      if (states.contains(MaterialState.disabled))
                        return Colors.grey;
                      return Colors.black; // 기본 색상
                    },
                  ),
                  padding: MaterialStateProperty.all(
                    const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                child: Text(
                  _isApplied ? '지원완료' : '지원하기',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white, // ✅ 텍스트 흰색
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildInfoSection(BuildContext context,
      {required String title,
      required String editRoute,
      required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color.fromARGB(255, 0, 0, 0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 섹션 헤더
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: const BoxDecoration(
              color: Color.fromARGB(255, 0, 0, 0),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontFamily: 'NotoSansKR',
                    )),
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, editRoute),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.edit,
                        color: Color.fromARGB(255, 0, 0, 0), size: 18),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // 섹션 내용
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Divider(color: Color.fromARGB(255, 0, 0, 0), thickness: 0.5),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: Color(0xFFF5E1FF),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Color.fromARGB(255, 0, 0, 0), size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    fontFamily: 'NotoSansKR',
                  )),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(fontSize: 16, color: Colors.black54, fontFamily: 'NotoSansKR')),
            ],
          ),
        ),
      ],
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
