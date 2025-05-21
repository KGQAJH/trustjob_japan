import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form_info.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'components/bottom_navigation_bar.dart';
import 'package:flutter_svg/flutter_svg.dart'; // ⬅️ 추가
import 'hrm_page.dart';
import 'account_edit.dart';
import 'user_career_input_all_edit.dart';

class UserProfile extends StatefulWidget {
  final String userId;

  const UserProfile({Key? key, required this.userId}) : super(key: key);

  @override
  _UserProfileState createState() => _UserProfileState();
}

class _UserProfileState extends State<UserProfile>
    with SingleTickerProviderStateMixin {
  bool isLoading = false; // 데이터 로딩 없음
  bool isPhotoUpdated = false;
  late TabController _tabController;
  bool isNavigatingToHrm = false;
  Map<String, dynamic> basicInfo = {};
  Map<String, dynamic> educationInfo = {};
  Map<String, dynamic> careerInfo = {};
  Map<String, dynamic> recruitmentInfo = {};
  Map<String, dynamic> keywordsInfo = {};
  Map<String, dynamic> badgeInfo = {};
  List<String> badgeAssets = []; // 이미지 경로 리스트
  List<String> _determineBadges(Map<String, dynamic> b) {
    final int cnt = (b['careerCount'] ?? 0) as int;
    List<dynamic> userFilesInfo = [];

    List<Map<String, dynamic>> taxFiles = [];
    List<Map<String, dynamic>> employmentFiles = [];
    List<Map<String, dynamic>> portfolioFiles = [];

    for (var file in userFilesInfo) {
      if (file['file_type'] == 'tax') taxFiles.add(file);
      if (file['file_type'] == 'employment') employmentFiles.add(file);
      if (file['file_type'] == 'portfolio') portfolioFiles.add(file);
    }

    // 경력 배지
    final careerBadge = [
      'assets/badges/newbi.svg', // 0
      'assets/badges/career1.svg', // 1
      'assets/badges/career2.svg', // 2
      'assets/badges/career3.svg', // 3+
    ][cnt.clamp(0, 3)];

    final List<String> result = [careerBadge];

    // 증빙 / 포트폴리오 (순서: 졸업증 → 자격증 → 포트폴리오)
    if (b['hasGrad'] == true) result.add('assets/badges/tax.svg');
    if (b['hasCert'] == true) result.add('assets/badges/employment.svg');
    if (b['hasPort'] == true) result.add('assets/badges/portfolio.svg');

    return result.take(8).toList(); // 안전 ‑ 최대 5개
  }

  /// SVG/PNG 구분 렌더
  Widget _buildBadge(String path) => path.toLowerCase().endsWith('.svg')
      ? SvgPicture.asset(path, width: 48)
      : Image.asset(path, width: 48);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchUserData(widget.userId);

    _tabController.addListener(() async {
      if (_tabController.index == 1 &&
          _tabController.indexIsChanging &&
          ModalRoute.of(context)?.isCurrent == true &&
          !isNavigatingToHrm) {
        isNavigatingToHrm = true;

        await Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => HrmPage(
              initialTabIndex: 1, // 인력관리 탭 기본
              key: const ValueKey("user_hrm"),
            ),
            settings: RouteSettings(
              name: '/user_hrm',
              arguments: {
                'userId': widget.userId, // ✅ 여기에서 전달
              },
            ),
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 200),
          ),
        );

        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _tabController.index = 0;
          }
          isNavigatingToHrm = false;
        });
      }
    });
  }

  Future<void> fetchUserData(String userId) async {
    final url = Uri.parse('http://43.203.226.194:3000/InquireUser/$userId');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final jsonResult = jsonDecode(response.body);
        if (jsonResult['success'] == true) {
          final data = jsonResult['data'];

          setState(() {
            setState(() {
              basicInfo = data['users'] ?? {};

              // 학력 → 배열 → 첫번째 데이터로
              var educationList = data['user_education'] ?? [];
              educationInfo = educationList.isNotEmpty ? educationList[0] : {};

              // 경력 → 배열 → 첫번째 데이터로
              var careerList = data['user_career'] ?? [];
              careerInfo = careerList.isNotEmpty ? careerList[0] : {};

              recruitmentInfo = data['job_preferences'] ?? {};
              keywordsInfo = data['user_keywords'] ?? {};

              if (keywordsInfo['job_experience'] is String) {
                keywordsInfo['job_experience'] =
                    jsonDecode(keywordsInfo['job_experience']);
              }
              if (keywordsInfo['mbti'] is String) {
                keywordsInfo['mbti'] = jsonDecode(keywordsInfo['mbti']);
              }
              if (keywordsInfo['appeal_status'] is String) {
                keywordsInfo['appeal_status'] =
                    jsonDecode(keywordsInfo['appeal_status']);
              }

              badgeInfo = data;
              badgeAssets = _determineBadges(badgeInfo);
              isLoading = false;
            });

            // 👉 루트에 이미 careerCount / hasGrad … 가 있으므로 그대로 전달
            badgeInfo = data; // ★ 변경
            badgeAssets = _determineBadges(badgeInfo);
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
    return Scaffold(
        bottomNavigationBar: BottomNavigationBarWidget(
          selectedMenu: '내 정보',
        ),
        backgroundColor: Colors.white,
        body: Column(children: [
          const FixedBar(),
          TopNavigationBarNomalFormInfo(
            title: "내 정보",
            currentUserType : 'user'
            ),
            
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.purple,
              tabs: const [
                Tab(text: "정보"),
                Tab(text: "일터"),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        child: Column(
                          children: [
                            _buildUserImage(context),
                            const SizedBox(height: 20),
                            _buildUserDetails(context),
                          ],
                        ),
                      ),
                const SizedBox.shrink(), // 두 번째 탭은 HRM으로 이동
              ],
            ),
          ),
        ]));
  }

  Widget _buildUserImage(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // **서버에서 받은 이미지 URL** (null or string)
    final userImageUrl = basicInfo['user_image'] ?? '';

    return Stack(
      children: [
        Container(
          width: screenWidth,
          height: screenHeight * 0.4,
          color: Colors.grey[300],
          child: (userImageUrl.isNotEmpty)
              ? Image.network(
                  userImageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.person,
                      size: screenWidth * 0.4,
                      color: Colors.grey,
                    );
                  },
                )
              : Icon(
                  Icons.person,
                  size: screenWidth * 0.4,
                  color: Colors.grey,
                ),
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
                  const Color(0xFF9B59B6).withOpacity(0.5),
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
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AccountScreen(
                    userId: widget.userId, // ✅ 유저 ID를 넘김
                    userData: {
                      'username': basicInfo['username'],
                      'password': basicInfo['password'],
                      'name': basicInfo['name'],
                      'birthdate': basicInfo['birthdate'],
                      'phone': basicInfo['phone'],
                      'address': basicInfo['address'],
                      'detailedAddress': basicInfo['detailedAddress'] ?? '',
                      'gender': basicInfo['gender'],
                      'nationality': basicInfo['nationality'],
                    }, // ✅ 유저 데이터 넘김
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  // 수정 후 돌아왔을 때 새로고침
                  fetchUserData(widget.userId); // ✅ userId 넘겨줘야 함
                }
              });
            },
            children: [
              _buildDetailRow(
                  Icons.cake, "이름", _formatDateString(basicInfo['name'])),
              _buildDivider(),
              _buildDetailRow(Icons.cake, "생년월일",
                  _formatDateString(basicInfo['birthdate'])),
              _buildDivider(),
              _buildDetailRow(
                  Icons.phone, "전화번호", _formatPhoneNumber(basicInfo['phone'])),
              _buildDivider(),
              _buildDetailRow(Icons.location_on, "주소",
                  _convertToDisplayString(basicInfo['address'])),
              _buildDivider(),
              _buildDetailRow(Icons.location_city_outlined, "상세 주소",
                  _convertToDisplayString(basicInfo['detailed_address'])),
            ],
          ),
// ───── Badge Row (기본 정보 하단) ─────
          if (badgeAssets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              // 가로 스크롤로 최대 5개까지 노출
              child: SizedBox(
                height: 52, // 배지(48) + 여유
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: badgeAssets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) => _buildBadge(badgeAssets[idx]),
                ),
              ),
            ),

          const SizedBox(height: 30),

          // [학력]
          _buildInfoSection(
            context,
            title: "학력",
            editRoute: '/career_user_input_1',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CombinedCareerPageedit(
                    userId: widget.userId, // ✅ userId 넘김
                    isEditMode: true, // ✅ 수정 모드로 진입
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId); // 수정 후 돌아오면 새로고침
                }
              });
            },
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
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CombinedCareerPageedit(
                    userId: widget.userId, // ✅ userId 넘김
                    isEditMode: true, // ✅ 수정 모드로 진입
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId); // 수정 후 돌아오면 새로고침
                }
              });
            },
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
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CombinedCareerPageedit(
                    userId: widget.userId, // ✅ userId 넘김
                    isEditMode: true, // ✅ 수정 모드로 진입
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId); // 수정 후 돌아오면 새로고침
                }
              });
            },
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
              _buildDetailRow(Icons.date_range, "출근 날짜",
                  _convertToDisplayString(recruitmentInfo['date'])),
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
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CombinedCareerPageedit(
                    userId: widget.userId, // ✅ userId 넘김
                    isEditMode: true, // ✅ 수정 모드로 진입
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId); // 수정 후 돌아오면 새로고침
                }
              });
            },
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
        ],
      ),
    );
  }

  Widget _buildInfoSection(BuildContext context,
      {required String title,
      required String editRoute,
      required List<Widget> children,
      VoidCallback? onEdit}) {
    // ✅ onEdit 파라미터 추가 (선택형)

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFF9B59B6), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 섹션 헤더
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: const BoxDecoration(
              color: Color(0xFF9B59B6),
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
                  onTap:
                      onEdit ?? () => Navigator.pushNamed(context, editRoute),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.edit,
                        color: Color(0xFF9B59B6), size: 18),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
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
      child: Divider(color: Color(0xFF9B59B6), thickness: 0.5),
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
          child: Icon(icon, color: Color(0xFF9B59B6), size: 22),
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

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
