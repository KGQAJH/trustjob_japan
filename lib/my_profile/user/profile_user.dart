import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form_info.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import '../../components/bottom_nv.dart';
import 'package:flutter_svg/flutter_svg.dart'; // ⬅️ 추가
import '../../components/watermarked_image.dart';
import '../../input_data/user/1_input_school.dart';
import '../../input_data/user/2_input_career.dart';
import '../../input_data/user/3_select_job_category.dart';
import '../../input_data/user/4_select_work_type.dart';
import '../../input_data/user/5_select_personality.dart';
import '../../input_data/user/6_input_self_introduce.dart';
import '../../input_data/user/7_select_additional_data_etc.dart';
import '../../input_data/user/0_upload_shape.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../../widgets/job_review_section.dart'; // ✅ 리뷰 섹션 추가
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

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
  // TabController 제거 - 탭 UI 없앰
  late String currentUserType;
  bool isNavigatingToHrm = false;
  
  // 스켈레톤 UI 애니메이션 컨트롤러
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;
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
  
  // 파일 데이터
  String? shortformUrl; // 숏폼 URL
  List<Map<String, dynamic>> graduationFiles = []; // 졸업 증명서 (최대 1개)
  List<Map<String, dynamic>> certificateFiles = []; // 자격증 (최대 3개)
  List<Map<String, dynamic>> portfolioFiles = []; // 포트폴리오 (최대 3개)

  // 프로필 이미지 스와이프
  List<String> userImages = []; // 이미지 URL 배열
  int _currentImageIndex = 0;
  final PageController _imagePageController = PageController();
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
    setState(() {
      isLoading = true;
    });
    
    final url = Uri.parse('${AppConfig.apiBaseUrl}/InquireUser/$userId');
    try {
      final response = await http.get(url);
      debugPrint('📥 사용자 데이터 조회 응답: ${response.statusCode}');
      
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
        debugPrint('📊 API 응답 구조: success=${jsonResult['success']}, data=${jsonResult['data'] != null ? "있음" : "null"}');
        
        if (jsonResult['success'] == true && jsonResult['data'] != null) {
          final data = jsonResult['data'] as Map<String, dynamic>;
          
          debugPrint('📊 받은 데이터 구조:');
          debugPrint('  - user_career: ${data['user_career']?.length ?? 0}개 (타입: ${data['user_career']?.runtimeType ?? "null"})');
          debugPrint('  - job_preferences: ${data['job_preferences']} (타입: ${data['job_preferences']?.runtimeType ?? "null"})');
          debugPrint('  - user_keywords: ${data['user_keywords']} (타입: ${data['user_keywords']?.runtimeType ?? "null"})');
          
          // 경력 삭제 후 데이터 확인용 상세 로그
          debugPrint('🔍 [상세 데이터 확인]');
          debugPrint('  - job_preferences 전체: ${jsonEncode(data['job_preferences'])}');
          debugPrint('  - user_keywords 전체: ${jsonEncode(data['user_keywords'])}');

          // setState() 밖에서 무거운 데이터 파싱 작업 수행
          final parsedBasicInfo = (data['users'] != null && data['users'] is Map)
              ? Map<String, dynamic>.from(data['users'] as Map)
              : <String, dynamic>{};
          
          // 학력 → 배열 → 첫번째 데이터로
          var educationList = data['user_education'] ?? [];
          if (educationList is! List) {
            educationList = [];
          }
          final parsedEducationInfo = educationList.isNotEmpty ? Map<String, dynamic>.from(educationList[0] as Map) : <String, dynamic>{};

          // 경력 → 배열 → 전체 데이터로 (다중 경력 지원)
          var careerListRaw = data['user_career'] ?? [];
          if (careerListRaw is! List) {
            careerListRaw = [];
          }
          final parsedCareerList = careerListRaw
              .map((item) => item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{})
              .toList();
          final parsedCareerInfo = parsedCareerList.isNotEmpty ? parsedCareerList[0] : <String, dynamic>{};

          // 채용조건 파싱 (null이거나 빈 객체일 수 있음)
          final rawRecruitment = data['job_preferences'];
          final parsedRecruitmentInfo = (rawRecruitment != null && rawRecruitment is Map<String, dynamic>)
              ? Map<String, dynamic>.from(rawRecruitment)
              : <String, dynamic>{};
          
          debugPrint('📊 채용조건 원본: $rawRecruitment');
          debugPrint('📊 채용조건 파싱: $parsedRecruitmentInfo');
          debugPrint('📊 채용조건 파싱 isEmpty: ${parsedRecruitmentInfo.isEmpty}');
          debugPrint('📊 채용조건 파싱 keys: ${parsedRecruitmentInfo.keys.toList()}');
          
          // keywordsInfo 파싱 (setState 밖에서 처리)
          final rawKeywords = data['user_keywords'];
          Map<String, dynamic> parsedKeywordsInfo = (rawKeywords != null && rawKeywords is Map<String, dynamic>)
              ? Map<String, dynamic>.from(rawKeywords)
              : <String, dynamic>{};
          
          debugPrint('📊 키워드 원본: $rawKeywords');
          debugPrint('📊 키워드 파싱 (초기): $parsedKeywordsInfo');
          debugPrint('📊 키워드 파싱 (초기) isEmpty: ${parsedKeywordsInfo.isEmpty}');
          debugPrint('📊 키워드 파싱 (초기) length: ${parsedKeywordsInfo.length}');
          debugPrint('📊 키워드 파싱 (초기) keys: ${parsedKeywordsInfo.keys.toList()}');
          
          // job_experience 파싱
          if (parsedKeywordsInfo['job_experience'] != null) {
            if (parsedKeywordsInfo['job_experience'] is String) {
              try {
                final decoded = jsonDecode(parsedKeywordsInfo['job_experience'] as String);
                parsedKeywordsInfo['job_experience'] = decoded;
              } catch (e) {
                final strValue = parsedKeywordsInfo['job_experience'].toString();
                if (strValue.isNotEmpty) {
                  parsedKeywordsInfo['job_experience'] = strValue
                      .split(',')
                      .where((s) => s.trim().isNotEmpty)
                      .toList();
                } else {
                  parsedKeywordsInfo['job_experience'] = null;
                }
              }
            }
          }
          
          // mbti 파싱
          if (parsedKeywordsInfo['mbti'] != null) {
            if (parsedKeywordsInfo['mbti'] is String) {
              try {
                final decoded = jsonDecode(parsedKeywordsInfo['mbti'] as String);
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
                final decoded = jsonDecode(parsedKeywordsInfo['appeal_status'] as String);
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

          // 개인특성 데이터도 파싱 (쉼표로 구분된 문자열)
          ['smoke', 'drunk', 'religion', 'specialty'].forEach((field) {
            if (parsedKeywordsInfo[field] != null && parsedKeywordsInfo[field] is String) {
              final strValue = parsedKeywordsInfo[field].toString();
              if (strValue.isNotEmpty) {
                try {
                  parsedKeywordsInfo[field] = jsonDecode(strValue);
                } catch (e) {
                  parsedKeywordsInfo[field] = strValue
                      .split(',')
                      .where((s) => s.trim().isNotEmpty)
                      .toList();
                }
              } else {
                parsedKeywordsInfo[field] = null;
              }
            }
          });

          // 개인 특성 정보 (흡연, 음주, 종교, 특기)
          final parsedPersonalInfo = {
            'smoke': parsedKeywordsInfo['smoke'],
            'drunk': parsedKeywordsInfo['drunk'],
            'religion': parsedKeywordsInfo['religion'],
            'specialty': parsedKeywordsInfo['specialty'],
          };

          // 확장 자기소개
          final parsedExtendedIntroInfo = {
            'self_intro': parsedKeywordsInfo['self_intro'],
            'self_intro2': parsedKeywordsInfo['self_intro2'],
            'self_intro3': parsedKeywordsInfo['self_intro3'],
          };

          final parsedBadgeInfo = data;
          final parsedBadgeAssets = _determineBadges(parsedBadgeInfo);
          
          // 파일 데이터 파싱
          final parsedShortformUrl = data['shortform_url']?.toString();
          final userFilesList = (data['user_files'] ?? []) as List<dynamic>;
          
          final parsedGraduationFiles = <Map<String, dynamic>>[];
          final parsedCertificateFiles = <Map<String, dynamic>>[];
          final parsedPortfolioFiles = <Map<String, dynamic>>[];
          final parsedUserImages = <String>[]; // 프로필 이미지 배열

          for (var file in userFilesList) {
            if (file is! Map) continue;
            final fileType = file['file_type']?.toString().toLowerCase();
            final fileData = Map<String, dynamic>.from(file);

            if (fileType == 'tax' || fileType == 'education') {
              parsedGraduationFiles.add(fileData);
            } else if (fileType == 'certificate' || fileType == 'employment') {
              parsedCertificateFiles.add(fileData);
            } else if (fileType == 'portfolio') {
              parsedPortfolioFiles.add(fileData);
            } else if (fileType == 'image') {
              // 프로필 이미지 URL 추출 (compressed_s3_url 우선, 없으면 original_s3_url)
              final imageUrl = (file['compressed_s3_url'] ?? file['original_s3_url'] ?? file['file_url'])?.toString() ?? '';
              if (imageUrl.isNotEmpty) {
                parsedUserImages.add(imageUrl);
              }
            }
          }

          // 메인 이미지가 있으면 배열 맨 앞에 추가
          final mainImageUrl = parsedBasicInfo['user_image']?.toString() ?? '';
          if (mainImageUrl.isNotEmpty && !parsedUserImages.contains(mainImageUrl)) {
            parsedUserImages.insert(0, mainImageUrl);
          }

          debugPrint('📷 프로필 이미지 개수: ${parsedUserImages.length}');

          // 파싱 완료 후 최종 체크
          debugPrint('📊 키워드 파싱 (최종): $parsedKeywordsInfo');
          debugPrint('📊 키워드 파싱 (최종) isEmpty: ${parsedKeywordsInfo.isEmpty}');
          debugPrint('📊 키워드 파싱 (최종) length: ${parsedKeywordsInfo.length}');
          debugPrint('📊 키워드 파싱 (최종) keys: ${parsedKeywordsInfo.keys.toList()}');

          // 파싱 완료 후 setState()에서 상태만 업데이트
          if (mounted) {
            // setState 전에 체크 (파싱된 데이터로)
            debugPrint('🔍 setState 전 체크:');
            debugPrint('  - parsedKeywordsInfo: $parsedKeywordsInfo');
            debugPrint('  - parsedKeywordsInfo.isEmpty: ${parsedKeywordsInfo.isEmpty}');
            debugPrint('  - parsedKeywordsInfo.length: ${parsedKeywordsInfo.length}');
            debugPrint('  - parsedKeywordsInfo.keys: ${parsedKeywordsInfo.keys.toList()}');
            debugPrint('  - _hasKeywordsInfo(parsedKeywordsInfo): ${_hasKeywordsInfo(parsedKeywordsInfo)}');
            
            // setState 내부에서 직접 할당
            setState(() {
              basicInfo = parsedBasicInfo;
              educationInfo = parsedEducationInfo;
              careerList = parsedCareerList;
              careerInfo = parsedCareerInfo;
              recruitmentInfo = parsedRecruitmentInfo;
              keywordsInfo = Map<String, dynamic>.from(parsedKeywordsInfo); // 명시적 복사
              personalInfo = parsedPersonalInfo;
              extendedIntroInfo = parsedExtendedIntroInfo;
              badgeInfo = parsedBadgeInfo;
              badgeAssets = parsedBadgeAssets;
              shortformUrl = parsedShortformUrl;
              graduationFiles = parsedGraduationFiles;
              certificateFiles = parsedCertificateFiles;
              portfolioFiles = parsedPortfolioFiles;
              userImages = parsedUserImages;
              _currentImageIndex = 0;
              isLoading = false;
            });
            
            // setState 후 즉시 체크
            debugPrint('✅ setState 후 즉시 체크:');
            debugPrint('  - keywordsInfo: $keywordsInfo');
            debugPrint('  - keywordsInfo.isEmpty: ${keywordsInfo.isEmpty}');
            debugPrint('  - keywordsInfo.length: ${keywordsInfo.length}');
            debugPrint('  - _hasKeywordsInfo(keywordsInfo): ${_hasKeywordsInfo(keywordsInfo)}');
            
            debugPrint('✅ 상태 업데이트 완료:');
            debugPrint('  - 경력: ${careerList.length}개');
            debugPrint('  - 채용조건: ${_hasRecruitmentInfo(recruitmentInfo) ? "있음" : "없음"} (keys: ${recruitmentInfo.keys.toList()})');
            debugPrint('  - 키워드: ${_hasKeywordsInfo(keywordsInfo) ? "있음" : "없음"} (keys: ${keywordsInfo.keys.toList()})');
          }
        } else {
          debugPrint('⚠️ API 응답 실패 또는 데이터 없음 - success=${jsonResult['success']}, message=${jsonResult['message'] ?? "없음"}');
          if (mounted) {
            setState(() {
              isLoading = false;
            });
          }
        }
      } else {
        debugPrint('❌ API 응답 실패: statusCode=${response.statusCode}, body=${response.body}');
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }
    } catch (e, stackTrace) {
      debugPrint('❌ 사용자 데이터 조회 오류: $e');
      debugPrint('❌ 스택 트레이스: $stackTrace');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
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
          Expanded(
            child: isLoading
                ? _buildSkeletonUI(context)
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildUserImage(context),
                        const SizedBox(height: 20),
                        _buildUserDetails(context),
                      ],
                    ),
                  ),
          ),
        ]));
  }

  Widget _buildUserImage(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // 이미지 배열이 비어있으면 기본 아이콘 표시
    final hasImages = userImages.isNotEmpty;

    return Stack(
      children: [
        Container(
          width: screenWidth,
          height: screenHeight * 0.4,
          color: Colors.grey[300],
          child: hasImages
              ? PageView.builder(
                  controller: _imagePageController,
                  itemCount: userImages.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentImageIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    return WatermarkedNetworkImage(
                      imageUrl: userImages[index],
                      width: screenWidth,
                      height: screenHeight * 0.4,
                      fit: BoxFit.cover,
                      errorWidget: Icon(
                        Icons.person,
                        size: screenWidth * 0.4,
                        color: Colors.grey,
                      ),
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
        // 우측 상단 수정 버튼
        Positioned(
          top: screenHeight * 0.02,
          right: screenWidth * 0.03,
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => UserCareerImage(
                    userId: widget.userId,
                    isEditMode: true,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId);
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
        if (userImages.length > 1)
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                userImages.length,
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
          // [학력]
          _buildInfoSection(
            context,
            title: "학력",
            editRoute: '/career_user_input_1',
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => UserEducationInput(
                    userId: widget.userId,
                    isEditMode: true,
                    existingData: educationInfo,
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
            showEditButton: false, // 헤더의 큰 연필 아이콘 숨김
            showAddButton: true, // + 아이콘 표시
            onAdd: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => UserCareerInput(
                    userId: widget.userId,
                    initialStep: 0,
                    isEditMode: true, // 추가 시에도 경력 확인 페이지까지만 표시
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId);
                }
              });
            },
            children: careerList.isEmpty
                ? [
                    _buildPlaceholderRow(
                        Icons.work, "경력 정보가 없습니다", "수정하기를 눌러 경력을 추가해보세요"),
                  ]
                : [
                    // 여러 경력을 표시
                    for (int i = 0; i < careerList.length; i++) ...[
                      if (i > 0) const SizedBox(height: 20),
                      _buildCareerRowWithSummary(i, careerList[i]),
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
                  builder: (context) => UserCareerInputJob(
                    isEditMode: true,
                    existingData: recruitmentInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId);
                }
              });
            },
            children: !_hasRecruitmentInfo(recruitmentInfo)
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
                  builder: (context) => UserCareerInputJobType(
                    isEditMode: true,
                    existingData: recruitmentInfo,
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
                    ? "${recruitmentInfo['pay']}"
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
                  builder: (context) => UserCareerInputKeyWord(
                    isEditMode: true,
                    existingData: keywordsInfo,
                  ),
                ),
              ).then((needRefresh) {
                if (needRefresh == true) {
                  fetchUserData(widget.userId);
                }
              });
            },
            children: _buildKeywordsChildren(),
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
                  builder: (context) => UserCareerInputSelfIntro(
                    isEditMode: true,
                    existingData: extendedIntroInfo,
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
                  builder: (context) => UserCareerbasicState(
                    isEditMode: true,
                    existingData: personalInfo,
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
          
          // [파일]
          _buildFilesSection(context),

          const SizedBox(height: 30),

          // [직잡 리뷰]
          _buildInfoSection(
            context,
            title: "직잡 리뷰",
            editRoute: '',
            showEditButton: false,
            children: [
              JobReviewSection(
                targetType: 'user',
                targetId: widget.userId,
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
      bool showEditButton = true,
      bool showAddButton = false,
      VoidCallback? onAdd}) {
    // ✅ onEdit 파라미터 추가 (선택형)
    // ✅ showEditButton 파라미터 추가 (기본값: true)
    // ✅ showAddButton 파라미터 추가 (기본값: false)
    // ✅ onAdd 콜백 추가 (선택형)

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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showAddButton && onAdd != null)
                      GestureDetector(
                        onTap: onAdd,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Color.fromARGB(255, 245, 245, 245),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.add,
                              color: Color(0xFFEAB349), size: 18),
                        ),
                      ),
                    if (showAddButton && onAdd != null && showEditButton)
                      const SizedBox(width: 8),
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

  /// 키워드 섹션 children 빌드
  List<Widget> _buildKeywordsChildren() {
    // 로딩 중이면 스켈레톤 표시
    if (isLoading) {
      return [
        _buildSkeletonDetailRow(),
        _buildDivider(),
        _buildSkeletonDetailRow(),
        _buildDivider(),
        _buildSkeletonDetailRow(),
      ];
    }
    
    // 직접 체크 (job_experience, mbti, appeal_status 중 하나라도 있으면 표시)
    final jobExpValue = keywordsInfo['job_experience'];
    final mbtiValue = keywordsInfo['mbti'];
    final appealValue = keywordsInfo['appeal_status'];
    
    final hasJobExp = jobExpValue != null && 
        (jobExpValue is List ? jobExpValue.isNotEmpty : 
         jobExpValue.toString().trim().isNotEmpty);
    final hasMbti = mbtiValue != null && 
        (mbtiValue is List ? mbtiValue.isNotEmpty : 
         mbtiValue.toString().trim().isNotEmpty);
    final hasAppeal = appealValue != null && 
        (appealValue is List ? appealValue.isNotEmpty : 
         appealValue.toString().trim().isNotEmpty);
    final hasInfo = hasJobExp || hasMbti || hasAppeal;
    
    if (!hasInfo) {
      return [
        _buildPlaceholderRow(Icons.assignment, "키워드 정보가 없습니다",
            "수정하기를 눌러 키워드를 추가해보세요"),
      ];
    }
    
    return [
      _buildDetailRowWithFallback(
          Icons.work_history,
          "업·직종 관련 경험",
          _convertToDisplayString(keywordsInfo['job_experience']),
          "경험 미설정"),
      _buildDivider(),
      _buildDetailRowWithFallback(
          Icons.psychology,
          "MBTI",
          _convertToDisplayString(keywordsInfo['mbti']),
          "MBTI 미설정"),
      _buildDivider(),
      _buildDetailRowWithFallback(
          Icons.emoji_emotions,
          "성격",
          _convertToDisplayString(keywordsInfo['appeal_status']),
          "성격 미설정"),
    ];
  }

  /// 맵의 모든 값이 비어있는지 확인하는 헬퍼 메서드
  bool _isAllEmpty(Map<String, dynamic> data) {
    if (data.isEmpty) return true;
    return data.values.every((value) =>
        value == null ||
        value.toString().isEmpty ||
        (value is List && value.isEmpty));
  }

  /// 채용조건 정보가 실제로 있는지 확인
  bool _hasRecruitmentInfo(Map<String, dynamic> info) {
    if (info.isEmpty) return false;
    // locations, jobs, work_types, period, date, pay 중 하나라도 값이 있으면 true
    return (info['locations'] != null && info['locations'].toString().isNotEmpty) ||
           (info['jobs'] != null && info['jobs'].toString().isNotEmpty) ||
           (info['work_types'] != null && info['work_types'].toString().isNotEmpty) ||
           (info['period'] != null && info['period'].toString().isNotEmpty) ||
           (info['date'] != null && info['date'].toString().isNotEmpty) ||
           (info['pay'] != null && info['pay'].toString().isNotEmpty);
  }

  /// 키워드 정보가 실제로 있는지 확인
  bool _hasKeywordsInfo(Map<String, dynamic> info) {
    debugPrint('🔍 _hasKeywordsInfo 호출됨:');
    debugPrint('  - info: $info');
    debugPrint('  - info.isEmpty: ${info.isEmpty}');
    debugPrint('  - info.length: ${info.length}');
    debugPrint('  - info.runtimeType: ${info.runtimeType}');
    
    if (info.isEmpty) {
      debugPrint('⚠️ _hasKeywordsInfo: info가 비어있음');
      return false;
    }
    
    // job_experience, mbti, appeal_status 중 하나라도 값이 있으면 true
    final jobExpValue = info['job_experience'];
    final mbtiValue = info['mbti'];
    final appealValue = info['appeal_status'];
    
    final hasJobExp = jobExpValue != null && 
            (jobExpValue is List ? jobExpValue.isNotEmpty : 
             jobExpValue.toString().trim().isNotEmpty);
    final hasMbti = mbtiValue != null && 
            (mbtiValue is List ? mbtiValue.isNotEmpty : 
             mbtiValue.toString().trim().isNotEmpty);
    final hasAppeal = appealValue != null && 
            (appealValue is List ? appealValue.isNotEmpty : 
             appealValue.toString().trim().isNotEmpty);
    
    final result = hasJobExp || hasMbti || hasAppeal;
    
    debugPrint('🔍 _hasKeywordsInfo 체크 상세:');
    debugPrint('  - job_experience: $jobExpValue (타입: ${jobExpValue?.runtimeType}) → $hasJobExp');
    debugPrint('  - mbti: $mbtiValue (타입: ${mbtiValue?.runtimeType}) → $hasMbti');
    debugPrint('  - appeal_status: $appealValue (타입: ${appealValue?.runtimeType}) → $hasAppeal');
    debugPrint('  - 최종 결과: $result');
    
    return result;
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

  /// 경력 행 빌드 (회색 요약 정보 + 기존 형식 + 삭제/수정 버튼)
  Widget _buildCareerRowWithSummary(int index, Map<String, dynamic> career) {
    final company = _convertToDisplayString(career['company']);
    final task = _convertToDisplayString(career['task']);
    final duration = _convertToDisplayString(career['duration']);
    
    // 재직 중 여부 확인
    final isCurrentlyWorking = duration.contains('재직 중');
    
    // 경력 요약 텍스트 생성 (회색 배경에 표시)
    String summaryText;
    if (isCurrentlyWorking) {
      summaryText = '현재 $company에서 $task 진행 중';
    } else {
      summaryText = '$company에서 $duration 동안 $task 진행';
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 회색 배경의 요약 정보
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(8),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  summaryText,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 수정 버튼
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => UserCareerInput(
                            userId: widget.userId,
                            initialStep: 0,
                            isEditMode: true,
                            existingData: career,
                          ),
                        ),
                      ).then((needRefresh) {
                        if (needRefresh == true) {
                          fetchUserData(widget.userId);
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color.fromARGB(255, 245, 245, 245),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.edit,
                          color: Color(0xFFEAB349), size: 16),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // 삭제 버튼
                  GestureDetector(
                    onTap: () => _showDeleteConfirmDialog(index, career),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color.fromARGB(255, 245, 245, 245),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.delete_outline,
                          color: Colors.red, size: 16),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // 기존 형식의 상세 정보
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(8),
              bottomRight: Radius.circular(8),
            ),
            border: Border(
              left: BorderSide(color: Colors.grey[200]!),
              right: BorderSide(color: Colors.grey[200]!),
              bottom: BorderSide(color: Colors.grey[200]!),
            ),
          ),
          child: Column(
            children: [
              _buildDetailRowWithFallback(
                  Icons.work,
                  "회사명",
                  company,
                  "회사명 미입력"),
              _buildDivider(),
              _buildDetailRowWithFallback(
                  Icons.flag,
                  "담당업무",
                  task,
                  "담당업무 미입력"),
              _buildDivider(),
              _buildDetailRowWithFallback(
                  Icons.access_time,
                  "기간",
                  duration,
                  "기간 미입력"),
            ],
          ),
        ),
      ],
    );
  }

  /// 경력 삭제 확인 다이얼로그
  void _showDeleteConfirmDialog(int index, Map<String, dynamic> career) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('경력 삭제'),
          content: const Text('이 경력을 삭제하시겠습니까?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteCareer(index);
              },
              child: const Text('삭제', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  /// 경력 삭제 함수
  Future<void> _deleteCareer(int index) async {
    try {
      // 해당 인덱스의 경력 제거
      final updatedCareerList = List<Map<String, dynamic>>.from(careerList);
      updatedCareerList.removeAt(index);
      
      // 유효한 경력만 필터링
      final validCareers = updatedCareerList
          .where((c) =>
              c['company']?.toString().trim().isNotEmpty == true &&
              c['task']?.toString().trim().isNotEmpty == true &&
              c['duration']?.toString().trim().isNotEmpty == true)
          .map((c) => {
                'company': c['company']?.toString().trim() ?? '',
                'task': c['task']?.toString().trim() ?? '',
                'duration': c['duration']?.toString().trim() ?? '',
              })
          .toList();

      // user_career_input1/career API 사용 (빈 배열도 처리 가능)
      final url = Uri.parse('${AppConfig.apiBaseUrl}/user_career_input1/career');

      final data = {
        'userId': widget.userId,
        'careerList': validCareers, // 빈 배열도 전송 가능
      };

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      debugPrint('📥 경력 삭제 응답: ${response.statusCode} - ${response.body}');
      
      if (response.statusCode == 200) {
        debugPrint('✅ 경력 삭제 성공, 데이터 새로고침 시작');
        debugPrint('🔍 [경력 삭제 후] 삭제 전 경력 개수: ${careerList.length}');
        debugPrint('🔍 [경력 삭제 후] 삭제 후 예상 경력 개수: ${validCareers.length}');
        
        // 성공 시 데이터 새로고침 (await로 완료 대기)
        try {
          await fetchUserData(widget.userId);
          debugPrint('✅ 데이터 새로고침 완료');
          debugPrint('🔍 [경력 삭제 후] 새로고침 후 경력 개수: ${careerList.length}');
          debugPrint('🔍 [경력 삭제 후] 새로고침 후 채용조건: ${recruitmentInfo.isEmpty ? "비어있음" : "있음"} (keys: ${recruitmentInfo.keys.toList()})');
          debugPrint('🔍 [경력 삭제 후] 새로고침 후 키워드: ${keywordsInfo.isEmpty ? "비어있음" : "있음"} (keys: ${keywordsInfo.keys.toList()})');
        } catch (e) {
          debugPrint('❌ 데이터 새로고침 실패: $e');
          debugPrint('❌ 에러 스택: ${StackTrace.current}');
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('경력이 삭제되었습니다.')),
          );
        }
      } else {
        final responseBody = response.body;
        debugPrint('경력 삭제 실패: ${response.statusCode} - $responseBody');
        throw Exception('경력 삭제 실패: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('경력 삭제 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('경력 삭제 중 오류가 발생했습니다: $e')),
        );
      }
    }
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
              // 사용자 이미지 스켈레톤
              _buildShimmerBox(width: screenWidth, height: screenHeight * 0.4),
              const SizedBox(height: 20),

              // 배지 영역 스켈레톤
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 5,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, __) => _buildShimmerBox(width: 72, height: 72),
                  ),
                ),
              ),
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

  /// 파일 섹션 빌드
  Widget _buildFilesSection(BuildContext context) {
    return _buildInfoSection(
      context,
      title: "파일",
      editRoute: '',
      showEditButton: false,
      children: [
        // 숏폼 (최대 1개)
        _buildFileItem(
          context,
          title: "숏폼",
          maxCount: 1,
          files: shortformUrl != null ? [{'url': shortformUrl, 'type': 'shortform'}] : [],
          onAdd: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UserCareerImage(
                  userId: widget.userId,
                  initialStep: CareerInputStep.shortform,
                  fileUploadOnly: true,
                ),
              ),
            ).then((_) {
              fetchUserData(widget.userId);
            });
          },
          onFileTap: (file) {
            _showShortformPopup(context, file['url']);
          },
          onDelete: (file) {
            _deleteShortform(context);
          },
        ),
        const SizedBox(height: 20),
        
        // 졸업 증명서 (최대 1개)
        _buildFileItem(
          context,
          title: "졸업 증명서",
          maxCount: 1,
          files: graduationFiles,
          onAdd: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UserEducationInput(
                  userId: widget.userId,
                  isEditMode: false,
                  fileUploadOnly: true,
                  fileUploadStep: 4, // 졸업 증명서 업로드 스텝
                ),
              ),
            ).then((needRefresh) {
              if (needRefresh == true) {
                fetchUserData(widget.userId);
              }
            });
          },
          onFileTap: (file) {
            // 파일 미리보기 (필요시 구현)
          },
          onDelete: (file) {
            _deleteFile(context, file);
          },
        ),
        const SizedBox(height: 20),
        
        // 자격증 (최대 3개)
        _buildFileItem(
          context,
          title: "자격증",
          maxCount: 3,
          files: certificateFiles,
          onAdd: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UserCareerInput(
                  userId: widget.userId,
                  initialStep: 4, // 자격증 업로드 스텝
                  isEditMode: false,
                  fileUploadOnly: true,
                ),
              ),
            ).then((needRefresh) {
              if (needRefresh == true) {
                fetchUserData(widget.userId);
              }
            });
          },
          onFileTap: (file) {
            // 파일 미리보기 (필요시 구현)
          },
          onDelete: (file) {
            _deleteFile(context, file);
          },
        ),
        const SizedBox(height: 20),
        
        // 포트폴리오 (최대 3개)
        _buildFileItem(
          context,
          title: "포트폴리오",
          maxCount: 3,
          files: portfolioFiles,
          onAdd: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UserCareerInput(
                  userId: widget.userId,
                  initialStep: 5, // 포트폴리오 업로드 스텝
                  isEditMode: false,
                  fileUploadOnly: true,
                ),
              ),
            ).then((needRefresh) {
              if (needRefresh == true) {
                fetchUserData(widget.userId);
              }
            });
          },
          onFileTap: (file) {
            // 파일 미리보기 (필요시 구현)
          },
          onDelete: (file) {
            _deleteFile(context, file);
          },
        ),
      ],
    );
  }

  /// 파일 항목 빌드
  Widget _buildFileItem(
    BuildContext context, {
    required String title,
    required int maxCount,
    required List<Map<String, dynamic>> files,
    required VoidCallback onAdd,
    required Function(Map<String, dynamic>) onFileTap,
    required Function(Map<String, dynamic>) onDelete,
    bool showAddButton = true, // '+' 버튼 표시 여부
  }) {
    final canAdd = files.length < maxCount && showAddButton;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 제목과 + 버튼 (파일이 있을 때만 + 버튼 표시)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            if (files.isNotEmpty && canAdd)
              GestureDetector(
                onTap: onAdd,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color.fromARGB(255, 245, 245, 245),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add,
                    color: Color(0xFFEAB349),
                    size: 18,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (files.isEmpty)
          GestureDetector(
            onTap: canAdd ? onAdd : null,
            child: _buildPlaceholderRow(
              Icons.insert_drive_file,
              "$title 파일이 없습니다",
              "${showAddButton ? (canAdd ? "클릭하여 파일을 추가해보세요" : "최대 $maxCount개까지 업로드 가능합니다") : ""}",
            ),
          )
        else
          ...files.map((file) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildFileRow(context, file, title, onFileTap, onDelete),
              )),
      ],
    );
  }

  /// 파일 행 빌드
  Widget _buildFileRow(
    BuildContext context,
    Map<String, dynamic> file,
    String fileType, // 파일 타입 (숏폼, 졸업 증명서, 자격증, 포트폴리오)
    Function(Map<String, dynamic>) onTap,
    Function(Map<String, dynamic>) onDelete,
  ) {
    final fileName = file['original_name']?.toString() ?? 
                     file['stored_name']?.toString() ?? 
                     '파일';
    
    // 업로드 날짜 파싱
    String uploadDate = '날짜 정보 없음';
    if (file['created_at'] != null) {
      try {
        final date = DateTime.parse(file['created_at'].toString());
        uploadDate = DateFormat('yyyy-MM-dd').format(date);
      } catch (e) {
        debugPrint('날짜 파싱 오류: $e');
      }
    }
    
    // 인증 상태 (졸업 증명서와 자격증에만 표시)
    final showVerification = fileType == "졸업 증명서" || fileType == "자격증";
    final isVerified = file['id'] != null;
    final verificationStatus = isVerified ? '인증 완료' : '인증 대기';
    final verificationColor = isVerified ? Colors.green : Colors.orange;
    
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(
            Icons.insert_drive_file,
            color: Colors.grey[600],
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => onTap(file),
                        child: Text(
                          fileName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => onDelete(file),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color.fromARGB(255, 245, 245, 245),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '업로드 날짜: $uploadDate',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                if (showVerification) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        isVerified ? Icons.check_circle : Icons.pending,
                        size: 14,
                        color: verificationColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        verificationStatus,
                        style: TextStyle(
                          fontSize: 12,
                          color: verificationColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 숏폼 재생 팝업
  void _showShortformPopup(BuildContext context, String? videoUrl) {
    if (videoUrl == null || videoUrl.isEmpty) return;
    
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _ShortformPlayer(url: videoUrl),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 숏폼 삭제
  Future<void> _deleteShortform(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('숏폼 삭제'),
        content: const Text('숏폼을 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    
    if (confirmed != true) return;
    
    try {
      // 숏폼 삭제 API 호출 (백엔드에 삭제 API가 있는지 확인 필요)
      // TODO: 숏폼 삭제 API 구현 필요
      // final prefs = await SharedPreferences.getInstance();
      // final userId = prefs.getString('userId') ?? widget.userId;
      // final response = await http.delete(
      //   Uri.parse('${AppConfig.apiBaseUrl}/user_career_input0/shortform?userId=$userId'),
      // );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('숏폼 삭제 기능은 준비 중입니다.')),
        );
        // fetchUserData(widget.userId);
      }
    } catch (e) {
      debugPrint('숏폼 삭제 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('숏폼 삭제 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  /// 파일 삭제
  Future<void> _deleteFile(BuildContext context, Map<String, dynamic> file) async {
    final fileId = file['id'];
    if (fileId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('파일 ID를 찾을 수 없습니다.')),
      );
      return;
    }
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('파일 삭제'),
        content: const Text('파일을 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    
    if (confirmed != true) return;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;
      
      final response = await http.delete(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input4/files/$fileId?userId=$userId'),
      );
      
      debugPrint('📥 파일 삭제 응답: ${response.statusCode} - ${response.body}');
      
      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('파일이 삭제되었습니다.')),
          );
          fetchUserData(widget.userId);
        }
      } else {
        final responseBody = response.body;
        debugPrint('파일 삭제 실패: ${response.statusCode} - $responseBody');
        throw Exception('파일 삭제 실패: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('파일 삭제 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('파일 삭제 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }
}

/// 숏폼 플레이어 위젯
class _ShortformPlayer extends StatefulWidget {
  final String url;
  
  const _ShortformPlayer({required this.url});
  
  @override
  State<_ShortformPlayer> createState() => _ShortformPlayerState();
}

class _ShortformPlayerState extends State<_ShortformPlayer> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  
  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }
  
  Future<void> _initializeVideo() async {
    try {
      _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
        ..initialize().then((_) {
          if (mounted) {
            setState(() {
              _isInitialized = true;
            });
            _controller!.setLooping(true);
            _controller!.play();
          }
        }).catchError((error) {
          debugPrint('비디오 초기화 실패: $error');
        });
    } catch (e) {
      debugPrint('비디오 컨트롤러 생성 실패: $e');
    }
  }
  
  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    if (!_isInitialized || _controller == null) {
      return Center(
        child: SizedBox(
          width: 40,
          height: 40,
          child: Lottie.asset(
            'assets/lottie/loading_ui.json',
            fit: BoxFit.contain,
          ),
        ),
      );
    }
    
    return VideoPlayer(_controller!);
  }
}
