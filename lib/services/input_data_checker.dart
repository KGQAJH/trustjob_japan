import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/config/app_config.dart';

/// 입력 데이터 누락 여부 체크 결과
class InputDataCheckResult {
  final bool needsPopup1; // 이미지 정보 누락
  final bool needsPopup2; // 소개 정보 누락
  final bool needsPopup3; // 필수 매칭 정보 누락
  final String? targetRoute; // 이동할 페이지 경로

  InputDataCheckResult({
    required this.needsPopup1,
    required this.needsPopup2,
    required this.needsPopup3,
    this.targetRoute,
  });

  /// 우선순위에 따라 표시할 팝업 타입 반환 (3 > 1 > 2)
  int? get popupType {
    if (needsPopup3) return 3;
    if (needsPopup1) return 1;
    if (needsPopup2) return 2;
    return null;
  }
}

/// 입력 데이터 누락 체크 서비스
class InputDataChecker {
  /// Corp 계정의 입력 데이터 누락 여부 체크
  static Future<InputDataCheckResult> checkCorpData(String corpId) async {
    try {
      // 1. 이미지 정보 체크 (팝업1)
      final imagesResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/corp_career_input0/getImages?corpId=$corpId'),
      ).timeout(const Duration(seconds: 5));

      bool hasImages = false;
      if (imagesResponse.statusCode == 200) {
        final imagesData = jsonDecode(imagesResponse.body);
        if (imagesData['ok'] == true && imagesData['images'] != null) {
          final List images = imagesData['images'];
          // type='main'인 로고가 있는지 확인
          hasImages = images.any((img) => img['type'] == 'main');
        }
      }

      // 2. 전체 데이터 체크
      final allDataResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/corp-data/all?corpId=$corpId'),
      ).timeout(const Duration(seconds: 5));

      bool hasBasicInfo = false; // 1,2,3 페이지 정보
      bool hasMatchingInfo = false; // 4,5,6,7 페이지 정보

      if (allDataResponse.statusCode == 200) {
        final allData = jsonDecode(allDataResponse.body);
        if (allData['ok'] == true && allData['data'] != null) {
          final data = allData['data'];

          // 기본 정보 체크 (1,2,3 페이지)
          // corp_information: employee, sales, category
          // corp_intro: corp_introduce, corp_different
          // corp_keywords: self_intro, self_intro2
          final hasEmployee = data['employee'] != null && data['employee'].toString().isNotEmpty;
          final hasSales = data['sales'] != null && data['sales'].toString().isNotEmpty;
          final hasCategory = data['category'] != null && data['category'].toString().isNotEmpty;
          final hasCorpIntroduce = data['corp_introduce'] != null && data['corp_introduce'].toString().trim().isNotEmpty;
          final hasCorpDifferent = data['corp_different'] != null && data['corp_different'].toString().trim().isNotEmpty;
          final hasSelfIntro = data['self_intro'] != null && data['self_intro'].toString().trim().isNotEmpty;
          final hasSelfIntro2 = data['self_intro2'] != null && data['self_intro2'].toString().trim().isNotEmpty;

          // 기본 정보는 하나라도 있으면 true
          hasBasicInfo = hasEmployee || hasSales || hasCategory || 
                        hasCorpIntroduce || hasCorpDifferent || 
                        hasSelfIntro || hasSelfIntro2;

          // 매칭 정보 체크 (4,5,6,7 페이지)
          // corp_target: jobs, locations (필수)
          // corp_keywords: job_experience, mbti, appeal_status (필수)
          final hasJobs = data['jobs'] != null && 
                         data['jobs'].toString().isNotEmpty && 
                         data['jobs'].toString() != '[]';
          final hasLocations = data['locations'] != null && 
                              data['locations'].toString().isNotEmpty && 
                              data['locations'].toString() != '[]';
          final hasJobExperience = data['job_experience'] != null && 
                                  data['job_experience'].toString().trim().isNotEmpty;
          final hasMbti = data['mbti'] != null && 
                         data['mbti'].toString().trim().isNotEmpty;
          final hasAppealStatus = data['appeal_status'] != null && 
                                 data['appeal_status'].toString().trim().isNotEmpty;

          // 모든 필수 매칭 정보가 있어야 true
          hasMatchingInfo = hasJobs && hasLocations && 
                           hasJobExperience && hasMbti && hasAppealStatus;
        }
      }

      // 우선순위에 따라 팝업 타입 결정
      String? targetRoute;
      if (!hasMatchingInfo) {
        // 팝업3: 필수 매칭 정보 누락
        targetRoute = '/career_corp_input_3'; // 4_select_target_info로 이동
      } else if (!hasImages) {
        // 팝업1: 이미지 정보 누락
        targetRoute = '/career_corp_input_0'; // 0_upload_shape로 이동
      } else if (!hasBasicInfo) {
        // 팝업2: 소개 정보 누락
        targetRoute = '/career_corp_input_1'; // 1_select_info로 이동
      }

      return InputDataCheckResult(
        needsPopup1: !hasImages,
        needsPopup2: !hasBasicInfo,
        needsPopup3: !hasMatchingInfo,
        targetRoute: targetRoute,
      );
    } catch (e) {
      // 오류 발생 시 팝업 표시 안 함
      return InputDataCheckResult(
        needsPopup1: false,
        needsPopup2: false,
        needsPopup3: false,
      );
    }
  }

  /// User 계정의 입력 데이터 누락 여부 체크
  static Future<InputDataCheckResult> checkUserData(String userId) async {
    try {
      // 1. 이미지 정보 체크 (팝업1)
      final imagesResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input0/getImages/$userId'),
      ).timeout(const Duration(seconds: 5));

      bool hasImages = false;
      if (imagesResponse.statusCode == 200) {
        final imagesData = jsonDecode(imagesResponse.body);
        if (imagesData['ok'] == true && imagesData['images'] != null) {
          final List images = imagesData['images'];
          // type='id_photo'인 증명사진이 있는지 확인
          hasImages = images.any((img) => img['type'] == 'id_photo');
        }
      }

      // 2. 전체 데이터 체크
      final allDataResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/user-data/all?userId=$userId'),
      ).timeout(const Duration(seconds: 5));

      bool hasMatchingInfo = false; // 1,2,3,4 페이지 정보 (필수)
      bool hasIntroInfo = false; // 5,6,7 페이지 정보 (소개)
      Map<String, dynamic>? userData; // 데이터 저장용

      if (allDataResponse.statusCode == 200) {
        final allData = jsonDecode(allDataResponse.body);
        if (allData['ok'] == true && allData['data'] != null) {
          userData = allData['data'] as Map<String, dynamic>;
          final data = userData!;

          // 필수 매칭 정보 체크 (1,2,3,4 페이지)
          // user_information: education, career
          // user_target: jobs, locations
          // user_keywords: work_type
          final hasEducation = data['education'] != null && data['education'].toString().trim().isNotEmpty;
          final hasCareer = data['career'] != null && data['career'].toString().trim().isNotEmpty;
          final hasJobs = data['jobs'] != null && 
                         data['jobs'].toString().isNotEmpty && 
                         data['jobs'].toString() != '[]';
          final hasLocations = data['locations'] != null && 
                              data['locations'].toString().isNotEmpty && 
                              data['locations'].toString() != '[]';
          final hasWorkType = data['work_type'] != null && 
                             data['work_type'].toString().trim().isNotEmpty;

          // 모든 필수 매칭 정보가 있어야 true
          hasMatchingInfo = hasEducation && hasCareer && 
                          hasJobs && hasLocations && hasWorkType;

          // 소개 정보 체크 (5,6,7 페이지)
          // user_keywords: mbti, self_intro
          // user_additional: additional_data
          final hasMbti = data['mbti'] != null && 
                         data['mbti'].toString().trim().isNotEmpty;
          final hasSelfIntro = data['self_intro'] != null && 
                              data['self_intro'].toString().trim().isNotEmpty;
          final hasAdditionalData = data['additional_data'] != null && 
                                   data['additional_data'].toString().trim().isNotEmpty;

          // 소개 정보는 하나라도 있으면 true
          hasIntroInfo = hasMbti || hasSelfIntro || hasAdditionalData;
        }
      }

      // 우선순위에 따라 팝업 타입 결정
      String? targetRoute;
      if (!hasMatchingInfo && userData != null) {
        // 팝업3: 필수 매칭 정보 누락 (1,2,3,4 페이지)
        // 가장 먼저 입력해야 할 페이지로 이동
        final data = userData;
        final hasEducation = data['education'] != null && data['education'].toString().trim().isNotEmpty;
        final hasCareer = data['career'] != null && data['career'].toString().trim().isNotEmpty;
        final hasJobs = data['jobs'] != null && 
                       data['jobs'].toString().isNotEmpty && 
                       data['jobs'].toString() != '[]';
        final hasLocations = data['locations'] != null && 
                            data['locations'].toString().isNotEmpty && 
                            data['locations'].toString() != '[]';
        final hasWorkType = data['work_type'] != null && 
                           data['work_type'].toString().trim().isNotEmpty;

        if (!hasEducation) {
          targetRoute = '/career_user_input_1'; // 1_input_school
        } else if (!hasCareer) {
          targetRoute = '/career_user_input_1_2'; // 2_input_career
        } else if (!hasJobs || !hasLocations) {
          targetRoute = '/career_user_input_2'; // 3_select_job_category
        } else if (!hasWorkType) {
          targetRoute = '/career_user_input_2_2'; // 4_select_work_type
        } else {
          targetRoute = '/career_user_input_1'; // 기본값
        }
      } else if (!hasImages) {
        // 팝업1: 이미지 정보 누락
        targetRoute = '/career_user_input_0'; // 0_upload_shape로 이동
      } else if (!hasIntroInfo) {
        // 팝업2: 소개 정보 누락 (5,6,7 페이지)
        targetRoute = '/career_user_input_3'; // 5_select_personality로 이동
      }

      return InputDataCheckResult(
        needsPopup1: !hasImages,
        needsPopup2: !hasIntroInfo,
        needsPopup3: !hasMatchingInfo,
        targetRoute: targetRoute,
      );
    } catch (e) {
      // 오류 발생 시 팝업 표시 안 함
      return InputDataCheckResult(
        needsPopup1: false,
        needsPopup2: false,
        needsPopup3: false,
      );
    }
  }
}

