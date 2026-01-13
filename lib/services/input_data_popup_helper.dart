import 'package:flutter/material.dart';
import 'input_data_checker.dart';
import '../components/popup/input_data_missing_popup.dart';
import '../input_data/user/0_upload_shape.dart';
import '../input_data/user/1_input_school.dart';
import '../input_data/user/2_input_career.dart';
import '../input_data/user/3_select_job_category.dart';
import '../input_data/user/4_select_work_type.dart';
import '../input_data/user/5_select_personality.dart';
import '../input_data/corp/0_upload_shape.dart';
import '../input_data/corp/1_select_info.dart';
import '../input_data/corp/4_select_target_info.dart';

/// 입력 데이터 누락 팝업 표시 헬퍼
class InputDataPopupHelper {
  /// 입력 데이터 누락 체크 및 팝업 표시
  static Future<void> checkAndShowPopup(
    BuildContext context, {
    String? userId,
    String? corpId,
    required String userType,
  }) async {
    if (!context.mounted) return;

    InputDataCheckResult? checkResult;

    if (userType == 'user' && userId != null && userId != "-1") {
      checkResult = await InputDataChecker.checkUserData(userId);
    } else if (userType == 'corp' && corpId != null && corpId != "-1") {
      checkResult = await InputDataChecker.checkCorpData(corpId);
    }

    if (checkResult == null) return;

    final popupType = checkResult.popupType;
    if (popupType == null) return;

    if (!context.mounted) return;

    // 약간의 지연 (화면이 완전히 로드될 때까지 대기)
    await Future.delayed(const Duration(milliseconds: 500));
    if (!context.mounted) return;

    InputDataMissingPopupType popupTypeEnum;
    switch (popupType) {
      case 1:
        popupTypeEnum = InputDataMissingPopupType.popup1;
        break;
      case 2:
        popupTypeEnum = InputDataMissingPopupType.popup2;
        break;
      case 3:
        popupTypeEnum = InputDataMissingPopupType.popup3;
        break;
      default:
        return;
    }

    // 입력 페이지로 이동하는 함수
    void navigateToInputPage() {
      if (checkResult?.targetRoute == null) return;

      final route = checkResult!.targetRoute!;
      final popupTypeForPage = popupType; // 팝업 타입 전달
      
      if (userType == 'user' && userId != null) {
        switch (route) {
          case '/career_user_input_0':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserCareerImage(
                  userId: userId,
                  popupType: popupTypeForPage, // 팝업 타입 전달
                ),
              ),
            );
            break;
          case '/career_user_input_1':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserEducationInput(
                  userId: userId,
                  popupType: popupTypeForPage, // 팝업 타입 전달
                ),
              ),
            );
            break;
          case '/career_user_input_1_2':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserCareerInput(
                  userId: userId,
                  popupType: popupTypeForPage, // 팝업 타입 전달
                ),
              ),
            );
            break;
          case '/career_user_input_2':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserCareerInputJob(
                  popupType: popupTypeForPage, // 팝업 타입 전달
                ),
              ),
            );
            break;
          case '/career_user_input_2_2':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserCareerInputJobType(
                  popupType: popupTypeForPage, // 팝업 타입 전달
                ),
              ),
            );
            break;
          case '/career_user_input_3':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserCareerInputKeyWord(
                  popupType: popupTypeForPage, // 팝업 타입 전달
                ),
              ),
            );
            break;
        }
      } else if (userType == 'corp' && corpId != null) {
        switch (route) {
          case '/career_corp_input_0':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CorpCareerImage(
                  corpId: corpId,
                  popupType: popupTypeForPage, // 팝업 타입 전달
                ),
              ),
            );
            break;
          case '/career_corp_input_1':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CorpCareerInput(
                  corpId: corpId,
                  popupType: popupTypeForPage, // 팝업 타입 전달
                ),
              ),
            );
            break;
          case '/career_corp_input_3':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CorpCareerInputTarget(
                  popupType: popupTypeForPage, // 팝업 타입 전달
                ),
              ),
            );
            break;
        }
      }
    }

    // 팝업 표시
    await showInputDataMissingPopup(
      context: context,
      popupType: popupTypeEnum,
      userType: userType,
      onInputPressed: navigateToInputPage,
    );
  }
}

