import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';


class AccountType extends StatefulWidget {
  const AccountType({super.key});

  @override
  State<AccountType> createState() => _AccountTypeState();
}

class _AccountTypeState extends State<AccountType> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              child: Column(
                children: [
                  SizedBox(height: 40.h),
                  buildAccountTypeCard(
                    context: context,
                    svgPath: 'assets/icon_img/account/user_type.svg',
                    title: '일반 회원',
                    description: '채용 공고를 열람하고,\n마음에 드는 기업에 지원할 수 있어요.',
                    routeName: '/account_tcu',
                  ),
                  SizedBox(height: 40.h),
                  buildAccountTypeCard(
                    context: context,
                    svgPath: 'assets/icon_img/account/corp_type.svg',
                    title: '기업 회원',
                    description: '기업 인증을 통해\n채용 공고를 등록하고 인재를 찾을 수 있어요.',
                    routeName: '/account_tcu',
                  ),
                  SizedBox(height: 40.h),
                ],
              ),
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
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [ // ✅ children 배열 안으로 이동해야 함
            SizedBox(
              height: 150.h,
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
                        width: 300.w,
                        height: 180.h,
                        color: paintColor,
                      ),
                    ),
                  ),
                  Center(
                    child: SvgPicture.asset(
                      svgPath,
                      width: 120.w,
                      height: 120.h,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              description,
              style: TextStyle(
                fontSize: 16.sp,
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
