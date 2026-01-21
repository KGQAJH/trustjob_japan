import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'account_fold_scope.dart';


class AccountType extends StatefulWidget {
  const AccountType({super.key});

  @override
  State<AccountType> createState() => _AccountTypeState();
}

class _AccountTypeState extends State<AccountType> {
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final aspectRatio = size.width / size.height;
    final isWideScreen = aspectRatio > 0.6; // 폴드 디바이스 감지

    return AccountFoldScope(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            TopNavigationAccount(
              title: '회원 유형',
              highlightedStep: 1,
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: isWideScreen
                    ? _buildHorizontalLayout(context) // 폴드: 가로 레이아웃
                    : _buildVerticalLayout(context),  // 일반: 세로 레이아웃
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 세로 레이아웃 (일반 디바이스)
  Widget _buildVerticalLayout(BuildContext context) {
    return Column(
      children: [
        SizedBox(height: 40.h),
        buildAccountTypeCard(
          context: context,
          svgPath: 'assets/icon_img/account/user_type.svg',
          title: '일반 회원',
          description: '채용 공고를 열람하고,\n마음에 드는 업체에 지원할 수 있어요.',
          routeName: '/account_tcu',
        ),
        SizedBox(height: 40.h),
        buildAccountTypeCard(
          context: context,
          svgPath: 'assets/icon_img/account/corp_type.svg',
          title: '업체 회원',
          description: '업체 인증을 통해\n채용 공고를 등록하고 인재를 찾을 수 있어요.',
          routeName: '/account_tcu',
        ),
        SizedBox(height: 40.h),
      ],
    );
  }

  // 가로 레이아웃 (폴드 디바이스)
  Widget _buildHorizontalLayout(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 40.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: buildAccountTypeCard(
              context: context,
              svgPath: 'assets/icon_img/account/user_type.svg',
              title: '일반 회원',
              description: '채용 공고를 열람하고,\n마음에 드는 업체에 지원할 수 있어요.',
              routeName: '/account_tcu',
              isCompact: true, // 가로 레이아웃용 컴팩트 모드
            ),
          ),
          SizedBox(width: 24.w),
          Expanded(
            child: buildAccountTypeCard(
              context: context,
              svgPath: 'assets/icon_img/account/corp_type.svg',
              title: '업체 회원',
              description: '업체 인증을 통해\n채용 공고를 등록하고 인재를 찾을 수 있어요.',
              routeName: '/account_tcu',
              isCompact: true, // 가로 레이아웃용 컴팩트 모드
            ),
          ),
        ],
      ),
    );
  }

  Widget buildAccountTypeCard({
    required BuildContext context,
    required String svgPath,
    required String title,
    required String description,
    required String routeName,
    bool isCompact = false,
  }) {
    final paintColor = svgPath.contains('user')
        ? const Color(0xFFD1E8D1)
        : const Color(0xFFFBE3E3);

    return GestureDetector(
      onTap: () async {
        final type = svgPath.contains('user') ? 'user' : 'corp';

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('selectedAccountType', type);

        Navigator.pushNamed(
          context,
          routeName,
          arguments: {'type': type},
        );
      },
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 8.w : 24.w,
          vertical: isCompact ? 4.h : 16.h,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [ // ✅ children 배열 안으로 이동해야 함
            SizedBox(
              height: isCompact ? 120.h : 150.h,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: 0.h,
                    left: 0.w,
                    right: 0.w,
                    child: Center(
                      child: SvgPicture.asset(
                        'assets/icon_img/account/paint.svg',
                        width: isCompact ? 240.w : 300.w,
                        height: isCompact ? 140.h : 180.h,
                        color: paintColor,
                      ),
                    ),
                  ),
                  Center(
                    child: SvgPicture.asset(
                      svgPath,
                      width: isCompact ? 96.w : 120.w,
                      height: isCompact ? 96.h : 120.h,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: isCompact ? 8.h : 12.h),
            Text(
              title,
              style: TextStyle(
                fontSize: isCompact ? 18.sp : 20.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: isCompact ? 4.h : 8.h),
            Text(
              description,
              style: TextStyle(
                fontSize: isCompact ? 12.sp : 16.sp,
                color: Colors.black54,
                height: 1.5.h,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
