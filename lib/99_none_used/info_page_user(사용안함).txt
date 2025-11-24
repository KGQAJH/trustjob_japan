import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'components/top_navigation_bar_nomal_form.dart';

class InfoPageUser extends StatefulWidget {
  /// 화면에 표시할 userId, 그리고 현재 로그인한 회사의 corpId(또는 다른 ID)를 함께 받음
  final String userId;
  final String corpId;

  const InfoPageUser({
    Key? key,
    required this.userId,
    required this.corpId,
  }) : super(key: key);

  @override
  _InfoPageUserState createState() => _InfoPageUserState();
}

class _InfoPageUserState extends State<InfoPageUser> {
  bool isLoading = true;
  bool isLiked = false; // 찜 상태

  Map<String, dynamic> basicInfo = {};
  Map<String, dynamic> educationInfo = {};
  Map<String, dynamic> careerInfo = {};
  Map<String, dynamic> recruitmentInfo = {};
  Map<String, dynamic> keywordsInfo = {};

  /// SharedPreferences에서 로드한 corpId를 저장할 수도 있음
  String? _corpIdFromStorage;

  // 스크롤 관련
  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  void _handleScroll() {
    if (_scrollController.hasClients) {
      final bool scrolled = _scrollController.offset > 10;
      if (scrolled != _isScrolled) {
        setState(() {
          _isScrolled = scrolled;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    fetchUserData(widget.userId);

    _loadCorpId().then((_) {
      // corpId를 성공적으로 로드한 뒤에 찜 상태 확인
      checkFavoriteStatus();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// SharedPreferences에서 corpId 불러오기
  Future<void> _loadCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    String? savedCorpId = prefs.getString('corpId');

    // 원하시는 로직에 따라 어떤 값을 _corpIdFromStorage에 넣을 것인지 결정
    setState(() {
      // 1) widget.corpId가 비어있지 않다면, 그걸 우선 사용
      if (widget.corpId.isNotEmpty) {
        _corpIdFromStorage = widget.corpId;
      }
      // 2) widget.corpId가 비어있다면, SharedPreferences에 있던 걸 사용
      else if (savedCorpId != null && savedCorpId.isNotEmpty) {
        _corpIdFromStorage = savedCorpId;
      }
    });

    print("✅ 로드된 corpId: $_corpIdFromStorage");
    // 필요하다면 여기서 추가 fetch 등 수행
  }

  /// 유저 정보 로드
  Future<void> fetchUserData(String userId) async {
    final url = Uri.parse('https://api.itlab.io.kr/InquireUser/$userId');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final jsonResult = jsonDecode(response.body);
        if (jsonResult['success'] == true) {
          final data = jsonResult['data'];
          setState(() {
            basicInfo = data['users'] ?? {};
            educationInfo = data['user_education'] ?? {};
            careerInfo = data['user_career'] ?? {};
            recruitmentInfo = data['job_preferences'] ?? {};
            keywordsInfo = data['user_keywords'] ?? {};
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
          });
        }
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
    }
  }

  /// [찜 여부] 조회
  Future<void> checkFavoriteStatus() async {
    // 1) 최종 corpId 결정
    final corpId = _corpIdFromStorage?.isNotEmpty == true
        ? _corpIdFromStorage!
        : widget.corpId;

    // 2) 혹시라도 비어있다면 로그 찍고 return
    if (corpId.isEmpty) {
      print("[checkFavoriteStatus] corpId가 비어있습니다. → 바로 return");
      return;
    }

    // 3) 조회 대상 유저 ID
    final targetUserId = widget.userId;

    // 4) URL
    final url = Uri.parse(
      "https://api.itlab.io.kr/favorites_corp/corp?corp_id=$corpId",
    );
    print("[checkFavoriteStatus] 최종 조회 URL: $url");

    // 5) 요청
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final favorites = data['favorites_corp'] as List<dynamic>;

        bool exists = favorites.any((fav) {
          return fav['user_id'].toString() == targetUserId;
        });

        setState(() {
          isLiked = exists;
        });
        print("[checkFavoriteStatus] userId($targetUserId) → isLiked: $exists");
      } else {
        print("[checkFavoriteStatus] 서버 응답 오류: ${response.statusCode}");
      }
    } catch (e) {
      print("[checkFavoriteStatus] 예외 발생: $e");
    }
  }

  /// [찜하기] 등록/해제
  Future<void> toggleFavoriteStatus() async {
    // 1) 최종 corpId 결정
    final corpId = _corpIdFromStorage?.isNotEmpty == true
        ? _corpIdFromStorage!
        : widget.corpId;

    // 2) 유효성 체크
    if (corpId.isEmpty) {
      print("[toggleFavoriteStatus] corpId가 비어있습니다 → return");
      return;
    }

    final String targetUserId = widget.userId;

    // isLiked => DELETE, else => POST
    if (isLiked) {
      // DELETE
      final deleteUrl = Uri.parse('https://api.itlab.io.kr/favorites_corp');
      print(
          "[toggleFavoriteStatus] DELETE 요청, corp_id=$corpId, user_id=$targetUserId");

      final request = http.Request("DELETE", deleteUrl)
        ..headers["Content-Type"] = "application/json"
        ..body = jsonEncode({
          "corp_id": corpId,
          "user_id": targetUserId,
        });

      final response = await http.Client().send(request);
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        setState(() {
          isLiked = false;
        });
        print("[toggleFavoriteStatus] 찜 해제 완료");
      } else {
        print(
            "[toggleFavoriteStatus] 찜 해제 실패: ${response.statusCode}, body=$responseBody");
      }
    } else {
      // POST
      final postUrl = Uri.parse('https://api.itlab.io.kr/favorites_corp');
      print(
          "[toggleFavoriteStatus] POST 요청, corp_id=$corpId, user_id=$targetUserId");

      final response = await http.post(
        postUrl,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "corp_id": corpId,
          "user_id": targetUserId,
        }),
      );

      if (response.statusCode == 200) {
        setState(() {
          isLiked = true;
        });
        print("[toggleFavoriteStatus] 찜 등록 완료");
      } else {
        print("[toggleFavoriteStatus] 찜 등록 실패: ${response.statusCode}");
      }
    }
  }

  //------------------------------------------------------------------------------
  // 아래부턴 UI Helper 함수들
  //------------------------------------------------------------------------------

  /// 리스트 or JSON배열 → 콤마로 join
  String _convertToDisplayString(dynamic value) {
    if (value == null) return '';
    if (value is List) {
      return value.join(", ");
    }
    if (value is String) {
      // '["알바","인턴"]' 형태인지
      if (value.trim().startsWith('[') && value.trim().endsWith(']')) {
        try {
          final parsed = jsonDecode(value);
          if (parsed is List) {
            return parsed.join(", ");
          }
        } catch (e) {
          // 파싱 실패 → 원본 그대로
        }
      }
      return value;
    }
    return '';
  }

  /// 전화번호 포맷
  String _formatPhoneNumber(dynamic phoneValue) {
    if (phoneValue == null) return '';
    String phone = phoneValue.toString().replaceAll(RegExp(r'\D'), '');

    if (phone.length == 11) {
      return '${phone.substring(0, 3)}-${phone.substring(3, 7)}-${phone.substring(7, 11)}';
    } else if (phone.length == 10) {
      return '${phone.substring(0, 3)}-${phone.substring(3, 6)}-${phone.substring(6, 10)}';
    }
    return phoneValue.toString();
  }

  /// 날짜 포맷
  String _formatDateString(dynamic dateValue) {
    if (dateValue == null) return '';
    if (dateValue is! String) return dateValue.toString();

    final raw = dateValue.trim();
    try {
      final parsedDate = DateTime.parse(raw);
      final year = parsedDate.year.toString().padLeft(4, '0');
      final month = parsedDate.month.toString().padLeft(2, '0');
      final day = parsedDate.day.toString().padLeft(2, '0');
      return '$year-$month-$day';
    } catch (e) {
      if (raw.contains('T')) {
        return raw.split('T')[0];
      }
      return raw;
    }
  }

  //------------------------------------------------------------------------------
  // build
  //------------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding + 40.h; // dynamicTopPadding + title area

    if (isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 스크롤 컨텐츠
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: Column(
                      children: [
                        const SizedBox(height: 30),
                        _buildUserImage(context),
                        const SizedBox(height: 20),
                        _buildUserDetails(context),
                        SizedBox(height: screenHeight * 0.05),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 그라데이션 오버레이 (스크롤 시에만 표시)
          if (_isScrolled)
            Positioned(
              top: navHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFEAB349).withOpacity(0.15),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 네비게이션 바 (최상단에 덮어씌우기)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalForm(
              title: "내 정보",
            ),
          ),
        ],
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
              "${basicInfo['name'] ?? ''}",
              style: const TextStyle(color: Colors.white, fontSize: 20),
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
            title: "기본 정보",
            editRoute: '/account',
            children: [
              _buildDetailRow(
                Icons.cake,
                "생년월일",
                _formatDateString(basicInfo['birthdate']),
              ),
              _buildDivider(),
              _buildDetailRow(
                Icons.phone,
                "전화번호",
                _formatPhoneNumber(basicInfo['phone']),
              ),
              _buildDivider(),
              _buildDetailRow(
                Icons.location_on,
                "주소",
                _convertToDisplayString(basicInfo['address']),
              ),
            ],
          ),
          const SizedBox(height: 30),

          // [학력]
          _buildInfoSection(
            context,
            title: "학력",
            editRoute: '/career_user_input_1',
            children: [
              _buildDetailRow(Icons.school, "최종 학력",
                  _convertToDisplayString(educationInfo['level'])),
              _buildDivider(),
              _buildDetailRow(Icons.event, "상태",
                  _convertToDisplayString(educationInfo['state'])),
              _buildDivider(),
              _buildDetailRow(Icons.account_balance, "학교명",
                  _convertToDisplayString(educationInfo['school_name'])),
              _buildDivider(),
              _buildDetailRow(Icons.date_range, "기간",
                  _convertToDisplayString(educationInfo['duration'])),
            ],
          ),
          const SizedBox(height: 30),

          // [경력]
          _buildInfoSection(
            context,
            title: "경력",
            editRoute: '/career_user_input_2',
            children: [
              _buildDetailRow(Icons.work, "회사명",
                  _convertToDisplayString(careerInfo['company'])),
              _buildDivider(),
              _buildDetailRow(Icons.flag, "상태",
                  _convertToDisplayString(careerInfo['task'])),
              _buildDivider(),
              _buildDetailRow(Icons.access_time, "기간",
                  _convertToDisplayString(careerInfo['duration'])),
            ],
          ),
          const SizedBox(height: 30),

          // [채용 조건]
          _buildInfoSection(
            context,
            title: "채용 조건",
            editRoute: '/career_user_input_2',
            children: [
              _buildDetailRow(Icons.assignment, "채용 형태",
                  _convertToDisplayString(recruitmentInfo['work_types'])),
              _buildDivider(),
              _buildDetailRow(Icons.location_on, "근무지",
                  _convertToDisplayString(recruitmentInfo['locations'])),
              _buildDivider(),
              _buildDetailRow(Icons.work_outline, "직종",
                  _convertToDisplayString(recruitmentInfo['jobs'])),
              _buildDivider(),
              _buildDetailRow(
                Icons.timelapse,
                "최소 기간",
                recruitmentInfo['period'] != null
                    ? "${recruitmentInfo['period']}"
                    : "",
              ),
              _buildDivider(),
              _buildDetailRow(
                Icons.date_range,
                "출근 날짜",
                _convertToDisplayString(recruitmentInfo['date']),
              ),
              _buildDivider(),
              _buildDetailRow(
                Icons.monetization_on,
                "희망 연봉",
                (recruitmentInfo['desiredSalary'] != null)
                    ? "${recruitmentInfo['desiredSalary']}만원"
                    : "",
              ),
            ],
          ),
          const SizedBox(height: 30),

          // [키워드]
          _buildInfoSection(
            context,
            title: "키워드",
            editRoute: '/career_user_input_3',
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
          const SizedBox(height: 25),

          Center(
            child: SizedBox(
              height: 50,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: toggleFavoriteStatus,
                style: ElevatedButton.styleFrom(
                  // 버튼 배경색
                  backgroundColor:
                      isLiked ? Colors.red : const Color.fromARGB(255, 0, 0, 0),
                  // 텍스트 색상
                  foregroundColor: Colors.white,
                ),
                child: Text(isLiked ? '찜 해제' : '찜하기'),
              ),
            ),
          ),
          const SizedBox(height: 50),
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
                    )),
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, editRoute),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.edit,
                      color: Color.fromARGB(255, 0, 0, 0),
                      size: 18,
                    ),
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
                  )),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(fontSize: 16, color: Colors.black54)),
            ],
          ),
        ),
      ],
    );
  }
}


