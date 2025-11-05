import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form_info.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'components/bottom_nv.dart';
import 'package:flutter_svg/flutter_svg.dart'; // ⬅️ 추가
import 'components/watermarked_image.dart';
import 'hrm_page.dart';
import 'user_profile_edit_page.dart';
import 'profile_edit_basic_info.dart';
import 'profile_edit_education.dart';
import 'profile_edit_career.dart';
import 'profile_edit_recruitment.dart';
import 'profile_edit_keywords.dart';
import 'user_career_input_3_edit.dart';
import 'user_career_input_2_edit.dart';
import 'user_career_input_1_2_edit.dart';
import 'user_career_input_1_edit.dart';
import 'user_career_input_3_2_edit.dart';
import 'user_career_input_add_edit.dart';
import 'user_career_input_recruitment_edit.dart';
import 'user_work_type_edit.dart';
import 'user_work_conditions_edit.dart';
import 'user_personal_characteristics_edit.dart';
import 'user_career_multiple_edit.dart';

class UserProfile extends StatefulWidget {
  final String userId;
  final String currentUserType; // ✅ 추가

  const UserProfile({
    Key? key,
    required this.userId,
    required this.currentUserType, // ✅ 추가
  }) : super(key: key);

  @override
  _UserProfileState createState() => _UserProfileState();
}

class _UserProfileState extends State<UserProfile>
    with SingleTickerProviderStateMixin {
  bool isLoading = false; // 데이터 로딩 없음
  bool isPhotoUpdated = false;
  late TabController _tabController;
  late String currentUserType;
  bool isNavigatingToHrm = false;
  Map<String, dynamic> basicInfo = {};
  Map<String, dynamic> educationInfo = {};
  Map<String, dynamic> careerInfo = {};
  List<dynamic> careerList = []; // 전체 경력 리스트
  Map<String, dynamic> recruitmentInfo = {};
  Map<String, dynamic> keywordsInfo = {};
  Map<String, dynamic> badgeInfo = {};
  Map<String, dynamic> personalInfo = {}; // 개인 특성 정보
  Map<String, dynamic> extendedIntroInfo = {}; // 확장 자기소개
  List<String> badgeAssets = []; // 이미지 경로 리스트
  List<String> _determineBadges(Map<String, dynamic> b) {
    final int cnt = (b['careerCount'] ?? 0) as int;
    // 🔄 서버에서 넘어온 user_files 전체
    List<dynamic> userFilesInfo = (b['user_files'] ?? []) as List<dynamic>;

    List<Map<String, dynamic>> taxFiles = [];
    List<Map<String, dynamic>> employmentFiles = [];
    List<Map<String, dynamic>> portfolioFiles = [];
    // ─── 이미지·숏폼 관련 파싱 ───
    final int imageCount =
        userFilesInfo.where((f) => f['file_type'] == 'image').length;
    final bool hasShortform = (b['has_shortform'] == true) || // 서버 플래그 우선
        userFilesInfo.any((f) => f['file_type'] == 'shortform');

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

    // 📷 업로드 이미지 갯수 배지 (0 = 없음)
    final photoBadge = [
      null, // 0장
      'assets/badges/photo1.svg', // 1장
      'assets/badges/photo2.svg', // 2장
      'assets/badges/photo3.svg', // 3장 이상
      'assets/badges/photo4.svg', // 3장 이상
      'assets/badges/photo5.svg', // 3장 이상
    ][imageCount.clamp(0, 3)];
    if (photoBadge != null) result.add(photoBadge);

    // 🎞 숏폼 등록 배지
    if (hasShortform) result.add('assets/badges/shortform.svg');

    // ─── 추가 정보 1 / 2 배지 ───
    final kw = (b['user_keywords'] ?? {}) as Map<String, dynamic>;
    final bool hasAddInfo1 = ['smoke', 'drunk', 'religion', 'specialty']
        .any((k) => kw[k] != null && kw[k].toString().isNotEmpty);
    final bool hasAddInfo2 = ['height', 'body', 'face']
        .any((k) => kw[k] != null && kw[k].toString().isNotEmpty);

    if (hasAddInfo1) result.add('assets/badges/addinfo1.svg');
    if (hasAddInfo2) result.add('assets/badges/addinfo2.svg');

    return result.take(8).toList(); // 안전 ‑ 최대 5개
  }

  /// SVG/PNG 구분 렌더
  Widget _buildBadge(String path) => path.toLowerCase().endsWith('.svg')
      ? SvgPicture.asset(path, width: 72)
      : Image.asset(path, width: 72);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchUserData(widget.userId);

    // ========== 사용 안함: 기존 HRM 연동 로직 ==========
    // _tabController.addListener(() {
    //   if (_tabController.index == 1 &&
    //       _tabController.indexIsChanging &&
    //       ModalRoute.of(context)?.isCurrent == true &&
    //       !isNavigatingToHrm) {
    //     isNavigatingToHrm = true;
    //
    //     await Navigator.of(context).push(
    //       PageRouteBuilder(
    //         pageBuilder: (_, __, ___) => HrmPage(
    //           initialTabIndex: 1, // 인력관리 탭 기본
    //           key: const ValueKey("user_hrm"),
    //         ),
    //         settings: RouteSettings(
    //           name: '/user_hrm',
    //           arguments: {
    //             'userId': widget.userId, // ✅ 여기에서 전달
    //           },
    //         ),
    //         transitionsBuilder: (_, animation, __, child) {
    //           return FadeTransition(opacity: animation, child: child);
    //         },
    //         transitionDuration: const Duration(milliseconds: 200),
    //       ),
    //     );
    //
    //     Future.delayed(const Duration(milliseconds: 300), () {
    //       if (mounted) {
    //         _tabController.index = 0;
    //       }
    //       isNavigatingToHrm = false;
    //     });
    //   }
    // });
    // ========== 사용 안함 끝 ==========
  }

  Future<void> fetchUserData(String userId) async {
    final url = Uri.parse('https://api.itlab.io.kr/InquireUser/$userId');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final jsonResult = jsonDecode(response.body);
        print("✅ fetchCorpData 응답 전체: ${jsonEncode(jsonResult)}");
        if (jsonResult['success'] == true) {
          final data = jsonResult['data'];

          setState(() {
            basicInfo = data['users'] ?? {};

            // 학력 → 배열 → 첫번째 데이터로
            var educationList = data['user_education'] ?? [];
            educationInfo = educationList.isNotEmpty ? educationList[0] : {};
            print("🎓 [DEBUG] educationInfo: $educationInfo");

            // 경력 → 배열 → 전체 데이터로 (다중 경력 지원)
            careerList = data['user_career'] ?? [];
            careerInfo =
                careerList.isNotEmpty ? careerList[0] : {}; // 첫 번째 경력 (표시용)
            print("💼 [DEBUG] careerInfo: $careerInfo");
            print("💼 [DEBUG] careerList: $careerList");
            print("💼 [DEBUG] careerList length: ${careerList.length}");

            recruitmentInfo = data['job_preferences'] ?? {};
            print("📋 [DEBUG] recruitmentInfo: $recruitmentInfo");

            keywordsInfo = data['user_keywords'] ?? {};
            print("🔑 [DEBUG] keywordsInfo: $keywordsInfo");

            if (keywordsInfo['job_experience'] is String) {
              try {
                keywordsInfo['job_experience'] =
                    jsonDecode(keywordsInfo['job_experience']);
              } catch (e) {
                // JSON 파싱 실패 시 쉼표로 구분된 문자열로 처리
                if (keywordsInfo['job_experience'].toString().isNotEmpty) {
                  keywordsInfo['job_experience'] =
                      keywordsInfo['job_experience']
                          .toString()
                          .split(',')
                          .where((s) => s.trim().isNotEmpty)
                          .toList();
                }
              }
            }
            if (keywordsInfo['mbti'] is String) {
              try {
                keywordsInfo['mbti'] = jsonDecode(keywordsInfo['mbti']);
              } catch (e) {
                // JSON 파싱 실패 시 쉼표로 구분된 문자열로 처리
                if (keywordsInfo['mbti'].toString().isNotEmpty) {
                  keywordsInfo['mbti'] = keywordsInfo['mbti']
                      .toString()
                      .split(',')
                      .where((s) => s.trim().isNotEmpty)
                      .toList();
                }
              }
            }
            if (keywordsInfo['appeal_status'] is String) {
              try {
                keywordsInfo['appeal_status'] =
                    jsonDecode(keywordsInfo['appeal_status']);
              } catch (e) {
                // JSON 파싱 실패 시 쉼표로 구분된 문자열로 처리
                if (keywordsInfo['appeal_status'].toString().isNotEmpty) {
                  keywordsInfo['appeal_status'] = keywordsInfo['appeal_status']
                      .toString()
                      .split(',')
                      .where((s) => s.trim().isNotEmpty)
                      .toList();
                }
              }
            }

            // 개인특성 데이터도 파싱 (쉼표로 구분된 문자열)
            ['smoke', 'drunk', 'religion', 'specialty'].forEach((field) {
              if (keywordsInfo[field] is String &&
                  keywordsInfo[field].toString().isNotEmpty) {
                try {
                  keywordsInfo[field] = jsonDecode(keywordsInfo[field]);
                } catch (e) {
                  keywordsInfo[field] = keywordsInfo[field]
                      .toString()
                      .split(',')
                      .where((s) => s.trim().isNotEmpty)
                      .toList();
                }
              }
            });

            // 개인 특성 정보 (흡연, 음주, 종교, 특기)
            personalInfo = {
              'smoke': keywordsInfo['smoke'],
              'drunk': keywordsInfo['drunk'],
              'religion': keywordsInfo['religion'],
              'specialty': keywordsInfo['specialty'],
            };

            // 확장 자기소개
            extendedIntroInfo = {
              'self_intro': keywordsInfo['self_intro'],
              'self_intro2': keywordsInfo['self_intro2'],
              'self_intro3': keywordsInfo['self_intro3'],
            };

            badgeInfo = data;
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
      // 쉼표로 구분된 문자열인지 확인 (키워드 데이터)
      else if (value.contains(',')) {
        final items =
            value.split(',').where((s) => s.trim().isNotEmpty).toList();
        return items.join(", ");
      }
      // 그냥 일반 문자열이면 그대로 반환
      return value;
    }

    // 그 외 타입
    return '';
  }

  /// 성별 표시 변환
  String _convertGenderToDisplayString(dynamic value) {
    if (value == null) return '';
    String gender = value.toString().toLowerCase();
    switch (gender) {
      case 'male':
        return '남성';
      case 'female':
        return '여성';
      case '0':
        return '남성';
      case '1':
        return '여성';
      default:
        return value.toString();
    }
  }

  /// 국적 표시 변환
  String _convertNationalityToDisplayString(dynamic value) {
    if (value == null) return '';
    String nationality = value.toString();

    // 소문자로 변환해서 체크
    String nationalityLower = nationality.toLowerCase();

    switch (nationalityLower) {
      case 'domestic':
      case '0':
      case '대한민국':
        return '대한민국';
      case 'foreigner':
      case '1':
        return '외국인'; // 기본값, 실제로는 국가명이 저장되어야 함
      default:
        // 외국인인 경우 실제 국가명 반환 (예: '미국', '일본', '중국' 등)
        return nationality;
    }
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
          selectedMenu: 'MY',
          currentUserType: 'user',
        ),
        backgroundColor: Colors.white,
        body: Column(children: [
          TopNavigationBarNomalFormInfo(
            title: "내 정보",
            currentUserType: 'user',
            onBack: () => Navigator.pop(context),
          ),
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.black,
              onTap: (index) {
                if (index == 1) {
                  // 일터 탭 클릭 시 준비중 팝업 표시
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        title: const Text(
                          '알림',
                          style: TextStyle(
                            fontFamily: 'NotoSansKR',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        content: const Text(
                          '아직은 준비중입니다',
                          style: TextStyle(
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                            },
                            child: const Text(
                              '확인',
                              style: TextStyle(
                                fontFamily: 'NotoSansKR',
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                  // 탭을 정보로 유지
                  _tabController.index = 0;
                }
              },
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
              ? WatermarkedNetworkImage(
                  imageUrl: userImageUrl,
                  width: screenWidth,
                  height: screenHeight * 0.4,
                  fit: BoxFit.cover,
                  errorWidget: Icon(
                    Icons.person,
                    size: screenWidth * 0.4,
                    color: Colors.grey,
                  ),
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
          // ───── Badge Row (기본 정보 상단) ─────
          if (badgeAssets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              // 가로 스크롤로 최대 5개까지 노출
              child: SizedBox(
                height: 76, // 배지(72) + 여유
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: badgeAssets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) => _buildBadge(badgeAssets[idx]),
                ),
              ),
            ),

          // [기본 정보]
          _buildInfoSection(
            context,
            title: "기본 정보",
            editRoute: '/account',
            showEditButton: false,
            children: [
              _buildDetailRow(Icons.person, "이름",
                  _convertToDisplayString(basicInfo['name'])),
              _buildDivider(),
              _buildDetailRow(Icons.account_circle, "아이디",
                  _convertToDisplayString(basicInfo['username'])),
              _buildDivider(),
              _buildDetailRow(Icons.cake, "생년월일",
                  _formatDateString(basicInfo['birthdate'])),
              _buildDivider(),
              _buildDetailRow(
                  Icons.phone, "전화번호", _formatPhoneNumber(basicInfo['phone'])),
              _buildDivider(),
              _buildDetailRow(Icons.wc, "성별",
                  _convertGenderToDisplayString(basicInfo['gender'])),
              _buildDivider(),
              _buildDetailRow(Icons.public, "국적",
                  _convertNationalityToDisplayString(basicInfo['nationality'])),
              _buildDivider(),
              _buildDetailRow(Icons.location_on, "주소",
                  _convertToDisplayString(basicInfo['address'])),
              _buildDivider(),
              _buildDetailRow(Icons.location_city_outlined, "상세 주소",
                  _convertToDisplayString(basicInfo['detailed_address'])),
            ],
          ),

          const SizedBox(height: 30),

          // [개인 특성]
          _buildInfoSection(
            context,
            title: "개인 특성",
            editRoute: '/career_user_input_add',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => UserPersonalCharacteristicsEdit(
                    userId: widget.userId,
                    personalData: personalInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId);
                }
              });
            },
            children: personalInfo.isEmpty || _isAllEmpty(personalInfo)
                ? [
                    _buildPlaceholderRow(
                        Icons.person, "개인 특성 정보가 없습니다", "수정하기를 눌러 특성을 추가해보세요"),
                  ]
                : [
                    if (personalInfo['smoke'] != null &&
                        personalInfo['smoke'].toString().isNotEmpty)
                      _buildDetailRowWithFallback(
                          Icons.smoking_rooms,
                          "흡연",
                          _convertToDisplayString(personalInfo['smoke']),
                          "흡연 정보 미설정"),
                    if (personalInfo['smoke'] != null &&
                        personalInfo['smoke'].toString().isNotEmpty &&
                        (personalInfo['drunk'] != null &&
                            personalInfo['drunk'].toString().isNotEmpty))
                      _buildDivider(),
                    if (personalInfo['drunk'] != null &&
                        personalInfo['drunk'].toString().isNotEmpty)
                      _buildDetailRowWithFallback(
                          Icons.local_bar,
                          "음주",
                          _convertToDisplayString(personalInfo['drunk']),
                          "음주 정보 미설정"),
                    if ((personalInfo['smoke'] != null &&
                                personalInfo['smoke'].toString().isNotEmpty ||
                            personalInfo['drunk'] != null &&
                                personalInfo['drunk'].toString().isNotEmpty) &&
                        personalInfo['religion'] != null &&
                        personalInfo['religion'].toString().isNotEmpty)
                      _buildDivider(),
                    if (personalInfo['religion'] != null &&
                        personalInfo['religion'].toString().isNotEmpty)
                      _buildDetailRowWithFallback(
                          Icons.place,
                          "종교",
                          _convertToDisplayString(personalInfo['religion']),
                          "종교 정보 미설정"),
                    if ((personalInfo['smoke'] != null &&
                                personalInfo['smoke'].toString().isNotEmpty ||
                            personalInfo['drunk'] != null &&
                                personalInfo['drunk'].toString().isNotEmpty ||
                            personalInfo['religion'] != null &&
                                personalInfo['religion']
                                    .toString()
                                    .isNotEmpty) &&
                        personalInfo['specialty'] != null &&
                        personalInfo['specialty'].toString().isNotEmpty)
                      _buildDivider(),
                    if (personalInfo['specialty'] != null &&
                        personalInfo['specialty'].toString().isNotEmpty)
                      _buildDetailRowWithFallback(
                          Icons.star_outline,
                          "특기",
                          _convertToDisplayString(personalInfo['specialty']),
                          "특기 정보 미설정"),
                  ],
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
                  builder: (context) => UserEducationInputEdit(
                    userId: widget.userId,
                    educationData: educationInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId);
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
            showEditButton: false,
            children: careerList.isEmpty
                ? [
                    _buildPlaceholderRow(
                        Icons.work, "경력 정보가 없습니다", "수정하기를 눌러 경력을 추가해보세요"),
                  ]
                : [
                    // 여러 경력을 표시
                    for (int i = 0; i < careerList.length; i++) ...[
                      if (i > 0) _buildDivider(),
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
                        child: Text(
                          "경력 ${i + 1}",
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                      _buildDetailRowWithFallback(
                          Icons.work,
                          "회사명",
                          _convertToDisplayString(careerList[i]['company']),
                          "회사명 미입력"),
                      _buildDivider(),
                      _buildDetailRowWithFallback(
                          Icons.flag,
                          "담당업무",
                          _convertToDisplayString(careerList[i]['task']),
                          "담당업무 미입력"),
                      _buildDivider(),
                      _buildDetailRowWithFallback(
                          Icons.access_time,
                          "기간",
                          _convertToDisplayString(careerList[i]['duration']),
                          "기간 미입력"),
                      if (i < careerList.length - 1) const SizedBox(height: 16),
                    ],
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
                  builder: (context) => UserCareerInputRecruitmentEdit(
                    userId: widget.userId,
                    recruitmentData: recruitmentInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId);
                }
              });
            },
            children: recruitmentInfo.isEmpty
                ? [
                    _buildPlaceholderRow(Icons.assignment, "채용 조건 정보가 없습니다",
                        "수정하기를 눌러 희망 조건을 추가해보세요"),
                  ]
                : [
                    _buildDetailRowWithFallback(
                        Icons.location_on,
                        "근무지",
                        _convertToDisplayString(recruitmentInfo['locations']),
                        "근무지 미설정"),
                    _buildDivider(),
                    _buildDetailRowWithFallback(
                        Icons.work_outline,
                        "직종",
                        _convertToDisplayString(recruitmentInfo['jobs']),
                        "직종 미설정"),
                  ],
          ),
          const SizedBox(height: 30),

          // [근무 형태]
          _buildInfoSection(
            context,
            title: "근무 형태 및 조건",
            editRoute: '/work_type_edit',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => UserWorkTypeEdit(
                    userId: widget.userId,
                    workTypeData: recruitmentInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId);
                }
              });
            },
            children: [
              _buildDetailRowWithFallback(
                  Icons.work,
                  "근무 형태",
                  _convertToDisplayString(recruitmentInfo['work_types']),
                  "근무 형태 미설정"),
              _buildDivider(),
              _buildDetailRowWithFallback(
                Icons.timelapse,
                "최소 기간",
                recruitmentInfo['period'] != null &&
                        recruitmentInfo['period'].toString().isNotEmpty
                    ? "${recruitmentInfo['period']}"
                    : "",
                "최소 기간 미설정",
              ),
              _buildDivider(),
              _buildDetailRowWithFallback(
                  Icons.date_range,
                  "출근 날짜",
                  _convertToDisplayString(recruitmentInfo['date']),
                  "출근 날짜 미설정"),
              _buildDivider(),
              _buildDetailRowWithFallback(
                Icons.monetization_on,
                "희망 연봉",
                (recruitmentInfo['pay'] != null &&
                        recruitmentInfo['pay'].toString().isNotEmpty)
                    ? "${recruitmentInfo['pay']}만원"
                    : "",
                "희망 연봉 미설정",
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
                  builder: (context) => UserCareerInputKeyWordEdit(
                    userId: widget.userId,
                    keywordsData: keywordsInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId);
                }
              });
            },
            children: keywordsInfo.isEmpty
                ? [
                    _buildPlaceholderRow(Icons.assignment, "키워드 정보가 없습니다",
                        "수정하기를 눌러 키워드를 추가해보세요"),
                  ]
                : [
                    _buildDetailRowWithFallback(
                        Icons.code,
                        "기술",
                        _convertToDisplayString(keywordsInfo['job_experience']),
                        "기술 미설정"),
                    _buildDivider(),
                    _buildDetailRowWithFallback(
                        Icons.psychology,
                        "MBTI",
                        _convertToDisplayString(keywordsInfo['mbti']),
                        "MBTI 미설정"),
                    _buildDivider(),
                    _buildDetailRowWithFallback(
                        Icons.star,
                        "강점",
                        _convertToDisplayString(keywordsInfo['appeal_status']),
                        "강점 미설정"),
                  ],
          ),
          const SizedBox(height: 30),

          // [자기소개]
          _buildInfoSection(
            context,
            title: "자기소개",
            editRoute: '/career_user_input_3_2',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => UserCareerInputSelfIntroEdit(
                    userId: widget.userId,
                    extendedIntroData: extendedIntroInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId);
                }
              });
            },
            children: extendedIntroInfo.isEmpty ||
                    _isAllEmpty(extendedIntroInfo)
                ? [
                    _buildPlaceholderRow(
                        Icons.description, "자기소개가 없습니다", "수정하기를 눌러 소개를 추가해보세요"),
                  ]
                : [
                    if (extendedIntroInfo['self_intro'] != null &&
                        extendedIntroInfo['self_intro'].toString().isNotEmpty)
                      _buildDetailRowWithFallback(
                          Icons.description,
                          "나를 한줄로 표현해 주세요!",
                          _convertToDisplayString(
                              extendedIntroInfo['self_intro']),
                          "나를 한줄로 표편 미작성 되었어요!"),
                    if (extendedIntroInfo['self_intro'] != null &&
                        extendedIntroInfo['self_intro'].toString().isNotEmpty &&
                        extendedIntroInfo['self_intro2'] != null &&
                        extendedIntroInfo['self_intro2'].toString().isNotEmpty)
                      _buildDivider(),
                    if (extendedIntroInfo['self_intro2'] != null &&
                        extendedIntroInfo['self_intro2'].toString().isNotEmpty)
                      _buildDetailRowWithFallback(
                          Icons.description,
                          "나의 경험·경력을 이야기해 주세요!",
                          _convertToDisplayString(
                              extendedIntroInfo['self_intro2']),
                          "나의 경험·경력이 미작성 되었어요!"),
                    if ((extendedIntroInfo['self_intro'] != null &&
                                extendedIntroInfo['self_intro']
                                    .toString()
                                    .isNotEmpty ||
                            extendedIntroInfo['self_intro2'] != null &&
                                extendedIntroInfo['self_intro2']
                                    .toString()
                                    .isNotEmpty) &&
                        extendedIntroInfo['self_intro3'] != null &&
                        extendedIntroInfo['self_intro3'].toString().isNotEmpty)
                      _buildDivider(),
                    if (extendedIntroInfo['self_intro3'] != null &&
                        extendedIntroInfo['self_intro3'].toString().isNotEmpty)
                      _buildDetailRowWithFallback(
                          Icons.description,
                          "가치관·성격·일하는 방식을 이야기해 주세요!",
                          _convertToDisplayString(
                              extendedIntroInfo['self_intro3']),
                          "가치관·성격·일하는 방식이 미작성 되었어요!"),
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
      VoidCallback? onEdit,
      bool showEditButton = true}) {
    // ✅ onEdit 파라미터 추가 (선택형)
    // ✅ showEditButton 파라미터 추가 (기본값: true)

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
                if (showEditButton)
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
                          color: Color.fromARGB(255, 0, 0, 0), size: 18),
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
      child: Divider(color: Color.fromARGB(255, 0, 0, 0), thickness: 0.5),
    );
  }

  /// 맵의 모든 값이 비어있는지 확인하는 헬퍼 메서드
  bool _isAllEmpty(Map<String, dynamic> data) {
    return data.values.every((value) =>
        value == null ||
        value.toString().isEmpty ||
        (value is List && value.isEmpty));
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

  /// 빈 값에 대한 플레이스홀더가 있는 상세 행
  Widget _buildDetailRowWithFallback(
      IconData icon, String label, String? value, String fallbackText) {
    final displayValue =
        (value == null || value.isEmpty) ? fallbackText : value;
    final textColor =
        (value == null || value.isEmpty) ? Colors.grey[400] : Colors.black54;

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
              Text(displayValue,
                  style: TextStyle(fontSize: 16, color: textColor)),
            ],
          ),
        ),
      ],
    );
  }

  /// 정보 없음 플레이스홀더 행
  Widget _buildPlaceholderRow(IconData icon, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[400], size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
