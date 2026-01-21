import 'package:flutter/material.dart';
import 'input_data_checker.dart';
import '../components/popup/input_data_missing_popup.dart';
import '../my_profile/user/profile_user.dart';
import '../my_profile/corp/profile_corp.dart';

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

    // 프로필 페이지로 이동하는 함수 (회원 타입별)
    void navigateToProfilePage() {
      if (!context.mounted) return;
      
      if (userType == 'user' && userId != null && userId != "-1") {
        // User 프로필 페이지로 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => UserProfile(
              userId: userId,
              currentUserType: 'user',
              fromPopup: true,
            ),
          ),
        );
      } else if (userType == 'corp' && corpId != null && corpId != "-1") {
        // Corp 프로필 페이지로 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CorpProfile(
              corpId: corpId,
              currentUserType: 'corp',
              fromPopup: true,
            ),
          ),
        );
      }
    }

    // 팝업 표시
    await showInputDataMissingPopup(
      context: context,
      popupType: popupTypeEnum,
      userType: userType,
      onInputPressed: navigateToProfilePage,
    );
  }
}

