// 앱 라우팅 설정 (공통)
import 'package:flutter/material.dart';
import 'run_app.dart';
import 'package:trustjob/account/account_type.dart';
import 'package:trustjob/account/account_tcu.dart';
import 'package:trustjob/account/account_country.dart';
import 'package:trustjob/account/account_user_certification.dart';
import 'package:trustjob/account/account_user_info.dart';
import 'package:trustjob/account/account_corp_certification.dart';
import 'package:trustjob/account/account_corp_proof.dart';
import 'package:trustjob/account/account_corp_info.dart';
import 'package:trustjob/account/account_user_complete.dart';
import 'package:trustjob/account/account_corp_complete.dart';
import 'package:trustjob/account/account_corp_noncomplete.dart';
import 'package:trustjob/input_data/user/0_upload_shape.dart';
import 'package:trustjob/input_data/user/1_input_school.dart';
import 'package:trustjob/input_data/user/2_input_career.dart';
import 'package:trustjob/input_data/user/3_select_job_category.dart';
import 'package:trustjob/input_data/user/4_select_work_type.dart';
import 'package:trustjob/input_data/user/5_select_personality.dart';
import 'package:trustjob/input_data/user/6_input_self_introduce.dart';
import 'package:trustjob/input_data/user/7_select_additional_data_etc.dart';
import 'package:trustjob/input_data/user/99_ocr_image.dart';
import 'package:trustjob/input_data/user/99_upload_file_server.dart';
import 'package:trustjob/input_data/corp/0_upload_shape.dart';
import 'package:trustjob/input_data/corp/1_select_info.dart';
import 'package:trustjob/input_data/corp/2_select_future_and_mood.dart';
import 'package:trustjob/input_data/corp/3_input_self_comment.dart';
import 'package:trustjob/input_data/corp/4_select_target_info.dart';
import 'package:trustjob/input_data/corp/5_select_job_opening_info.dart';
import 'package:trustjob/input_data/corp/6_select_target_type.dart';
import 'package:trustjob/input_data/corp/7_select_target_personality.dart';
import 'account/sns/signup.dart';
import 'login.dart';
import 'components/popup/popup_sort.dart';
import 'my_profile/corp/profile_corp.dart';
import 'my_profile/user/profile_user.dart';
import 'maching_card/user/match_card_all_list.dart';
import 'search/category_corp_page.dart';
import 'search/category_user_page.dart';
import 'account/sns/account_sns.dart';
import 'account/sns/account_sns_apple.dart';
import 'account/sns/account_sns_kakao.dart';
import 'account/sns/account_sns_unified.dart';
import 'account/sns/account_sns_corp_unified.dart';
import 'maching_card/corp/match_card_all_list_corp.dart';
import 'search/nearmap.dart';
import 'search/nearmap_corp.dart';
import 'cash/SubscriptionPage.dart';
import 'cash/SubscriptionPageUser.dart';
import 'comunity/chat_detail_page.dart';
import 'comunity/chat_main_page.dart';
import 'comunity/noti_page.dart';
import 'comunity/communication_tab_page.dart';
import 'option/my_info_page.dart';
import '99_none_used/hrm/hrm_page.dart';
import 'option/option_page.dart';
import 'services/in_app_notic_and_event.dart';
import 'jicjob/job_post_list.dart';
import 'jicjob/job_post_detail.dart';
import 'jicjob/job_post_create.dart';
import 'jicjob/job_review_form.dart';
import 'proposal_history_page.dart';

/// 앱 라우팅 맵 반환
Map<String, WidgetBuilder> getAppRoutes() {
  return {
    '/splash': (context) => SplashStoryPage(),
    '/nearmap': (context) => NearbyCorpsScreen(currentUserType: 'user'),
    '/nearmap_corp': (context) => NearbyUserScreen(currentUserType: 'corp'),
    '/popup_sort': (context) => PopupSort(),

    // 회원가입
    '/account_type': (context) => AccountType(),
    '/account_tcu': (context) => AccountTcu(),
    '/account_country': (context) => AccountCountry(),
    '/account_user_certification': (context) => AccountUserCertification(),
    '/account_user_info': (context) => AccountUserInfo(),
    '/account_corp_certification': (context) => AccountCorpCertification(),
    '/account_corp_proof': (context) => AccountCorpProof(),
    '/account_corp_info': (context) => AccountCorpInfo(),
    '/account_user_complete': (context) => AccountUserComplete(),
    '/account_corp_complete': (context) => AccountCorpComplete(),
    '/account_corp_noncomplete': (context) => AccountCorpNonComplete(),

    // 유저 커리어 입력 관련
    '/career_user_input_0': (context) => const UserCareerImage(userId: ''),
    '/career_user_input_1': (context) => const UserEducationInput(userId: ''),
    '/career_user_input_1_2': (context) => const UserCareerInput(userId: ''),
    '/career_user_input_2': (context) => const UserCareerInputJob(),
    '/career_user_input_2_2': (context) => const UserCareerInputJobType(),
    '/career_user_input_3': (context) => const UserCareerInputKeyWord(),
    '/career_user_input_add': (context) => const UserCareerbasicState(),
    '/career_user_input_3_2': (context) => const UserCareerInputSelfIntro(),
    '/career_user_input_4': (context) => UserCareerUploadFile(onUploadSuccess: (_) {}),
    '/career_user_input_4_1': (context) => UserCareerUploadFileJob(onUploadSuccess: (_) {}),

    // 기업 커리어 입력 관련
    '/career_corp_input_0': (context) => const CorpCareerImage(corpId: ''),
    '/career_corp_input_1': (context) => const CorpCareerInput(corpId: ''),
    '/career_corp_input_2': (context) => const CorpCareerInputData(corpId: ''),
    '/career_corp_input_3': (context) => const CorpCareerInputTarget(),
    '/career_corp_input_3_2': (context) => const CorpCareerInputTarget2(),
    '/career_corp_input_4': (context) => const CorpCareerInputKeyWord(),
    '/career_corp_input_4_3': (context) => const CorpCareerInputKeyWord3(),
    '/career_corp_input_5': (context) => const CorpCareerInputKeyWordIntro(),

    '/signup': (context) => const SignUpScreen(),
    '/login': (context) => const LoginScreen(),

    '/profile_user': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>? ??
          {};
      return UserProfile(
        userId: args['userId']?.toString() ?? '',
        currentUserType: args['currentUserType']?.toString() ?? 'user',
      );
    },
    '/profile_corp': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>? ??
          {};
      return CorpProfile(corpId: args['corpId']?.toString() ?? '');
    },

    '/hrm_page': (context) {
      return HrmPage(
        key: const ValueKey("hrm_page"),
      );
    },

    // 매칭
    '/match_card_all_list': (context) =>
        MatchCardAllList(title: '', userId: '', currentUserType: ''),
    '/match_card_all_list_corp': (context) =>
        MatchCardAllListCorp(title: '', corpId: ''),
    '/category_corp_page': (context) => CategoryCorpPage(),
    '/category_user_page': (context) => CategoryUserPage(),

    // SNS 회원가입
    '/account_sns': (context) => AccountSnsForm(),
    '/account_sns_apple': (context) => AccountSnsFormApple(),
    '/account_sns_kakao': (context) => AccountSnsFormKakao(),
    '/account_sns_unified': (context) => AccountSnsUnified(),
    '/account_sns_corp_unified': (context) => AccountSnsCorpUnified(),
    '/SubscriptionPage': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;
      return SubscriptionPage(
        userId: args['userId'] ?? '',
        corpId: args['corpId'] ?? '',
        currentUserType: args['currentUserType'] ?? '',
      );
    },
    '/SubscriptionPageUser': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;
      return SubscriptionPageUser(
        userId: args['userId'] ?? '',
        corpId: args['corpId'] ?? '',
        currentUserType: args['currentUserType'] ?? '',
      );
    },

    // 채팅/커뮤니케이션
    '/communication_main': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;
      return CommunicationHubPage(
        userId: args['userId'] ?? '',
        corpId: args['corpId'] ?? '',
        currentUserType: args['currentUserType'] ?? 'user',
      );
    },
    '/alarm_redirect': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;
      return ChatAlarmRedirectPage(
        userId: args['userId'],
        corpId: args['corpId'],
        currentUserType: args['currentUserType']!,
      );
    },
    '/chat_main': (context) {
      final args =
          ModalRoute.of(context)!.settings.arguments as Map<String, String>;
      return ChatMainPage(
        userId: args['userId']!,
        corpId: args['corpId']!,
        currentUserType: args['currentUserType']!,
      );
    },
    '/chat_detail': (context) {
      final args =
          ModalRoute.of(context)!.settings.arguments as Map<String, String>;
      return ChatDetailPage(
        userId: args['userId']!,
        corpId: args['corpId']!,
        currentUserType: args['currentUserType']!,
      );
    },
    '/my_info_page': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;
      return MyInfoPage(
        userId: args['userId'] ?? '',
        corpId: args['corpId'] ?? '',
        corpName: args['corpName'] ?? '',
        profileImageUrl: args['profileImageUrl'] ?? '',
        coin: args['coin'] ?? 0,
        currentUserType: args['currentUserType']!,
      );
    },
    '/option_page': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;
      return OptionPage(
        userId: args['userId'] ?? '',
        corpId: args['corpId'] ?? '',
        currentUserType: args['currentUserType']!,
      );
    },
    '/notic_and_event': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;
      return InAppNoticAndEvent(
        currentUserType: args['currentUserType']!,
      );
    },

    // 게시글/매칭 신규 구조
    '/job_post_list': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>? ??
          {};
      return JobPostListPage(
        currentUserType: args['currentUserType']?.toString() ?? 'user',
      );
    },
    '/job_post_detail': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;
      return JobPostDetailPage(
        postId: args['postId']?.toString() ?? '',
        currentUserType: args['currentUserType']?.toString() ?? 'user',
      );
    },
    '/job_post_create': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>? ??
          {};
      return JobPostCreatePage(
        currentUserType: args['currentUserType']?.toString() ?? 'user',
        postMode: args['postMode']?.toString() ?? '구해요',
        postId: args['postId']?.toString(),
      );
    },
    '/job_review_form': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;
      return JobReviewFormPage(
        matchId: args['matchId'] as int,
        currentUserType: args['currentUserType']?.toString() ?? 'user',
        targetUsername: args['targetUsername']?.toString() ?? '',
        isTargetApplicant: args['isTargetApplicant'] as bool? ?? false,
      );
    },
    '/proposal_history': (context) {
      final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>? ??
          {};
      return ProposalHistoryPage(
        currentUserType: args['currentUserType']?.toString() ?? 'user',
      );
    },
  };
}

