import 'package:flutter/material.dart';
import 'package:trustjob/auto_login_check_user.dart';
import 'components/top_navigation_bar_nomal_form_info.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'hrm_page.dart';
import 'components/bottom_nv.dart';
import 'none_used/account_edit_corp(리뉴얼전).dart';
import 'corp_career_input_2_edit.dart';
import 'corp_career_input_4_edit.dart';
import 'corp_career_input_add_edit.dart';
import 'corp_career_input_target_edit.dart';
import 'corp_career_input_3_edit.dart';
import 'corp_career_input_job_exp_edit.dart';
import 'corp_career_input_recruitment_details_edit.dart';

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
  Map<String, dynamic> companyInfo = {};
  Map<String, dynamic> intro = {};
  Map<String, dynamic> recruitmentInfo = {};
  Map<String, dynamic> keywordsInfo = {};
  Map<String, dynamic> corpTargetInfo = {};
  late TabController _tabController;

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> fetchCorpData(String corpId) async {
    print("🚀 fetchCorpData 시작 - corpId: $corpId");
    setState(() {
      isLoading = true;
    });
    final url = Uri.parse('http://15.165.253.125:3000/InquireCorp/$corpId');

    // corp_target 데이터를 별도로 가져오기
    Map<String, dynamic> corpTargetData = {};
    try {
      final corpTargetUrl =
          Uri.parse('http://15.165.253.125:3000/corp_target/$corpId');
      final corpTargetResponse = await http.get(corpTargetUrl);
      print("📡 corp_target API 응답 상태: ${corpTargetResponse.statusCode}");
      print("📡 corp_target API 응답 내용: ${corpTargetResponse.body}");

      if (corpTargetResponse.statusCode == 200) {
        final corpTargetJson = jsonDecode(corpTargetResponse.body);
        if (corpTargetJson['success'] == true &&
            corpTargetJson['data'] != null) {
          corpTargetData = corpTargetJson['data'];
          print("✅ corp_target 데이터 로드 성공: $corpTargetData");
        }
      }
    } catch (e) {
      print("⚠️ corp_target 데이터 로드 실패: $e");
    }
    try {
      print("📡 API 호출: $url");
      final response = await http.get(url);
      print("📡 응답 상태 코드: ${response.statusCode}");
      debugPrint("🔥 Raw response.body = ${response.body}");

      if (response.statusCode == 200) {
        final jsonResult = jsonDecode(response.body);
        print("✅ fetchCorpData 응답 전체: ${jsonEncode(jsonResult)}");

        if (jsonResult['success'] == true && jsonResult['data'] != null) {
          final Map<String, dynamic> corpData = jsonResult['data'];
          print("📊 InquireCorp 응답 데이터: ${jsonEncode(corpData)}");

          // 상세 데이터 구조 확인
          print("🔍 [corp 데이터 구조]");
          print("  - 모든 키들: ${corpData?.keys.toList()}");

          // corp_target 키 존재 여부 확인
          print("🔍 [corp_target 키 확인]");
          print(
              "  - 'corp_target' 키 존재: ${corpData?.containsKey('corp_target')}");
          print(
              "  - 'corp_targets' 키 존재: ${corpData?.containsKey('corp_targets')}");
          print("  - 'target' 키 존재: ${corpData?.containsKey('target')}");
          print(
              "  - 'work_conditions' 키 존재: ${corpData?.containsKey('work_conditions')}");

          // 중첩된 데이터 구조 파싱
          final users = corpData['users'] ?? {};
          final corpIntroData = corpData['corp_intro'] ?? {};
          final jobPreferences = corpData['job_preferences'] ?? {};
          final userKeywords = corpData['user_keywords'] ?? {};
          final corpTarget = corpData['corp_target'] ?? {};

          // 기업 기본 정보 필드 확인
          print("🏢 [기업 기본 정보 - users]");
          print("  - business_name: ${users['business_name']}");
          print("  - representative_name: ${users['representative_name']}");
          print("  - companyphonenumber: ${users['companyphonenumber']}");
          print("  - address: ${users['address']}");
          print("  - category: ${users['category']}");

          // 기업 소개 필드 확인
          print("📝 [기업 소개 - corp_intro]");
          print("  - corp_intro 전체: $corpIntroData");

          // 채용 조건 필드 확인
          print("💼 [채용 조건 - job_preferences]");
          print("  - work_types: ${jobPreferences['work_types']}");
          print("  - locations: ${jobPreferences['locations']}");
          print("  - jobs: ${jobPreferences['jobs']}");
          print("  - period: ${jobPreferences['period']}");
          print("  - date: ${jobPreferences['date']}");
          print("  - pay: ${jobPreferences['pay']}");
          print("  - work_positions: ${jobPreferences['work_positions']}");
          print("  - work_location: ${jobPreferences['work_location']}");
          print("  - work_days: ${jobPreferences['work_days']}");
          print("  - work_times: ${jobPreferences['work_times']}");
          print("  - work_holidays: ${jobPreferences['work_holidays']}");
          print("  - work_benefits: ${jobPreferences['work_benefits']}");

          // 개인특성 필드 확인
          print("👤 [개인특성 - user_keywords]");
          print("  - user_keywords 전체: $userKeywords");
          print(
              "  - work_positions in user_keywords: ${userKeywords['work_positions']}");
          print(
              "  - work_location in user_keywords: ${userKeywords['work_location']}");
          print("  - work_days in user_keywords: ${userKeywords['work_days']}");
          print(
              "  - work_times in user_keywords: ${userKeywords['work_times']}");
          print(
              "  - work_holidays in user_keywords: ${userKeywords['work_holidays']}");
          print(
              "  - work_benefits in user_keywords: ${userKeywords['work_benefits']}");

          // corp_target 필드 확인
          print("🎯 [근무 상세조건 - corp_target]");
          print("  - corp_target 전체: $corpTarget");
          print("  - work_positions: ${corpTarget['work_positions']}");
          print("  - work_location: ${corpTarget['work_location']}");
          print("  - work_days: ${corpTarget['work_days']}");
          print("  - work_times: ${corpTarget['work_times']}");
          print("  - work_holidays: ${corpTarget['work_holidays']}");
          print("  - work_benefits: ${corpTarget['work_benefits']}");

          // 올바른 데이터 매핑 - corp_intro와 user_keywords 테이블에서
          Map<String, dynamic> foundIntro = {
            'corp_introduce': corpIntroData['corp_introduce'],
            'corp_different': corpIntroData['corp_different'],
            'self_intro3': userKeywords['self_intro3'],
          };
          print("✅ 매핑된 intro 설정: $foundIntro");

          setState(() {
            basicInfo = users; // users 객체를 basicInfo로 사용
            intro = foundIntro;
            recruitmentInfo =
                jobPreferences; // job_preferences를 recruitmentInfo로 사용
            keywordsInfo = userKeywords; // user_keywords를 keywordsInfo로 사용
            // job_preferences에서 corp_target 필드들 추출
            Map<String, dynamic> corpTargetFromJobPrefs = {
              'work_positions': jobPreferences['work_positions'],
              'work_location': jobPreferences['work_location'],
              'work_days': jobPreferences['work_days'],
              'work_times': jobPreferences['work_times'],
              'work_holidays': jobPreferences['work_holidays'],
              'work_benefits': jobPreferences['work_benefits'],
              'nationality': jobPreferences['nationality'], // nationality 추가
            };

            // 별도 API에서 가져온 데이터가 있으면 우선 사용, 없으면 job_preferences에서 사용
            corpTargetInfo = corpTargetData.isNotEmpty
                ? corpTargetData
                : corpTargetFromJobPrefs;

            // corpTargetInfo에 nationality가 있으면 recruitmentInfo에 추가
            if (corpTargetInfo['nationality']?.toString().isNotEmpty == true) {
              recruitmentInfo['nationality'] = corpTargetInfo['nationality'];
            }
            isLoading = false;
          });

          // 디버깅용 로그 추가
          print("🔍 [fetchCorpData] intro 데이터: $intro");
          print(
              "🔍 [fetchCorpData] intro['self_intro']: ${intro['self_intro']}");
          print(
              "🔍 [fetchCorpData] intro['self_intro2']: ${intro['self_intro2']}");
          print(
              "🔍 [fetchCorpData] intro['self_intro3']: ${intro['self_intro3']}");
          print("🔍 [fetchCorpData] corpTargetInfo 데이터: $corpTargetInfo");
          print("🔍 [fetchCorpData] recruitmentInfo 전체 데이터: $recruitmentInfo");
          print(
              "🔍 [fetchCorpData] recruitmentInfo['nationality']: ${recruitmentInfo['nationality']}");
          print(
              "🔍 [fetchCorpData] jobPreferences['nationality']: ${jobPreferences['nationality']}");
          print(
              "🔍 [fetchCorpData] corpTargetInfo['work_positions']: ${corpTargetInfo['work_positions']}");
          print(
              "🔍 [fetchCorpData] corpTargetInfo['work_location']: ${corpTargetInfo['work_location']}");
          print(
              "🔍 [fetchCorpData] corpTargetInfo['work_days']: ${corpTargetInfo['work_days']}");
          print(
              "🔍 [fetchCorpData] corpTargetInfo['work_times']: ${corpTargetInfo['work_times']}");
          print(
              "🔍 [fetchCorpData] corpTargetInfo['work_holidays']: ${corpTargetInfo['work_holidays']}");
          print(
              "🔍 [fetchCorpData] corpTargetInfo['work_benefits']: ${corpTargetInfo['work_benefits']}");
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
  /// 국적 코드를 한글로 변환
  String _convertNationalityToKorean(String code) {
    print("🔍 [_convertNationalityToKorean] 입력된 code: '$code'");
    String result;
    switch (code) {
      case '0':
        result = '한국인';
        break;
      case '1':
        result = '중국인';
        break;
      case '2':
        result = '일본인';
        break;
      case '3':
        result = '미국인';
        break;
      case '4':
        result = '이외 국가';
        break;
      default:
        result = code; // 코드가 아니라면 그대로 반환
        break;
    }
    print("🔍 [_convertNationalityToKorean] 변환 결과: '$result'");
    return result;
  }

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
        selectedMenu: 'MY',
        currentUserType: 'corp',
      ),
      backgroundColor: Colors.white,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                const FixedBar(),
                TopNavigationBarNomalFormInfo(
                    title: "정보", currentUserType: 'corp'),

                // ✅ 커스텀 TabBar 사용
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
    debugPrint("✅ [CorpProfile] 전달받은 corpId: ${widget.corpId}");
    _tabController = TabController(length: 2, vsync: this);

    // ========== 사용 안함: 기존 HRM 연동 로직 ==========
    // _tabController.addListener(() {
    //   if (_tabController.index == 1 &&
    //       _tabController.indexIsChanging &&
    //       ModalRoute.of(context)?.isCurrent == true &&
    //       !isNavigatingToHrm) {
    //     await Navigator.of(context).push(
    //       PageRouteBuilder(
    //         pageBuilder: (_, __, ___) => HrmPage(initialTabIndex: 1),
    //         settings: RouteSettings(
    //           name: '/admin_hrm',
    //           arguments: {'corpId': widget.corpId},
    //         ),
    //         transitionsBuilder: (_, animation, __, child) {
    //           return FadeTransition(
    //             opacity: animation,
    //             child: child,
    //           );
    //         },
    //         transitionDuration: const Duration(milliseconds: 200),
    //       ),
    //     );
    //
    //     Future.delayed(const Duration(milliseconds: 300), () {
    //       if (mounted) {}
    //       isNavigatingToHrm = false;
    //     });
    //   }
    // });
    // ========== 사용 안함 끝 ==========
  }

  Widget _buildUserImage(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // **서버에서 받은 이미지 URL** (null or string)
    final corpImageUrl =
        basicInfo['corp_image'] ?? basicInfo['corp_logo'] ?? '';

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
                    debugPrint('❌ 이미지 로딩 오류: $error');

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
              "${basicInfo['business_name'] ?? ''}",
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
            editRoute: '',
            showEditButton: false,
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
              _buildDetailRow(Icons.category, "업종",
                  _convertToDisplayString(basicInfo['category'])),
            ],
          ),
          const SizedBox(height: 30),

          // [업체 소개]
          _buildInfoSection(
            context,
            title: "업체 소개",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputDataEdit(
                    corpId: widget.corpId,
                    introData: intro,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: [
              _buildDetailRow(Icons.school, "업체 소개",
                  _convertToDisplayString(intro['corp_introduce'])),
              _buildDivider(),
              _buildDetailRow(Icons.event, "업체 차별점",
                  _convertToDisplayString(intro['corp_different'])),
            ],
          ),
          const SizedBox(height: 30),

          // [키워드 소개] - corp_keywords 테이블의 self_intro1~3
          _buildInfoSection(
            context,
            title: "키워드 소개",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputKeyWordEdit(
                    corpId: widget.corpId,
                    keywordsData: keywordsInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: [
              _buildDetailRow(Icons.description, "키워드 소개 1",
                  _convertToDisplayString(keywordsInfo['self_intro'])),
              _buildDivider(),
              _buildDetailRow(Icons.description, "키워드 소개 2",
                  _convertToDisplayString(keywordsInfo['self_intro2'])),
              _buildDivider(),
              _buildDetailRow(Icons.description, "키워드 소개 3",
                  _convertToDisplayString(keywordsInfo['self_intro3'])),
            ],
          ),
          const SizedBox(height: 30),

          // [업직종 관련 경험 & MBTI & 성격]
          _buildInfoSection(
            context,
            title: "업직종 경험 & MBTI & 성격",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputJobExpEdit(
                    corpId: widget.corpId,
                    jobExpData: keywordsInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: [
              _buildDetailRow(Icons.work, "업직종 관련 경험",
                  _convertToDisplayString(keywordsInfo['job_experience'])),
              _buildDivider(),
              _buildDetailRow(Icons.psychology, "MBTI",
                  _convertToDisplayString(keywordsInfo['mbti'])),
              _buildDivider(),
              _buildDetailRow(Icons.star, "어필 키워드",
                  _convertToDisplayString(keywordsInfo['appeal_status'])),
            ],
          ),
          const SizedBox(height: 30),

          // [채용 기본조건] - 지역, 성별, 경력, 국적, 나이
          _buildInfoSection(
            context,
            title: "채용 기본조건",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputTargetEdit(
                    corpId: widget.corpId,
                    recruitmentData: recruitmentInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: [
              _buildDetailRow(Icons.location_on, "근무지",
                  _convertToDisplayString(recruitmentInfo['locations'])),
              _buildDivider(),
              _buildDetailRow(Icons.person, "성별",
                  _convertToDisplayString(recruitmentInfo['gender'])),
              _buildDivider(),
              _buildDetailRow(Icons.work, "경력",
                  _convertToDisplayString(recruitmentInfo['career'])),
              _buildDivider(),
              _buildDetailRow(
                  Icons.public,
                  "국적",
                  (recruitmentInfo['nationality']?.toString().isNotEmpty ==
                          true)
                      ? _convertNationalityToKorean(
                          recruitmentInfo['nationality'].toString())
                      : (corpTargetInfo['nationality']?.toString().isNotEmpty ==
                              true)
                          ? _convertNationalityToKorean(
                              corpTargetInfo['nationality'].toString())
                          : '설정되지 않음'),
              _buildDivider(),
              _buildDetailRow(Icons.cake, "나이",
                  _convertToDisplayString(recruitmentInfo['age'])),
            ],
          ),
          const SizedBox(height: 30),

          // [채용 상세조건] - 직종, 최소기간, 출근날짜, 희망연봉
          _buildInfoSection(
            context,
            title: "채용 상세조건",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputRecruitmentDetailsEdit(
                    corpId: widget.corpId,
                    recruitmentData: recruitmentInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: [
              _buildDetailRow(Icons.assignment, "채용 형태",
                  _convertToDisplayString(recruitmentInfo['work_types'])),
              _buildDivider(),
              _buildDetailRow(Icons.work_outline, "직종",
                  _convertToDisplayString(recruitmentInfo['jobs'])),
              _buildDivider(),
              _buildDetailRow(Icons.timelapse, "최소 기간",
                  _convertToDisplayString(recruitmentInfo['period'])),
              _buildDivider(),
              _buildDetailRow(Icons.date_range, "출근 날짜",
                  _convertToDisplayString(recruitmentInfo['date'])),
              _buildDivider(),
              _buildDetailRow(Icons.monetization_on, "희망 연봉",
                  _convertToDisplayString(recruitmentInfo['pay'])),
              _buildDivider(),
              _buildDetailRow(Icons.work, "경력",
                  _convertToDisplayString(recruitmentInfo['career'])),
            ],
          ),
          const SizedBox(height: 30),

          // [개인특성]
          _buildInfoSection(
            context,
            title: "개인특성",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerBasicStateEdit(
                    corpId: widget.corpId,
                    personalData: keywordsInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: [
              _buildDetailRow(Icons.smoking_rooms, "흡연",
                  _convertToDisplayString(keywordsInfo['smoke'])),
              _buildDivider(),
              _buildDetailRow(Icons.local_bar, "음주",
                  _convertToDisplayString(keywordsInfo['drunk'])),
              _buildDivider(),
              _buildDetailRow(Icons.church, "종교",
                  _convertToDisplayString(keywordsInfo['religion'])),
              _buildDivider(),
              _buildDetailRow(Icons.star, "특기",
                  _convertToDisplayString(keywordsInfo['specialty'])),
              _buildDivider(),
            ],
          ),
          const SizedBox(height: 30),

          // [근무 상세조건] - corp_target 테이블 필드들
          _buildInfoSection(
            context,
            title: "근무 상세조건",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputCorpTargetEdit(
                    corpId: widget.corpId,
                    corpTargetData: corpTargetInfo, // corp_target 테이블 데이터 전달
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: [
              _buildDetailRow(Icons.work_outline, "근무 포지션",
                  _convertToDisplayString(corpTargetInfo['work_positions'])),
              _buildDivider(),
              _buildDetailRow(Icons.location_on, "근무 위치",
                  _convertToDisplayString(corpTargetInfo['work_location'])),
              _buildDivider(),
              _buildDetailRow(Icons.date_range, "근무 요일",
                  _convertToDisplayString(corpTargetInfo['work_days'])),
              _buildDivider(),
              _buildDetailRow(Icons.access_time, "근무 시간",
                  _convertToDisplayString(corpTargetInfo['work_times'])),
              _buildDivider(),
              _buildDetailRow(Icons.beach_access, "휴무일",
                  _convertToDisplayString(corpTargetInfo['work_holidays'])),
              _buildDivider(),
              _buildDetailRow(Icons.card_giftcard, "복리후생",
                  _convertToDisplayString(corpTargetInfo['work_benefits'])),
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
    VoidCallback? onEdit,
    bool showEditButton = true,
  }) {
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

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
