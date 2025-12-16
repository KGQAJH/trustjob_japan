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

class CorpProfile extends StatefulWidget {
  final String corpId;
  final String currentUserType; // ✅ 추가

  const CorpProfile({
    Key? key,
    required this.corpId,
    this.currentUserType = 'corp', // ✅ 기본값 추가
  }) : super(key: key);

  @override
  _CorpProfileState createState() => _CorpProfileState();
}

class _CorpProfileState extends State<CorpProfile>
    with SingleTickerProviderStateMixin {
  bool isLoading = false;
  late String currentUserType;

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

    fetchCorpData(widget.corpId);
  }

  @override
  void dispose() {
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
      debugPrint("⚠️ corp_target 데이터 로드 실패: $e");
    }

    try {
      final response = await http.get(url);
      debugPrint('📥 기업 데이터 조회 응답: ${response.statusCode}');

      if (response.statusCode == 200) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          debugPrint('⚠️ API 응답이 비어있음 - 기존 상태 유지');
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

          debugPrint('📷 기업 이미지 개수: ${parsedCorpImages.length}');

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
        debugPrint(
            '❌ API 응답 실패: statusCode=${response.statusCode}, body=${response.body}');
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }
    } catch (e, stackTrace) {
      debugPrint('❌ 기업 데이터 조회 오류: $e');
      debugPrint('❌ 스택 트레이스: $stackTrace');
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
            : Column(children: [
                TopNavigationBarNomalFormInfo(
                  title: "내 정보",
                  currentUserType: 'corp',
                  onBack: () => Navigator.pop(context),
                ),
                Expanded(
                  child: isLoading
                      ? _buildSkeletonUI(context)
                      : SingleChildScrollView(
                          child: Column(
                            children: [
                              _buildCorpImage(context),
                              const SizedBox(height: 20),
                              _buildCorpDetails(context),
                            ],
                          ),
                        ),
                ),
              ]));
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
              _buildDivider(),
              _buildDetailRow(Icons.category, "업종",
                  _convertToDisplayString(corpInfo['category'])),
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
            title: "기업 소개",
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
            title: "구직 정보 및 조건",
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
            title: "지원자 상세 근무 조건",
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
            title: "우대 사항",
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
                Text(title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFEAB349),
                    )),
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
        (value == null || value.isEmpty) ? Colors.grey[400] : Colors.black54;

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

  /// 코멘트 children 빌드
  List<Widget> _buildCommentChildren() {
    final hasInfo = (intro['corp_introduce'] != null &&
            intro['corp_introduce'].toString().isNotEmpty) ||
        (intro['corp_different'] != null &&
            intro['corp_different'].toString().isNotEmpty);

    if (!hasInfo) {
      return [
        _buildPlaceholderRow(
            Icons.comment, "코멘트가 없습니다", "수정하기를 눌러 코멘트를 추가해보세요"),
      ];
    }

    List<Widget> children = [];
    if (intro['corp_introduce'] != null &&
        intro['corp_introduce'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(
          Icons.comment,
          "우리 회사에 대해 한마디!",
          _convertToDisplayString(intro['corp_introduce']),
          "우리 회사에 대해 한마디! 미작성"));
    }
    if (intro['corp_introduce'] != null &&
        intro['corp_introduce'].toString().isNotEmpty &&
        intro['corp_different'] != null &&
        intro['corp_different'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (intro['corp_different'] != null &&
        intro['corp_different'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.star, "우리 회사만의 장점",
          _convertToDisplayString(intro['corp_different']), "우리 회사만의 장점 미작성"));
    }
    return children;
  }

  /// 기업 소개 children 빌드
  List<Widget> _buildCorpIntroChildren() {
    final hasInfo = (corpInfo['category'] != null &&
            corpInfo['category'].toString().isNotEmpty) ||
        (corpInfo['employee'] != null &&
            corpInfo['employee'].toString().isNotEmpty) ||
        (corpInfo['sales'] != null &&
            corpInfo['sales'].toString().isNotEmpty) ||
        (corpTargetInfo['work_benefits'] != null &&
            corpTargetInfo['work_benefits'].toString().isNotEmpty) ||
        (corpTargetInfo['work_holidays'] != null &&
            corpTargetInfo['work_holidays'].toString().isNotEmpty);

    if (!hasInfo) {
      return [
        _buildPlaceholderRow(
            Icons.description, "기업 소개가 없습니다", "수정하기를 눌러 소개를 추가해보세요"),
      ];
    }

    List<Widget> children = [];
    // 업종 추가
    if (corpInfo['category'] != null &&
        corpInfo['category'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.category, "업종",
          _convertToDisplayString(corpInfo['category']), "업종 미설정"));
    }
    if (corpInfo['category'] != null &&
        corpInfo['category'].toString().isNotEmpty &&
        corpInfo['employee'] != null &&
        corpInfo['employee'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (corpInfo['employee'] != null &&
        corpInfo['employee'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.people, "직원수",
          _convertToDisplayString(corpInfo['employee']), "직원수 미설정"));
    }
    if ((corpInfo['category'] != null &&
                corpInfo['category'].toString().isNotEmpty ||
            corpInfo['employee'] != null &&
                corpInfo['employee'].toString().isNotEmpty) &&
        corpInfo['sales'] != null &&
        corpInfo['sales'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (corpInfo['sales'] != null && corpInfo['sales'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.attach_money, "매출",
          _convertToDisplayString(corpInfo['sales']), "매출 미설정"));
    }
    if ((corpInfo['employee'] != null &&
                corpInfo['employee'].toString().isNotEmpty ||
            corpInfo['sales'] != null &&
                corpInfo['sales'].toString().isNotEmpty) &&
        corpTargetInfo['work_benefits'] != null &&
        corpTargetInfo['work_benefits'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (corpTargetInfo['work_benefits'] != null &&
        corpTargetInfo['work_benefits'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(
          Icons.card_giftcard,
          "사내복지",
          _convertToDisplayString(corpTargetInfo['work_benefits']),
          "사내복지 미설정"));
    }
    if ((corpInfo['employee'] != null &&
                corpInfo['employee'].toString().isNotEmpty ||
            corpInfo['sales'] != null &&
                corpInfo['sales'].toString().isNotEmpty ||
            corpTargetInfo['work_benefits'] != null &&
                corpTargetInfo['work_benefits'].toString().isNotEmpty) &&
        corpTargetInfo['work_holidays'] != null &&
        corpTargetInfo['work_holidays'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (corpTargetInfo['work_holidays'] != null &&
        corpTargetInfo['work_holidays'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(
          Icons.beach_access,
          "정기 휴무일",
          _convertToDisplayString(corpTargetInfo['work_holidays']),
          "정기 휴무일 미설정"));
    }
    return children;
  }

  /// 비전과 분위기 children 빌드
  List<Widget> _buildVisionAndAtmosphereChildren() {
    final hasInfo = (keywordsInfo['self_intro'] != null &&
            keywordsInfo['self_intro'].toString().isNotEmpty) ||
        (keywordsInfo['self_intro2'] != null &&
            keywordsInfo['self_intro2'].toString().isNotEmpty);

    if (!hasInfo) {
      return [
        _buildPlaceholderRow(
            Icons.trending_up, "비전과 분위기 정보가 없습니다", "수정하기를 눌러 정보를 추가해보세요"),
      ];
    }

    List<Widget> children = [];
    if (keywordsInfo['self_intro'] != null &&
        keywordsInfo['self_intro'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.trending_up, "기업 방향",
          _convertToDisplayString(keywordsInfo['self_intro']), "기업 방향 미작성"));
    }
    if (keywordsInfo['self_intro'] != null &&
        keywordsInfo['self_intro'].toString().isNotEmpty &&
        keywordsInfo['self_intro2'] != null &&
        keywordsInfo['self_intro2'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (keywordsInfo['self_intro2'] != null &&
        keywordsInfo['self_intro2'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.people, "근무 환경",
          _convertToDisplayString(keywordsInfo['self_intro2']), "근무 환경 미작성"));
    }
    return children;
  }

  /// 지원자 기본 조건 children 빌드
  List<Widget> _buildBasicConditionsChildren() {
    final hasInfo = (recruitmentInfo['gender'] != null &&
            recruitmentInfo['gender'].toString().isNotEmpty) ||
        (recruitmentInfo['nationality'] != null &&
            recruitmentInfo['nationality'].toString().isNotEmpty) ||
        (recruitmentInfo['work_types'] != null &&
            recruitmentInfo['work_types'].toString().isNotEmpty) ||
        (recruitmentInfo['age'] != null &&
            recruitmentInfo['age'].toString().isNotEmpty);

    if (!hasInfo) {
      return [
        _buildPlaceholderRow(
            Icons.person, "지원자 기본 조건이 없습니다", "수정하기를 눌러 조건을 추가해보세요"),
      ];
    }

    List<Widget> children = [];
    if (recruitmentInfo['gender'] != null &&
        recruitmentInfo['gender'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.person, "성별",
          _convertToDisplayString(recruitmentInfo['gender']), "성별 미설정"));
    }
    if (recruitmentInfo['gender'] != null &&
        recruitmentInfo['gender'].toString().isNotEmpty &&
        recruitmentInfo['nationality'] != null &&
        recruitmentInfo['nationality'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (recruitmentInfo['nationality'] != null &&
        recruitmentInfo['nationality'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(
          Icons.public,
          "국적",
          _convertNationalityToKorean(
              recruitmentInfo['nationality'].toString()),
          "국적 미설정"));
    }
    // 고용 형태 추가
    if ((recruitmentInfo['gender'] != null &&
                recruitmentInfo['gender'].toString().isNotEmpty ||
            recruitmentInfo['nationality'] != null &&
                recruitmentInfo['nationality'].toString().isNotEmpty) &&
        recruitmentInfo['work_types'] != null &&
        recruitmentInfo['work_types'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (recruitmentInfo['work_types'] != null &&
        recruitmentInfo['work_types'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.work, "고용 형태",
          _convertToDisplayString(recruitmentInfo['work_types']), "고용 형태 미설정"));
    }
    if ((recruitmentInfo['gender'] != null &&
                recruitmentInfo['gender'].toString().isNotEmpty ||
            recruitmentInfo['nationality'] != null &&
                recruitmentInfo['nationality'].toString().isNotEmpty ||
            recruitmentInfo['work_types'] != null &&
                recruitmentInfo['work_types'].toString().isNotEmpty) &&
        recruitmentInfo['age'] != null &&
        recruitmentInfo['age'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (recruitmentInfo['age'] != null &&
        recruitmentInfo['age'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.cake, "나이",
          _convertToDisplayString(recruitmentInfo['age']), "나이 미설정"));
    }
    return children;
  }

  /// 구직 정보 및 조건 children 빌드
  List<Widget> _buildJobInfoChildren() {
    final hasInfo = (recruitmentInfo['jobs'] != null &&
            recruitmentInfo['jobs'].toString().isNotEmpty) ||
        (corpTargetInfo['work_positions'] != null &&
            corpTargetInfo['work_positions'].toString().isNotEmpty) ||
        (recruitmentInfo['career'] != null &&
            recruitmentInfo['career'].toString().isNotEmpty) ||
        (recruitmentInfo['period'] != null &&
            recruitmentInfo['period'].toString().isNotEmpty) ||
        (recruitmentInfo['pay'] != null &&
            recruitmentInfo['pay'].toString().isNotEmpty);

    if (!hasInfo) {
      return [
        _buildPlaceholderRow(
            Icons.work, "구직 정보 및 조건이 없습니다", "수정하기를 눌러 조건을 추가해보세요"),
      ];
    }

    List<Widget> children = [];
    if (recruitmentInfo['jobs'] != null &&
        recruitmentInfo['jobs'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.work_outline, "구인 직종",
          _convertToDisplayString(recruitmentInfo['jobs']), "구인 직종 미설정"));
    }
    if (recruitmentInfo['jobs'] != null &&
        recruitmentInfo['jobs'].toString().isNotEmpty &&
        corpTargetInfo['work_positions'] != null &&
        corpTargetInfo['work_positions'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (corpTargetInfo['work_positions'] != null &&
        corpTargetInfo['work_positions'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.work, "직책",
          _convertToDisplayString(corpTargetInfo['work_positions']), "직책 미설정"));
    }
    if ((recruitmentInfo['jobs'] != null &&
                recruitmentInfo['jobs'].toString().isNotEmpty ||
            corpTargetInfo['work_positions'] != null &&
                corpTargetInfo['work_positions'].toString().isNotEmpty) &&
        recruitmentInfo['career'] != null &&
        recruitmentInfo['career'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (recruitmentInfo['career'] != null &&
        recruitmentInfo['career'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.badge, "경력 유무",
          _convertToDisplayString(recruitmentInfo['career']), "경력 유무 미설정"));
    }
    if ((recruitmentInfo['jobs'] != null &&
                recruitmentInfo['jobs'].toString().isNotEmpty ||
            corpTargetInfo['work_positions'] != null &&
                corpTargetInfo['work_positions'].toString().isNotEmpty ||
            recruitmentInfo['career'] != null &&
                recruitmentInfo['career'].toString().isNotEmpty) &&
        recruitmentInfo['period'] != null &&
        recruitmentInfo['period'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (recruitmentInfo['period'] != null &&
        recruitmentInfo['period'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.timelapse, "희망 재직 기간",
          _convertToDisplayString(recruitmentInfo['period']), "희망 재직 기간 미설정"));
    }
    if ((recruitmentInfo['jobs'] != null &&
                recruitmentInfo['jobs'].toString().isNotEmpty ||
            corpTargetInfo['work_positions'] != null &&
                corpTargetInfo['work_positions'].toString().isNotEmpty ||
            recruitmentInfo['career'] != null &&
                recruitmentInfo['career'].toString().isNotEmpty ||
            recruitmentInfo['period'] != null &&
                recruitmentInfo['period'].toString().isNotEmpty) &&
        recruitmentInfo['pay'] != null &&
        recruitmentInfo['pay'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (recruitmentInfo['pay'] != null &&
        recruitmentInfo['pay'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.monetization_on, "희망 급여",
          _convertToDisplayString(recruitmentInfo['pay']), "희망 급여 미설정"));
    }
    return children;
  }

  /// 지원자 상세 근무 조건 children 빌드
  List<Widget> _buildDetailedWorkConditionsChildren() {
    final hasJobExperience = keywordsInfo['job_experience'] != null &&
        (keywordsInfo['job_experience'] is List
            ? (keywordsInfo['job_experience'] as List).isNotEmpty
            : keywordsInfo['job_experience'].toString().isNotEmpty);

    final hasInfo = (corpTargetInfo['work_location'] != null &&
            corpTargetInfo['work_location'].toString().isNotEmpty) ||
        (corpTargetInfo['work_days'] != null &&
            corpTargetInfo['work_days'].toString().isNotEmpty) ||
        (recruitmentInfo['date'] != null &&
            recruitmentInfo['date'].toString().isNotEmpty) ||
        (corpTargetInfo['work_times'] != null &&
            corpTargetInfo['work_times'].toString().isNotEmpty) ||
        hasJobExperience;

    if (!hasInfo) {
      return [
        _buildPlaceholderRow(
            Icons.work, "지원자 상세 근무 조건이 없습니다", "수정하기를 눌러 조건을 추가해보세요"),
      ];
    }

    List<Widget> children = [];
    if (corpTargetInfo['work_location'] != null &&
        corpTargetInfo['work_location'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(
          Icons.location_on,
          "근무 형태",
          _convertToDisplayString(corpTargetInfo['work_location']),
          "근무 형태 미설정"));
    }
    if (corpTargetInfo['work_location'] != null &&
        corpTargetInfo['work_location'].toString().isNotEmpty &&
        corpTargetInfo['work_days'] != null &&
        corpTargetInfo['work_days'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (corpTargetInfo['work_days'] != null &&
        corpTargetInfo['work_days'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.date_range, "근무 일자",
          _convertToDisplayString(corpTargetInfo['work_days']), "근무 일자 미설정"));
    }
    if ((corpTargetInfo['work_location'] != null &&
                corpTargetInfo['work_location'].toString().isNotEmpty ||
            corpTargetInfo['work_days'] != null &&
                corpTargetInfo['work_days'].toString().isNotEmpty) &&
        recruitmentInfo['date'] != null &&
        recruitmentInfo['date'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (recruitmentInfo['date'] != null &&
        recruitmentInfo['date'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.calendar_today, "출근 가능 날짜",
          _convertToDisplayString(recruitmentInfo['date']), "출근 가능 날짜 미설정"));
    }
    if ((corpTargetInfo['work_location'] != null &&
                corpTargetInfo['work_location'].toString().isNotEmpty ||
            corpTargetInfo['work_days'] != null &&
                corpTargetInfo['work_days'].toString().isNotEmpty ||
            recruitmentInfo['date'] != null &&
                recruitmentInfo['date'].toString().isNotEmpty) &&
        corpTargetInfo['work_times'] != null &&
        corpTargetInfo['work_times'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (corpTargetInfo['work_times'] != null &&
        corpTargetInfo['work_times'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(
          Icons.access_time,
          "간주 근로 스케쥴",
          _convertToDisplayString(corpTargetInfo['work_times']),
          "간주 근로 스케쥴 미설정"));
    }
    // 지원자의 경험 추가
    if ((corpTargetInfo['work_location'] != null &&
                corpTargetInfo['work_location'].toString().isNotEmpty ||
            corpTargetInfo['work_days'] != null &&
                corpTargetInfo['work_days'].toString().isNotEmpty ||
            recruitmentInfo['date'] != null &&
                recruitmentInfo['date'].toString().isNotEmpty ||
            corpTargetInfo['work_times'] != null &&
                corpTargetInfo['work_times'].toString().isNotEmpty) &&
        hasJobExperience) {
      children.add(_buildDivider());
    }
    if (hasJobExperience) {
      children.add(_buildDetailRowWithFallback(
          Icons.history,
          "지원자의 경험",
          _convertToDisplayString(keywordsInfo['job_experience']),
          "지원자의 경험 미설정"));
    }
    return children;
  }

  /// 우대 사항 children 빌드
  List<Widget> _buildPreferredConditionsChildren() {
    final hasInfo = (recruitmentInfo['locations'] != null &&
            recruitmentInfo['locations'].toString().isNotEmpty) ||
        (keywordsInfo['mbti'] != null &&
            (keywordsInfo['mbti'] is List
                ? (keywordsInfo['mbti'] as List).isNotEmpty
                : keywordsInfo['mbti'].toString().isNotEmpty)) ||
        (keywordsInfo['appeal_status'] != null &&
            (keywordsInfo['appeal_status'] is List
                ? (keywordsInfo['appeal_status'] as List).isNotEmpty
                : keywordsInfo['appeal_status'].toString().isNotEmpty)) ||
        (keywordsInfo['self_intro3'] != null &&
            keywordsInfo['self_intro3'].toString().isNotEmpty) ||
        (keywordsInfo['specialty'] != null &&
            (keywordsInfo['specialty'] is List
                ? (keywordsInfo['specialty'] as List).isNotEmpty
                : keywordsInfo['specialty'].toString().isNotEmpty));

    if (!hasInfo) {
      return [
        _buildPlaceholderRow(Icons.star, "우대 사항이 없습니다", "수정하기를 눌러 사항을 추가해보세요"),
      ];
    }

    List<Widget> children = [];
    // 주소를 우대사항 첫 번째로 이동
    if (recruitmentInfo['locations'] != null &&
        recruitmentInfo['locations'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(Icons.location_on, "주소",
          _convertToDisplayString(recruitmentInfo['locations']), "주소 미설정"));
    }
    if (recruitmentInfo['locations'] != null &&
        recruitmentInfo['locations'].toString().isNotEmpty &&
        keywordsInfo['mbti'] != null &&
        (keywordsInfo['mbti'] is List
            ? (keywordsInfo['mbti'] as List).isNotEmpty
            : keywordsInfo['mbti'].toString().isNotEmpty)) {
      children.add(_buildDivider());
    }
    if (keywordsInfo['mbti'] != null) {
      final mbtiValue = keywordsInfo['mbti'];
      final hasMbti = mbtiValue is List
          ? mbtiValue.isNotEmpty
          : mbtiValue.toString().isNotEmpty;
      if (hasMbti) {
        children.add(_buildDetailRowWithFallback(Icons.psychology, "MBTI",
            _convertToDisplayString(keywordsInfo['mbti']), "MBTI 미설정"));
      }
    }
    if (keywordsInfo['mbti'] != null &&
        (keywordsInfo['mbti'] is List
            ? (keywordsInfo['mbti'] as List).isNotEmpty
            : keywordsInfo['mbti'].toString().isNotEmpty) &&
        keywordsInfo['appeal_status'] != null &&
        (keywordsInfo['appeal_status'] is List
            ? (keywordsInfo['appeal_status'] as List).isNotEmpty
            : keywordsInfo['appeal_status'].toString().isNotEmpty)) {
      children.add(_buildDivider());
    }
    if (keywordsInfo['appeal_status'] != null) {
      final appealValue = keywordsInfo['appeal_status'];
      final hasAppeal = appealValue is List
          ? appealValue.isNotEmpty
          : appealValue.toString().isNotEmpty;
      if (hasAppeal) {
        children.add(_buildDetailRowWithFallback(Icons.star, "성격",
            _convertToDisplayString(keywordsInfo['appeal_status']), "성격 미설정"));
      }
    }
    if ((keywordsInfo['mbti'] != null &&
                (keywordsInfo['mbti'] is List
                    ? (keywordsInfo['mbti'] as List).isNotEmpty
                    : keywordsInfo['mbti'].toString().isNotEmpty) ||
            keywordsInfo['appeal_status'] != null &&
                (keywordsInfo['appeal_status'] is List
                    ? (keywordsInfo['appeal_status'] as List).isNotEmpty
                    : keywordsInfo['appeal_status'].toString().isNotEmpty)) &&
        keywordsInfo['self_intro3'] != null &&
        keywordsInfo['self_intro3'].toString().isNotEmpty) {
      children.add(_buildDivider());
    }
    if (keywordsInfo['self_intro3'] != null &&
        keywordsInfo['self_intro3'].toString().isNotEmpty) {
      children.add(_buildDetailRowWithFallback(
          Icons.person_search,
          "어떤 인재를 채용하고 싶나요?",
          _convertToDisplayString(keywordsInfo['self_intro3']),
          "어떤 인재를 채용하고 싶나요? 미작성"));
    }
    if ((keywordsInfo['mbti'] != null &&
                (keywordsInfo['mbti'] is List
                    ? (keywordsInfo['mbti'] as List).isNotEmpty
                    : keywordsInfo['mbti'].toString().isNotEmpty) ||
            keywordsInfo['appeal_status'] != null &&
                (keywordsInfo['appeal_status'] is List
                    ? (keywordsInfo['appeal_status'] as List).isNotEmpty
                    : keywordsInfo['appeal_status'].toString().isNotEmpty) ||
            keywordsInfo['self_intro3'] != null &&
                keywordsInfo['self_intro3'].toString().isNotEmpty) &&
        keywordsInfo['specialty'] != null &&
        (keywordsInfo['specialty'] is List
            ? (keywordsInfo['specialty'] as List).isNotEmpty
            : keywordsInfo['specialty'].toString().isNotEmpty)) {
      children.add(_buildDivider());
    }
    if (keywordsInfo['specialty'] != null) {
      final specialtyValue = keywordsInfo['specialty'];
      final hasSpecialty = specialtyValue is List
          ? specialtyValue.isNotEmpty
          : specialtyValue.toString().isNotEmpty;
      if (hasSpecialty) {
        children.add(_buildDetailRowWithFallback(
            Icons.star_border,
            "지원자의 어떤 부분에 높은 점수를 주고 싶나요?",
            _convertToDisplayString(keywordsInfo['specialty']),
            "지원자의 어떤 부분에 높은 점수를 주고 싶나요? 미설정"));
      }
    }
    return children;
  }

  /// 선택적 우대사항 children 빌드
  List<Widget> _buildOptionalPreferredConditionsChildren() {
    final hasInfo = (keywordsInfo['smoke'] != null &&
            (keywordsInfo['smoke'] is List
                ? (keywordsInfo['smoke'] as List).isNotEmpty
                : keywordsInfo['smoke'].toString().isNotEmpty)) ||
        (keywordsInfo['drunk'] != null &&
            (keywordsInfo['drunk'] is List
                ? (keywordsInfo['drunk'] as List).isNotEmpty
                : keywordsInfo['drunk'].toString().isNotEmpty)) ||
        (keywordsInfo['religion'] != null &&
            (keywordsInfo['religion'] is List
                ? (keywordsInfo['religion'] as List).isNotEmpty
                : keywordsInfo['religion'].toString().isNotEmpty));

    if (!hasInfo) {
      return [
        _buildPlaceholderRow(
            Icons.info, "선택적 우대사항이 없습니다", "수정하기를 눌러 사항을 추가해보세요"),
      ];
    }

    List<Widget> children = [];
    if (keywordsInfo['smoke'] != null) {
      final smokeValue = keywordsInfo['smoke'];
      final hasSmoke = smokeValue is List
          ? smokeValue.isNotEmpty
          : smokeValue.toString().isNotEmpty;
      if (hasSmoke) {
        children.add(_buildDetailRowWithFallback(Icons.smoking_rooms, "흡연 여부",
            _convertToDisplayString(keywordsInfo['smoke']), "흡연 여부 미설정"));
      }
    }
    if (keywordsInfo['smoke'] != null &&
        (keywordsInfo['smoke'] is List
            ? (keywordsInfo['smoke'] as List).isNotEmpty
            : keywordsInfo['smoke'].toString().isNotEmpty) &&
        keywordsInfo['drunk'] != null &&
        (keywordsInfo['drunk'] is List
            ? (keywordsInfo['drunk'] as List).isNotEmpty
            : keywordsInfo['drunk'].toString().isNotEmpty)) {
      children.add(_buildDivider());
    }
    if (keywordsInfo['drunk'] != null) {
      final drunkValue = keywordsInfo['drunk'];
      final hasDrunk = drunkValue is List
          ? drunkValue.isNotEmpty
          : drunkValue.toString().isNotEmpty;
      if (hasDrunk) {
        children.add(_buildDetailRowWithFallback(Icons.local_bar, "음주 여부",
            _convertToDisplayString(keywordsInfo['drunk']), "음주 여부 미설정"));
      }
    }
    if ((keywordsInfo['smoke'] != null &&
                (keywordsInfo['smoke'] is List
                    ? (keywordsInfo['smoke'] as List).isNotEmpty
                    : keywordsInfo['smoke'].toString().isNotEmpty) ||
            keywordsInfo['drunk'] != null &&
                (keywordsInfo['drunk'] is List
                    ? (keywordsInfo['drunk'] as List).isNotEmpty
                    : keywordsInfo['drunk'].toString().isNotEmpty)) &&
        keywordsInfo['religion'] != null &&
        (keywordsInfo['religion'] is List
            ? (keywordsInfo['religion'] as List).isNotEmpty
            : keywordsInfo['religion'].toString().isNotEmpty)) {
      children.add(_buildDivider());
    }
    if (keywordsInfo['religion'] != null) {
      final religionValue = keywordsInfo['religion'];
      final hasReligion = religionValue is List
          ? religionValue.isNotEmpty
          : religionValue.toString().isNotEmpty;
      if (hasReligion) {
        children.add(_buildDetailRowWithFallback(Icons.church, "종교",
            _convertToDisplayString(keywordsInfo['religion']), "종교 미설정"));
      }
    }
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
