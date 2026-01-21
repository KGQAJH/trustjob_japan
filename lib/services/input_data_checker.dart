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
                                  data['job_experience'].toString().trim().isNotEmpty &&
                                  data['job_experience'].toString() != '[]';
          final hasMbti = data['mbti'] != null &&
                         data['mbti'].toString().trim().isNotEmpty &&
                         data['mbti'].toString() != '[]';
          final hasAppealStatus = data['appeal_status'] != null &&
                                 data['appeal_status'].toString().trim().isNotEmpty &&
                                 data['appeal_status'].toString() != '[]';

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
        if (imagesData['ok'] == true && imagesData['data'] != null) {
          final data = imagesData['data'];
          // id 또는 main 타입의 이미지(증명사진)가 있는지 확인
          hasImages = data['id'] != null && data['id'].toString().isNotEmpty;
        }
      }

      // 2. 전체 데이터 체크
      // 주의: user-data/all 엔드포인트가 없을 수 있으므로, 개별 API를 사용합니다.
      Map<String, dynamic> userData = {};
      
      // education 데이터 체크 (졸업 증명서 파일은 체크하지 않음)
      try {
        final eduResponse = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/user_career_input1/getEducation/$userId'),
        ).timeout(const Duration(seconds: 3));
        
        if (eduResponse.statusCode == 200) {
          final eduData = jsonDecode(eduResponse.body);
          if (eduData['ok'] == true && eduData['data'] != null) {
            userData['education'] = eduData['data'];
            userData['user_education'] = eduData['data'];
          }
        }
      } catch (e) {
        // education 조회 실패 시 무시
      }
      
      // jobs, locations 데이터 체크
      try {
        final jobPrefResponse = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/user_career_input2/getJobData/$userId'),
        ).timeout(const Duration(seconds: 3));
        
        if (jobPrefResponse.statusCode == 200) {
          final jobData = jsonDecode(jobPrefResponse.body);
          if (jobData['ok'] == true && jobData['data'] != null) {
            final jobPrefData = jobData['data'] as Map<String, dynamic>;
            // API 응답 형식: { workTypes: [...], locations: [...], jobs: [...] }
            userData['jobs'] = jobPrefData['jobs'];
            userData['locations'] = jobPrefData['locations'];
            userData['work_types'] = jobPrefData['workTypes']; // workTypes도 저장
          }
        }
      } catch (e) {
        // jobs, locations 조회 실패 시 무시
      }
      
      // work_type 데이터 체크
      try {
        final keywordResponse = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/user_career_input3/getKeywordData/$userId'),
        ).timeout(const Duration(seconds: 3));
        
        if (keywordResponse.statusCode == 200) {
          final keywordData = jsonDecode(keywordResponse.body);
          if (keywordData['ok'] == true && keywordData['data'] != null) {
            final kwData = keywordData['data'] as Map<String, dynamic>;
            // work_type/work_types는 getJobData에서 이미 설정되므로, 여기서는 덮어쓰지 않음
            // (getKeywordData API는 work_type/work_types를 반환하지 않음)
            userData['job_experience'] = kwData['job_experience'];
            userData['mbti'] = kwData['mbti'];
            userData['appeal_status'] = kwData['appeal_status'];
            userData['self_intro'] = kwData['self_intro'];
            userData['additional_data'] = kwData['additional_data'];
          }
        }
      } catch (e) {
        // work_type 조회 실패 시 무시
      }

      bool hasMatchingInfo = false; // 1,2,3,4 페이지 정보 (필수)
      bool hasIntroInfo = false; // 5,6,7 페이지 정보 (소개)

      // 필수 매칭 정보 체크 (1,2,3,4 페이지)
      // user_information: education (career는 선택사항 - 신입일 수 있음)
      // user_target: jobs, locations
      // user_keywords: work_type (또는 work_types)
      // 주의: education 데이터만 체크하며, 졸업 증명서 파일 업로드는 선택사항이므로 체크하지 않음
      
      // education 체크 (배열 또는 객체일 수 있음)
      bool hasEducation = false;
      if (userData['education'] != null) {
        if (userData['education'] is List) {
          hasEducation = (userData['education'] as List).isNotEmpty;
        } else if (userData['education'] is Map) {
          hasEducation = (userData['education'] as Map).isNotEmpty;
        } else {
          final eduStr = userData['education'].toString().trim();
          hasEducation = eduStr.isNotEmpty && eduStr != '[]' && eduStr != '{}' && eduStr != 'null';
        }
      }
      // user_education 키도 체크 (배열)
      if (!hasEducation && userData['user_education'] != null) {
        if (userData['user_education'] is List) {
          hasEducation = (userData['user_education'] as List).isNotEmpty;
        }
      }
      
      // jobs 체크 (배열 또는 문자열)
      bool hasJobs = false;
      if (userData['jobs'] != null) {
        if (userData['jobs'] is List) {
          final jobsList = userData['jobs'] as List;
          hasJobs = jobsList.isNotEmpty && jobsList.any((item) => item != null && item.toString().trim().isNotEmpty);
        } else {
          final jobsStr = userData['jobs'].toString().trim();
          hasJobs = jobsStr.isNotEmpty && jobsStr != '[]' && jobsStr != 'null' && jobsStr != '""';
        }
      }
      
      // locations 체크 (배열 또는 문자열)
      bool hasLocations = false;
      if (userData['locations'] != null) {
        if (userData['locations'] is List) {
          final locList = userData['locations'] as List;
          hasLocations = locList.isNotEmpty && locList.any((item) => item != null && item.toString().trim().isNotEmpty);
        } else {
          final locStr = userData['locations'].toString().trim();
          hasLocations = locStr.isNotEmpty && locStr != '[]' && locStr != 'null' && locStr != '""';
        }
      }
      
      // work_type 또는 work_types 체크
      bool hasWorkType = false;
      if (userData['work_type'] != null) {
        if (userData['work_type'] is List) {
          hasWorkType = (userData['work_type'] as List).isNotEmpty;
        } else {
          final workTypeStr = userData['work_type'].toString().trim();
          hasWorkType = workTypeStr.isNotEmpty && workTypeStr != '[]' && workTypeStr != 'null';
        }
      }
      // work_types 키도 체크
      if (!hasWorkType && userData['work_types'] != null) {
        if (userData['work_types'] is List) {
          hasWorkType = (userData['work_types'] as List).isNotEmpty;
        } else {
          final workTypesStr = userData['work_types'].toString().trim();
          hasWorkType = workTypesStr.isNotEmpty && workTypesStr != '[]' && workTypesStr != 'null';
        }
      }

      // 키워드 체크 (job_experience, mbti, appeal_status)
      bool hasKeywords = false;
      final jobExpValue = userData['job_experience'];
      final mbtiValue = userData['mbti'];
      final appealValue = userData['appeal_status'];

      final hasJobExp = jobExpValue != null &&
              (jobExpValue is List ? jobExpValue.isNotEmpty :
               jobExpValue.toString().trim().isNotEmpty &&
               jobExpValue.toString() != '[]');
      final hasKeywordMbti = mbtiValue != null &&
              (mbtiValue is List ? mbtiValue.isNotEmpty :
               mbtiValue.toString().trim().isNotEmpty &&
               mbtiValue.toString() != '[]');
      final hasAppeal = appealValue != null &&
              (appealValue is List ? appealValue.isNotEmpty :
               appealValue.toString().trim().isNotEmpty &&
               appealValue.toString() != '[]');

      // 키워드는 모두 입력되어야 함 (job_experience, mbti, appeal_status)
      hasKeywords = hasJobExp && hasKeywordMbti && hasAppeal;

      // 모든 필수 매칭 정보가 있어야 true (경력은 선택사항이므로 제외)
      hasMatchingInfo = hasEducation &&
                      hasJobs && hasLocations && hasWorkType && hasKeywords;

      // 소개 정보 체크 (5,6,7 페이지)
      // user_keywords: mbti, self_intro
      // user_additional: additional_data
      final hasMbti = userData['mbti'] != null && 
                     userData['mbti'].toString().trim().isNotEmpty;
      final hasSelfIntro = userData['self_intro'] != null && 
                          userData['self_intro'].toString().trim().isNotEmpty;
      final hasAdditionalData = userData['additional_data'] != null && 
                               userData['additional_data'].toString().trim().isNotEmpty;

      // 소개 정보는 하나라도 있으면 true
      hasIntroInfo = hasMbti || hasSelfIntro || hasAdditionalData;

      // 우선순위에 따라 팝업 타입 결정
      String? targetRoute;
      if (!hasMatchingInfo) {
        // 팝업3: 필수 매칭 정보 누락 (1,2,3,4 페이지)
        // 가장 먼저 입력해야 할 페이지로 이동 (경력은 선택사항이므로 제외)
        // education 체크
        bool hasEducationForRoute = false;
        if (userData['education'] != null) {
          if (userData['education'] is List) {
            hasEducationForRoute = (userData['education'] as List).isNotEmpty;
          } else if (userData['education'] is Map) {
            hasEducationForRoute = (userData['education'] as Map).isNotEmpty;
          } else {
            final eduStr = userData['education'].toString().trim();
            hasEducationForRoute = eduStr.isNotEmpty && eduStr != '[]' && eduStr != '{}' && eduStr != 'null';
          }
        }
        if (!hasEducationForRoute && userData['user_education'] != null) {
          if (userData['user_education'] is List) {
            hasEducationForRoute = (userData['user_education'] as List).isNotEmpty;
          }
        }
        
        // jobs 체크
        bool hasJobsForRoute = false;
        if (userData['jobs'] != null) {
          if (userData['jobs'] is List) {
            final jobsList = userData['jobs'] as List;
            hasJobsForRoute = jobsList.isNotEmpty && jobsList.any((item) => item != null && item.toString().trim().isNotEmpty);
          } else {
            final jobsStr = userData['jobs'].toString().trim();
            hasJobsForRoute = jobsStr.isNotEmpty && jobsStr != '[]' && jobsStr != 'null' && jobsStr != '""';
          }
        }
        
        // locations 체크
        bool hasLocationsForRoute = false;
        if (userData['locations'] != null) {
          if (userData['locations'] is List) {
            final locList = userData['locations'] as List;
            hasLocationsForRoute = locList.isNotEmpty && locList.any((item) => item != null && item.toString().trim().isNotEmpty);
          } else {
            final locStr = userData['locations'].toString().trim();
            hasLocationsForRoute = locStr.isNotEmpty && locStr != '[]' && locStr != 'null' && locStr != '""';
          }
        }
        
        // work_type 또는 work_types 체크
        bool hasWorkTypeForRoute = false;
        if (userData['work_type'] != null) {
          if (userData['work_type'] is List) {
            hasWorkTypeForRoute = (userData['work_type'] as List).isNotEmpty;
          } else {
            final workTypeStr = userData['work_type'].toString().trim();
            hasWorkTypeForRoute = workTypeStr.isNotEmpty && workTypeStr != '[]' && workTypeStr != 'null';
          }
        }
        if (!hasWorkTypeForRoute && userData['work_types'] != null) {
          if (userData['work_types'] is List) {
            hasWorkTypeForRoute = (userData['work_types'] as List).isNotEmpty;
          } else {
            final workTypesStr = userData['work_types'].toString().trim();
            hasWorkTypeForRoute = workTypesStr.isNotEmpty && workTypesStr != '[]' && workTypesStr != 'null';
          }
        }

        if (!hasEducationForRoute) {
          targetRoute = '/career_user_input_1'; // 1_input_school
        } else if (!hasJobsForRoute) {
          targetRoute = '/career_user_input_2'; // 3_select_job_category (jobs 입력)
        } else if (!hasLocationsForRoute) {
          targetRoute = '/career_user_input_2'; // 3_select_job_category (locations 입력)
        } else if (!hasWorkTypeForRoute) {
          targetRoute = '/career_user_input_2_2'; // 4_select_work_type
        } else if (!hasKeywords) {
          // 키워드 미입력 시 키워드 입력 페이지로 이동
          targetRoute = '/career_user_input_3'; // 5_select_personality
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
