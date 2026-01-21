import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form_info.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import '../../components/bottom_nv.dart';
import '../../components/watermarked_image.dart';
import '../../input_data/corp/3_input_self_comment.dart';
import '../../input_data/corp/4_select_target_info.dart';
import '../../input_data/corp/5_select_job_opening_info.dart';
import '../../input_data/corp/6_select_target_type.dart';
import '../../input_data/corp/2_select_future_and_mood.dart';
import '../../input_data/corp/7_select_target_personality.dart';
import '../../input_data/corp/8_select_target_additional_data_etc.dart';
import '../../input_data/corp/0_upload_shape.dart';
import '../../input_data/corp/1_select_info.dart';
import '../../widgets/job_review_section.dart'; // ✅ 리뷰 섹션 추가
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import '../../maching_card/corp/match_card_all_list_corp.dart'; // ✅ 홈 화면 import
import '../../account/account_corp_proof.dart'; // ✅ 사업자등록증 인증 페이지

class CorpProfile extends StatefulWidget {
  final String corpId;
  final String currentUserType; // ✅ 추가
  final bool fromPopup; // ✅ 팝업에서 왔는지 여부

  const CorpProfile({
    Key? key,
    required this.corpId,
    this.currentUserType = 'corp', // ✅ 기본값 추가
    this.fromPopup = false, // ✅ 기본값 false
  }) : super(key: key);

  @override
  _CorpProfileState createState() => _CorpProfileState();
}

class _CorpProfileState extends State<CorpProfile>
    with SingleTickerProviderStateMixin {
  bool isLoading = false;
  late String currentUserType;

  // 스크롤 관련 상태
  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  // 스켈레톤 UI 애니메이션 컨트롤러
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;

  Map<String, dynamic> basicInfo = {};
  Map<String, dynamic> companyInfo = {};
  Map<String, dynamic> intro = {};
  Map<String, dynamic> recruitmentInfo = {};
  Map<String, dynamic> keywordsInfo = {};
  Map<String, dynamic> corpTargetInfo = {};
  Map<String, dynamic> corpInfo = {}; // 업종, 직원수, 매출 정보

  // ✅ 사업자등록증 인증 상태
  int proofOk = 0;

  // 프로필 이미지 스와이프
  List<String> corpImages = []; // 이미지 URL 배열
  int _currentImageIndex = 0;
  final PageController _imagePageController = PageController();

  @override
  void initState() {
    super.initState();
    currentUserType = widget.currentUserType;

    // 스켈레톤 UI 애니메이션 컨트롤러 초기화
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(
        parent: _shimmerController,
        curve: Curves.easeInOut,
      ),
    );

    _scrollController.addListener(_handleScroll);

    fetchCorpData(widget.corpId);
  }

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
  void dispose() {
    _scrollController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  Future<void> fetchCorpData(String corpId) async {
    setState(() {
      isLoading = true;
    });

    final url = Uri.parse('${AppConfig.apiBaseUrl}/InquireCorp/$corpId');

    // corp_target 데이터를 별도로 가져오기
    Map<String, dynamic> corpTargetData = {};
    try {
      final corpTargetUrl =
          Uri.parse('${AppConfig.apiBaseUrl}/corp_target/$corpId');
      final corpTargetResponse = await http.get(corpTargetUrl);

      if (corpTargetResponse.statusCode == 200) {
        final corpTargetJson = jsonDecode(corpTargetResponse.body);
        if (corpTargetJson['success'] == true &&
            corpTargetJson['data'] != null) {
          corpTargetData = corpTargetJson['data'];
        }
      }
    } catch (e) {
    }

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          if (mounted) {
            setState(() {
              isLoading = false;
            });
          }
          return;
        }

        final jsonResult = jsonDecode(responseBody);

        if (jsonResult['success'] == true && jsonResult['data'] != null) {
          final data = jsonResult['data'] as Map<String, dynamic>;

          // 중첩된 데이터 구조 파싱
          final users = data['users'] ?? {};
          final corpIntroData = data['corp_intro'] ?? {};
          final jobPreferences = data['job_preferences'] ?? {};
          final userKeywords = data['user_keywords'] ?? {};

          // 기업 정보 (업종, 직원수, 매출) - corp_information 테이블에서 가져옴
          final corpInfoData = {
            'category': users['category'],
            'employee': users['employee'],
            'sales': users['sales'],
          };

          // 기업 소개
          Map<String, dynamic> foundIntro = {
            'corp_introduce': corpIntroData['corp_introduce'],
            'corp_different': corpIntroData['corp_different'],
          };

          // 키워드 파싱 (self_intro, self_intro2, self_intro3)
          Map<String, dynamic> parsedKeywordsInfo =
              Map<String, dynamic>.from(userKeywords);

          // mbti 파싱
          if (parsedKeywordsInfo['mbti'] != null) {
            if (parsedKeywordsInfo['mbti'] is String) {
              try {
                final decoded =
                    jsonDecode(parsedKeywordsInfo['mbti'] as String);
                parsedKeywordsInfo['mbti'] = decoded;
              } catch (e) {
                final strValue = parsedKeywordsInfo['mbti'].toString();
                if (strValue.isNotEmpty) {
                  parsedKeywordsInfo['mbti'] = strValue
                      .split(',')
                      .where((s) => s.trim().isNotEmpty)
                      .toList();
                } else {
                  parsedKeywordsInfo['mbti'] = null;
                }
              }
            }
          }

          // appeal_status 파싱
          if (parsedKeywordsInfo['appeal_status'] != null) {
            if (parsedKeywordsInfo['appeal_status'] is String) {
              try {
                final decoded =
                    jsonDecode(parsedKeywordsInfo['appeal_status'] as String);
                parsedKeywordsInfo['appeal_status'] = decoded;
              } catch (e) {
                final strValue = parsedKeywordsInfo['appeal_status'].toString();
                if (strValue.isNotEmpty) {
                  parsedKeywordsInfo['appeal_status'] = strValue
                      .split(',')
                      .where((s) => s.trim().isNotEmpty)
                      .toList();
                } else {
                  parsedKeywordsInfo['appeal_status'] = null;
                }
              }
            }
          }

          // 개인특성 데이터도 파싱
          [
            'smoke',
            'drunk',
            'religion',
            'specialty',
            'self_intro3',
            'job_experience'
          ].forEach((field) {
            if (parsedKeywordsInfo[field] != null) {
              // 이미 List인 경우 그대로 사용
              if (parsedKeywordsInfo[field] is List) {
                parsedKeywordsInfo[field] = parsedKeywordsInfo[field];
              } else if (parsedKeywordsInfo[field] is String) {
                final strValue = parsedKeywordsInfo[field].toString();
                if (strValue.isNotEmpty) {
                  try {
                    // JSON 배열 문자열인지 확인 (예: '["항목1", "항목2"]')
                    if (strValue.trim().startsWith('[') &&
                        strValue.trim().endsWith(']')) {
                      final decoded = jsonDecode(strValue);
                      if (decoded is List) {
                        parsedKeywordsInfo[field] =
                            decoded.map((e) => e.toString().trim()).toList();
                      } else {
                        parsedKeywordsInfo[field] = [decoded.toString()];
                      }
                    } else {
                      // 쉼표로 구분된 문자열인 경우
                      parsedKeywordsInfo[field] = strValue
                          .split(',')
                          .map((s) => s.trim())
                          .where((s) => s.isNotEmpty)
                          .toList();
                    }
                  } catch (e) {
                    // JSON 파싱 실패 시 쉼표로 분리
                    parsedKeywordsInfo[field] = strValue
                        .split(',')
                        .map((s) => s.trim())
                        .where((s) => s.isNotEmpty)
                        .toList();
                  }
                } else {
                  parsedKeywordsInfo[field] = null;
                }
              }
            }
          });

          // job_preferences에서 corp_target 필드들 추출
          Map<String, dynamic> corpTargetFromJobPrefs = {
            'work_positions': jobPreferences['work_positions'],
            'work_location': jobPreferences['work_location'],
            'work_days': jobPreferences['work_days'],
            'work_times': jobPreferences['work_times'],
            'work_holidays': jobPreferences['work_holidays'],
            'work_benefits': jobPreferences['work_benefits'],
            'nationality': jobPreferences['nationality'],
          };

          // 별도 API에서 가져온 데이터가 있으면 우선 사용, 없으면 job_preferences에서 사용
          final finalCorpTargetInfo = corpTargetData.isNotEmpty
              ? corpTargetData
              : corpTargetFromJobPrefs;

          // nationality 처리
          if (finalCorpTargetInfo['nationality']?.toString().isNotEmpty ==
              true) {
            jobPreferences['nationality'] = finalCorpTargetInfo['nationality'];
          }

          // 기업 이미지 배열 파싱
          final corpFilesList = (data['corp_files'] ?? []) as List<dynamic>;
          final parsedCorpImages = <String>[];

          for (var file in corpFilesList) {
            if (file is! Map) continue;
            final fileType = file['file_type']?.toString().toLowerCase();
            if (fileType == 'image') {
              final imageUrl = file['file_url']?.toString() ?? '';
              if (imageUrl.isNotEmpty) {
                parsedCorpImages.add(imageUrl);
              }
            }
          }

          // 메인 이미지가 있으면 배열 맨 앞에 추가
          final mainImageUrl = (users['corp_image'] ?? users['corp_logo'])?.toString() ?? '';
          if (mainImageUrl.isNotEmpty && !parsedCorpImages.contains(mainImageUrl)) {
            parsedCorpImages.insert(0, mainImageUrl);
          }

          if (mounted) {
            setState(() {
              basicInfo = users;
              companyInfo = users;
              intro = foundIntro;
              recruitmentInfo = jobPreferences;
              keywordsInfo = parsedKeywordsInfo;
              corpTargetInfo = finalCorpTargetInfo;
              corpInfo = corpInfoData;
              corpImages = parsedCorpImages;
              _currentImageIndex = 0;
              proofOk = users['proof_ok'] ?? 0; // ✅ 사업자등록증 인증 상태
              isLoading = false;
            });
          }
        } else {
          if (mounted) {
            setState(() {
              isLoading = false;
            });
          }
        }
      } else {
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }
    } catch (e, stackTrace) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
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
            return parsed.join(", ");
          }
        } catch (e) {
          // 파싱 실패 → 그냥 원본 문자열 반환
        }
      }
      // 쉼표로 구분된 문자열인지 확인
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

  /// 국적 코드를 한글로 변환
  String _convertNationalityToKorean(String code) {
    switch (code) {
      case '0':
        return '한국인';
      case '1':
        return '중국인';
      case '2':
        return '일본인';
      case '3':
        return '미국인';
      case '4':
        return '이외 국가';
      default:
        return code;
    }
  }

  /// 전화번호 포맷팅: 010-####-####
  String _formatPhoneNumber(dynamic phoneValue) {
    if (phoneValue == null) return '';
    String phone = phoneValue.toString();

    // 숫자만 추출
    phone = phone.replaceAll(RegExp(r'\D'), '');
    if (phone.length == 11) {
      return '${phone.substring(0, 3)}-${phone.substring(3, 7)}-${phone.substring(7, 11)}';
    } else if (phone.length == 10) {
      return '${phone.substring(0, 3)}-${phone.substring(3, 6)}-${phone.substring(6, 10)}';
    }
    return phoneValue.toString();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding + 50; // dynamicTopPadding + title area
    final double gradientTop = navHeight - 2; // 네비게이션 바와 약간 겹치도록 조정

    return Scaffold(
        bottomNavigationBar: BottomNavigationBarWidget(
          selectedMenu: 'MY',
          currentUserType: 'corp',
        ),
        backgroundColor: Colors.white,
        body: isLoading
            ? Center(
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: Lottie.asset(
                    'assets/lottie/loading_ui.json',
                    fit: BoxFit.contain,
                  ),
                ),
              )
            : Stack(
                children: [
                  // 스크롤 컨텐츠
                  Column(children: [
                    TopNavigationBarNomalFormInfo(
                      title: "내 정보",
                      currentUserType: 'corp',
                      isScrolled: _isScrolled,
                      onBack: () {
                        // ✅ 팝업에서 왔으면 홈 화면으로 이동
                        if (widget.fromPopup) {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => MatchCardAllListCorp(
                                corpId: widget.corpId,
                                title: '데일리',
                              ),
                            ),
                          );
                        } else {
                          Navigator.pop(context);
                        }
                      },
                    ),
                    Expanded(
                      child: isLoading
                          ? _buildSkeletonUI(context)
                          : SingleChildScrollView(
                              controller: _scrollController,
                              child: Column(
                                children: [
                                  _buildCorpImage(context),
                                  const SizedBox(height: 20),
                                  _buildCorpDetails(context),
                                ],
                              ),
                            ),
                    ),
                  ]),
                  // 그라데이션 오버레이 (스크롤 시에만 표시, 네비게이션 바 바로 아래)
                  if (_isScrolled)
                    Positioned(
                      top: gradientTop,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: Container(
                          height: 50,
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
                ],
              ));
  }

  Widget _buildCorpImage(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // 이미지 배열이 비어있으면 기본 아이콘 표시
    final hasImages = corpImages.isNotEmpty;

    return Stack(
      children: [
        Container(
          width: screenWidth,
          height: screenHeight * 0.4,
          color: Colors.grey[300],
          child: hasImages
              ? PageView.builder(
                  controller: _imagePageController,
                  itemCount: corpImages.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentImageIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    return WatermarkedNetworkImage(
                      imageUrl: corpImages[index],
                      width: screenWidth,
                      height: screenHeight * 0.4,
                      fit: BoxFit.cover,
                      errorWidget: Icon(
                        Icons.business,
                        size: screenWidth * 0.4,
                        color: Colors.grey,
                      ),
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
        // 우측 상단 수정 버튼
        Positioned(
          top: screenHeight * 0.02,
          right: screenWidth * 0.03,
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerImage(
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
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.edit, color: Color(0xFFEAB349), size: 20),
            ),
          ),
        ),
        // 이미지 인디케이터 (여러 장일 때만 표시)
        if (corpImages.length > 1)
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                corpImages.length,
                (index) => Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _currentImageIndex == index
                        ? const Color(0xFFEAB349)
                        : Colors.white.withOpacity(0.5),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCorpDetails(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ✅ [사업자등록증 인증] 버튼
          _buildProofButton(),
          const SizedBox(height: 20),

          // [기본 정보] - 수정 아이콘 없음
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
              _buildDetailRow(Icons.location_city, "주소",
                  _convertToDisplayString(basicInfo['address'])),
            ],
          ),
          const SizedBox(height: 30),

          // [코멘트] - 새로 추가
          _buildInfoSection(
            context,
            title: "코멘트",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputData(
                    corpId: widget.corpId,
                    initialStep: 0,
                    isEditMode: true,
                    existingData: {
                      'corp_introduce': intro['corp_introduce'] ?? '',
                      'corp_different': intro['corp_different'] ?? '',
                    },
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: _buildCommentChildren(),
          ),
          const SizedBox(height: 30),

          // [기업 소개]
          _buildInfoSection(
            context,
            title: "업체 소개 (필수)",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInput(
                    corpId: widget.corpId,
                    isEditMode: true,
                    existingData: {
                      'category': corpInfo['category'] ?? '',
                      'employee': corpInfo['employee'] ?? '',
                      'sales': corpInfo['sales'] ?? '',
                      'work_benefits': corpTargetInfo['work_benefits'] ?? '',
                      'work_holidays': corpTargetInfo['work_holidays'] ?? '',
                    },
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: _buildCorpIntroChildren(),
          ),
          const SizedBox(height: 30),

          // [비전과 분위기]
          _buildInfoSection(
            context,
            title: "비전과 분위기",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputKeyWordIntro(
                    isEditMode: true,
                    existingData: {
                      'self_intro': keywordsInfo['self_intro'] ?? '',
                      'self_intro2': keywordsInfo['self_intro2'] ?? '',
                    },
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: _buildVisionAndAtmosphereChildren(),
          ),
          const SizedBox(height: 30),

          // [지원자 기본 조건]
          _buildInfoSection(
            context,
            title: "지원자 기본 조건",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputTarget(
                    initialStep: 0,
                    isEditMode: true,
                    existingData: {
                      'gender': recruitmentInfo['gender'] ?? '',
                      'nationality': recruitmentInfo['nationality'] ?? '',
                      'work_types': recruitmentInfo['work_types'] ?? '',
                      'age': recruitmentInfo['age'] ?? '',
                    },
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: _buildBasicConditionsChildren(),
          ),
          const SizedBox(height: 30),

          // [구직 정보 및 조건]
          _buildInfoSection(
            context,
            title: "구직 정보 및 조건 (필수)",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputTarget2(
                    isEditMode: true,
                    existingData: {
                      'jobs': recruitmentInfo['jobs'] ?? '',
                      'work_positions': corpTargetInfo['work_positions'] ?? '',
                      'career': recruitmentInfo['career'] ?? '',
                      'period': recruitmentInfo['period'] ?? '',
                      'date': recruitmentInfo['date'] ?? '',
                      'pay': recruitmentInfo['pay'] ?? '',
                    },
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: _buildJobInfoChildren(),
          ),
          const SizedBox(height: 30),

          // [지원자 상세 근무 조건]
          _buildInfoSection(
            context,
            title: "지원자 상세 근무 조건 (필수)",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputKeyWord3(
                    isEditMode: true,
                    existingData: {
                      'work_location': corpTargetInfo['work_location'] ?? '',
                      'work_days': corpTargetInfo['work_days'] ?? '',
                      'date': recruitmentInfo['date'] ?? '',
                      'work_times': corpTargetInfo['work_times'] ?? '',
                      'job_experience': keywordsInfo['job_experience'] ?? '',
                    },
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: _buildDetailedWorkConditionsChildren(),
          ),
          const SizedBox(height: 30),

          // [우대 사항]
          _buildInfoSection(
            context,
            title: "우대 사항 (필수)",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CorpCareerInputKeyWord(
                    isEditMode: true,
                    existingData: {
                      'locations': recruitmentInfo['locations'] ?? '',
                      'job_experience': keywordsInfo['job_experience'] ?? '',
                      'mbti': keywordsInfo['mbti'] ?? '',
                      'appeal_status': keywordsInfo['appeal_status'] ?? '',
                      'self_intro3': keywordsInfo['self_intro3'] ?? '',
                      'specialty': keywordsInfo['specialty'] ?? '',
                    },
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: _buildPreferredConditionsChildren(),
          ),
          const SizedBox(height: 30),

          // [선택적 우대사항]
          _buildInfoSection(
            context,
            title: "선택적 우대사항",
            editRoute: '',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => corpCareerbasicState(
                    isEditMode: true,
                    existingData: {
                      'smoke': keywordsInfo['smoke'] ?? '',
                      'drunk': keywordsInfo['drunk'] ?? '',
                      'religion': keywordsInfo['religion'] ?? '',
                    },
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchCorpData(widget.corpId);
                }
              });
            },
            children: _buildOptionalPreferredConditionsChildren(),
          ),
          const SizedBox(height: 30),

          // [직잡 리뷰]
          _buildInfoSection(
            context,
            title: "직잡 리뷰",
            editRoute: '',
            showEditButton: false,
            children: [
              JobReviewSection(
                targetType: 'corp',
                targetId: widget.corpId,
              ),
            ],
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }

  /// ✅ 타이틀에서 "(필수)" 부분을 빨간색 작은 글씨로 분리
  List<TextSpan> _buildTitleSpans(String title) {
    if (title.contains('(필수)')) {
      final parts = title.split('(필수)');
      return [
        TextSpan(
          text: parts[0],
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFFEAB349),
          ),
        ),
        const TextSpan(
          text: '(필수)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.red,
          ),
        ),
        if (parts.length > 1 && parts[1].isNotEmpty)
          TextSpan(
            text: parts[1],
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFFEAB349),
            ),
          ),
      ];
    }
    return [
      TextSpan(
        text: title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Color(0xFFEAB349),
        ),
      ),
    ];
  }

  Widget _buildInfoSection(BuildContext context,
      {required String title,
      required String editRoute,
      required List<Widget> children,
      VoidCallback? onEdit,
      bool showEditButton = true}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color.fromARGB(255, 0, 0, 0).withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 3,
            offset: const Offset(0, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 섹션 헤더
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: const BoxDecoration(
              color: Colors.white,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // ✅ "(필수)" 부분을 빨간색 작은 글씨로 표시
                Text.rich(
                  TextSpan(
                    children: _buildTitleSpans(title),
                  ),
                ),
                if (showEditButton)
                  GestureDetector(
                    onTap:
                        onEdit ?? () => Navigator.pushNamed(context, editRoute),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color.fromARGB(255, 245, 245, 245),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.edit,
                          color: Color(0xFFEAB349), size: 18),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                for (int i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i < children.length - 1) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const SizedBox.shrink(); // 밑줄 삭제
  }

  Widget _buildDetailRow(IconData icon, String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: Color(0xFFEAB349),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  )),
              const SizedBox(height: 4),
              Text(value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
        (value == null || value.isEmpty) ? Colors.red : Colors.black54;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: Color(0xFFEAB349),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  )),
              const SizedBox(height: 4),
              Text(displayValue,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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

  /// ✅ 사업자등록증 인증 버튼
  Widget _buildProofButton() {
    // 색상 결정: 3개 일치 = 초록, 2개 일치 = 주황, 1개 이하 = 빨강
    Color buttonColor;
    String statusText;
    IconData statusIcon;

    if (proofOk >= 3) {
      buttonColor = Colors.green;
      statusText = '사업자등록증이 인증 되었습니다';
      statusIcon = Icons.verified;
    } else if (proofOk >= 2) {
      buttonColor = Colors.orange;
      statusText = '사업자등록증 부분 인증 (2/3 일치)';
      statusIcon = Icons.verified_outlined;
    } else {
      buttonColor = Colors.red;
      statusText = '사업자등록증 인증이 필요합니다';
      statusIcon = Icons.warning_amber_rounded;
    }

    return InkWell(
      onTap: () {
        // 인증이 완료된 경우 (proofOk >= 3) 클릭 시 아무 동작 안함 (또는 정보 표시)
        if (proofOk >= 3) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('사업자등록증이 이미 인증 되었습니다.')),
          );
          return;
        }

        // 인증 페이지로 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AccountCorpProof(
              isEditMode: true,
              corpId: widget.corpId,
              businessName: basicInfo['business_name']?.toString(),
              representativeName: basicInfo['representative_name']?.toString(),
              businessNumber: basicInfo['business_number']?.toString(),
            ),
          ),
        ).then((result) {
          // 결과가 반환되면 데이터 새로고침
          if (result != null) {
            // ✅ 반환된 proofOk 값으로 즉시 UI 업데이트
            if (result is int) {
              setState(() {
                proofOk = result;
              });
            }
            // ✅ 서버에서 전체 데이터도 새로고침
            fetchCorpData(widget.corpId);
          }
        });
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: buttonColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: buttonColor, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(
              statusIcon,
              color: buttonColor,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '사업자등록증',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: buttonColor,
                    ),
                  ),
                ],
              ),
            ),
            if (proofOk < 3)
              Icon(
                Icons.arrow_forward_ios,
                color: buttonColor,
                size: 18,
              ),
          ],
        ),
      ),
    );
  }

  /// 코멘트 children 빌드
  List<Widget> _buildCommentChildren() {
    List<Widget> children = [];
    children.add(_buildDetailRowWithFallback(
        Icons.comment,
        "우리 회사에 대해 한마디!",
        _convertToDisplayString(intro['corp_introduce']),
        "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.star, "우리 회사만의 장점",
        _convertToDisplayString(intro['corp_different']), "정보가 입력되지 않았습니다"));
    return children;
  }

  /// 기업 소개 children 빌드
  List<Widget> _buildCorpIntroChildren() {
    List<Widget> children = [];
    children.add(_buildDetailRowWithFallback(Icons.category, "업종",
        _convertToDisplayString(corpInfo['category']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.people, "직원수",
        _convertToDisplayString(corpInfo['employee']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.attach_money, "매출",
        _convertToDisplayString(corpInfo['sales']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(
        Icons.card_giftcard,
        "사내복지",
        _convertToDisplayString(corpTargetInfo['work_benefits']),
        "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(
        Icons.beach_access,
        "정기 휴무일",
        _convertToDisplayString(corpTargetInfo['work_holidays']),
        "정보가 입력되지 않았습니다"));
    return children;
  }

  /// 비전과 분위기 children 빌드
  List<Widget> _buildVisionAndAtmosphereChildren() {
    List<Widget> children = [];
    children.add(_buildDetailRowWithFallback(Icons.trending_up, "업체 방향",
        _convertToDisplayString(keywordsInfo['self_intro']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.people, "근무 환경",
        _convertToDisplayString(keywordsInfo['self_intro2']), "정보가 입력되지 않았습니다"));
    return children;
  }

  /// 지원자 기본 조건 children 빌드
  List<Widget> _buildBasicConditionsChildren() {
    List<Widget> children = [];
    children.add(_buildDetailRowWithFallback(Icons.person, "성별",
        _convertToDisplayString(recruitmentInfo['gender']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(
        Icons.public,
        "국적",
        recruitmentInfo['nationality'] != null
            ? _convertNationalityToKorean(recruitmentInfo['nationality'].toString())
            : null,
        "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.work, "고용 형태",
        _convertToDisplayString(recruitmentInfo['work_types']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.cake, "나이",
        _convertToDisplayString(recruitmentInfo['age']), "정보가 입력되지 않았습니다"));
    return children;
  }

  /// 구직 정보 및 조건 children 빌드
  List<Widget> _buildJobInfoChildren() {
    List<Widget> children = [];
    children.add(_buildDetailRowWithFallback(Icons.work_outline, "구인 직종",
        _convertToDisplayString(recruitmentInfo['jobs']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.work, "직책",
        _convertToDisplayString(corpTargetInfo['work_positions']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.badge, "경력 유무",
        _convertToDisplayString(recruitmentInfo['career']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.timelapse, "희망 재직 기간",
        _convertToDisplayString(recruitmentInfo['period']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.monetization_on, "희망 급여",
        _convertToDisplayString(recruitmentInfo['pay']), "정보가 입력되지 않았습니다"));
    return children;
  }

  /// 지원자 상세 근무 조건 children 빌드
  List<Widget> _buildDetailedWorkConditionsChildren() {
    List<Widget> children = [];
    children.add(_buildDetailRowWithFallback(
        Icons.location_on,
        "근무 형태",
        _convertToDisplayString(corpTargetInfo['work_location']),
        "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.date_range, "근무 일자",
        _convertToDisplayString(corpTargetInfo['work_days']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(Icons.calendar_today, "출근 가능 날짜",
        _convertToDisplayString(recruitmentInfo['date']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(
        Icons.access_time,
        "간주 근로 스케쥴",
        _convertToDisplayString(corpTargetInfo['work_times']),
        "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());
    children.add(_buildDetailRowWithFallback(
        Icons.history,
        "지원자의 경험",
        _convertToDisplayString(keywordsInfo['job_experience']),
        "정보가 입력되지 않았습니다"));
    return children;
  }

  /// 우대 사항 children 빌드
  List<Widget> _buildPreferredConditionsChildren() {
    List<Widget> children = [];

    // 주소
    children.add(_buildDetailRowWithFallback(Icons.location_on, "주소",
        _convertToDisplayString(recruitmentInfo['locations']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());

    // MBTI
    children.add(_buildDetailRowWithFallback(Icons.psychology, "MBTI",
        _convertToDisplayString(keywordsInfo['mbti']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());

    // 성격
    children.add(_buildDetailRowWithFallback(Icons.star, "성격",
        _convertToDisplayString(keywordsInfo['appeal_status']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());

    // 어떤 인재를 채용하고 싶나요?
    children.add(_buildDetailRowWithFallback(
        Icons.person_search,
        "어떤 인재를 채용하고 싶나요?",
        _convertToDisplayString(keywordsInfo['self_intro3']),
        "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());

    // 지원자의 어떤 부분에 높은 점수를 주고 싶나요?
    children.add(_buildDetailRowWithFallback(
        Icons.star_border,
        "지원자의 어떤 부분에 높은 점수를 주고 싶나요?",
        _convertToDisplayString(keywordsInfo['specialty']),
        "정보가 입력되지 않았습니다"));

    return children;
  }

  /// 선택적 우대사항 children 빌드
  List<Widget> _buildOptionalPreferredConditionsChildren() {
    List<Widget> children = [];

    // 흡연 여부
    children.add(_buildDetailRowWithFallback(Icons.smoking_rooms, "흡연 여부",
        _convertToDisplayString(keywordsInfo['smoke']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());

    // 음주 여부
    children.add(_buildDetailRowWithFallback(Icons.local_bar, "음주 여부",
        _convertToDisplayString(keywordsInfo['drunk']), "정보가 입력되지 않았습니다"));
    children.add(_buildDivider());

    // 종교
    children.add(_buildDetailRowWithFallback(Icons.church, "종교",
        _convertToDisplayString(keywordsInfo['religion']), "정보가 입력되지 않았습니다"));

    return children;
  }

  /// 스켈레톤 UI 빌드
  Widget _buildSkeletonUI(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Stack(
      children: [
        // 스켈레톤 UI 콘텐츠
        SingleChildScrollView(
          child: Column(
            children: [
              // 기업 이미지 스켈레톤
              _buildShimmerBox(width: screenWidth, height: screenHeight * 0.4),
              const SizedBox(height: 20),

              // 정보 섹션들 스켈레톤
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    _buildSkeletonInfoSection(),
                    const SizedBox(height: 30),
                    _buildSkeletonInfoSection(),
                    const SizedBox(height: 30),
                    _buildSkeletonInfoSection(),
                    const SizedBox(height: 30),
                    _buildSkeletonInfoSection(),
                    const SizedBox(height: 30),
                    _buildSkeletonInfoSection(),
                    const SizedBox(height: 50),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Lottie 로딩 애니메이션 오버레이
        Positioned.fill(
          child: Center(
            child: SizedBox(
              width: 80,
              height: 80,
              child: Lottie.asset(
                'assets/lottie/loading_ui.json',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 스켈레톤 정보 섹션
  Widget _buildSkeletonInfoSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color.fromARGB(255, 0, 0, 0).withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 3,
            offset: const Offset(0, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 섹션 헤더
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: const BoxDecoration(
              color: Colors.white,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildShimmerBox(width: 100, height: 20),
                _buildShimmerBox(width: 30, height: 30),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                for (int i = 0; i < 3; i++) ...[
                  _buildSkeletonDetailRow(),
                  if (i < 2) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 스켈레톤 상세 행
  Widget _buildSkeletonDetailRow() {
    return Row(
      children: [
        _buildShimmerBox(width: 44, height: 44),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildShimmerBox(width: 80, height: 18),
              const SizedBox(height: 4),
              _buildShimmerBox(width: 150, height: 16),
            ],
          ),
        ),
      ],
    );
  }

  /// Shimmer 효과를 가진 스켈레톤 박스
  Widget _buildShimmerBox({required double width, required double height}) {
    return AnimatedBuilder(
      animation: _shimmerAnimation,
      builder: (context, child) {
        final value = _shimmerAnimation.value;
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: [
                value - 0.3,
                value,
                value + 0.3,
              ].map((e) => e.clamp(0.0, 1.0)).toList(),
              colors: [
                Colors.grey[300]!,
                Colors.grey[200]!,
                Colors.grey[300]!,
              ],
            ),
          ),
        );
      },
    );
  }
}
