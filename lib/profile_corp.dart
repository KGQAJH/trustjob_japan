import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form_info.dart';
import 'main.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'hrm_page.dart';
import 'components/bottom_navigation_bar_corp.dart';
import 'account_edit_corp.dart';
import 'corp_career_input_all_edit.dart';

class CorpProfile extends StatefulWidget {
  final String corpId; // 전달받은 userId

  const CorpProfile({Key? key, required this.corpId}) : super(key: key);

  @override
  _CorpProfileState createState() => _CorpProfileState();
}

class _CorpProfileState extends State<CorpProfile>
    with SingleTickerProviderStateMixin {
  bool isLoading = false; // 데이터 로딩 없음
  bool isPhotoUpdated = false;
  bool isNavigatingToHrm = false;
  bool alreadyPushed = false; // ✅ 추가: 최초 진입 시 중복 방지

  Map<String, dynamic> basicInfo = {};
  Map<String, dynamic> intro = {};
  Map<String, dynamic> recruitmentInfo = {};
  Map<String, dynamic> keywordsInfo = {};
  late TabController _tabController;

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> fetchCorpData(String corpId) async {
    final url = Uri.parse('http://43.203.226.194:3000/InquireCorp/$corpId');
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
        selectedMenu: '업체 정보',
      ),
      backgroundColor: Colors.white,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                const FixedBar(),
                TopNavigationBarNomalFormInfo(
                  title: "정보",
                  currentUserType : 'corp'
                  ),

                // ✅ 커스텀 TabBar 사용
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

                // ✅ 아래는 스크롤 가능한 콘텐츠
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // 업체 정보 뷰
                      SingleChildScrollView(
                        child: Column(
                          children: [
                            _buildUserImage(context),
                            const SizedBox(height: 20),
                            _buildUserDetails(context),
                            const SizedBox(height: 30),
                          ],
                        ),
                      ),

                      // 인력 관리 뷰: 빈 위젯, 탭 이동 시 push
                      const SizedBox.shrink(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  @override
  void initState() {
    super.initState();
    fetchCorpData(widget.corpId);
    _tabController = TabController(length: 2, vsync: this);

    _tabController.addListener(() async {
      if (_tabController.index == 1 &&
          _tabController.indexIsChanging &&
          ModalRoute.of(context)?.isCurrent == true && // 🔒 현재 페이지일 때만
          !isNavigatingToHrm) {
        await Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => HrmPage(initialTabIndex: 1),
            settings: RouteSettings(
              name: '/admin_hrm',
              arguments: {'corpId': widget.corpId},
            ),
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
            transitionDuration: const Duration(milliseconds: 200),
          ),
        );

        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {}
          isNavigatingToHrm = false;
        });
      }
    });
  }

  Widget _buildUserImage(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // **서버에서 받은 이미지 URL** (null or string)
    final corpImageUrl = basicInfo['corp_image'] ?? '';

    return Stack(
      children: [
        Container(
          width: screenWidth,
          height: screenHeight * 0.4,
          color: Colors.grey[300],
          child: (corpImageUrl.isNotEmpty)
              ? Image.network(
                  corpImageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.business,
                      size: screenWidth * 0.4,
                      color: Colors.grey,
                    );
                  },
                )
              : Icon(
                  Icons.business,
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
              "${basicInfo['corp_name'] ?? ''}",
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
            editRoute: '/account_edit_corp',
            children: [
              _buildDetailRow(Icons.business, "업체명",
                  _convertToDisplayString(basicInfo['business_name'])),
              _buildDivider(),
              _buildDetailRow(Icons.person_pin, "대표자 이름",
                  _convertToDisplayString(basicInfo['representative_name'])),
              _buildDivider(),
              _buildDetailRow(Icons.phone, "대표 전화번호",
                  _formatPhoneNumber(basicInfo['companyphonenumber'])),
              _buildDivider(),
              _buildDetailRow(Icons.location_city, "주소",
                  _convertToDisplayString(basicInfo['address'])),
              _buildDivider(),
              _buildDetailRow(Icons.location_city_outlined, "상세 주소",
                  _convertToDisplayString(basicInfo['detailed_address'])),
            ],
          ),
          const SizedBox(height: 30),

          // [학력]
          _buildInfoSection(
            context,
            title: "업체 소개",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CombinedCorpCareerPage(
                    corpId: widget.corpId,
                    isEditMode: true,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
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
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CombinedCorpCareerPage(
                    corpId: widget.corpId,
                    isEditMode: true,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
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
              _buildDetailRow(Icons.timelapse, "최소 기간",
                  _convertToDisplayString(recruitmentInfo['work_period'])),
              _buildDivider(),
              _buildDetailRow(Icons.date_range, "출근 날짜",
                  _convertToDisplayString(recruitmentInfo['work_date'])),
              _buildDivider(),
              _buildDetailRow(
                  Icons.monetization_on,
                  "희망 연봉",
                  (recruitmentInfo['work_pay'] != null)
                      ? "${recruitmentInfo['work_pay']}만원"
                      : ""),
            ],
          ),
          const SizedBox(height: 30),

          // [키워드]
          _buildInfoSection(
            context,
            title: "키워드",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CombinedCorpCareerPage(
                    corpId: widget.corpId,
                    isEditMode: true,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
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

  Widget _buildInfoSection(
    BuildContext context, {
    required String title,
    required String editRoute,
    required List<Widget> children,
    VoidCallback? onEdit, // ✅ 추가
  }) {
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
                  onTap: onEdit ??
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AccountEditCorpPage(
                              corpId: widget.corpId,
                              corpData: {
                                'username': basicInfo['username'],
                                'password': basicInfo['password'],
                                'business_name': basicInfo['business_name'],
                                'business_number': basicInfo['business_number'],
                                'companyphonenumber':
                                    basicInfo['companyphonenumber'],
                                'address': basicInfo['address'],
                                'detailed_address':
                                    basicInfo['detailed_address'] ?? '',
                                'representative_name':
                                    basicInfo['representative_name'],
                              },
                            ),
                          ),
                        ).then((needRefresh) {
                          if (needRefresh == true) {
                            fetchCorpData(widget.corpId);
                          }
                        });
                      },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.edit,
                        color: Color(0xFF9B59B6), size: 18),
                  ),
                )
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
