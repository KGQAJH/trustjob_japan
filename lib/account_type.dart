import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_nv_account.dart';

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
          const FixedBar(),
          TopNavigationAccount(
            title: '회원 유형',
            highlightedStep: 1,
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  buildAccountTypeCard(
                    context: context,
                    svgPath: 'assets/icon_img/account/user_type.svg',
                    title: '일반 회원',
                    description: '채용 공고를 열람하고,\n마음에 드는 기업에 지원할 수 있어요.',
                    routeName: '/account_tcu',
                  ),
                  const SizedBox(height: 60),
                  buildAccountTypeCard(
                    context: context,
                    svgPath: 'assets/icon_img/account/corp_type.svg',
                    title: '기업 회원',
                    description: '기업 인증을 통해\n채용 공고를 등록하고 인재를 찾을 수 있어요.',
                    routeName: '/account_tcu',
                  ),
                  const SizedBox(height: 60),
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
      onTap: () => Navigator.pushNamed(
        context,
        routeName,
        arguments: {
          'type': svgPath.contains('user') ? 'user' : 'corp',
        },
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [ // ✅ children 배열 안으로 이동해야 함
            SizedBox(
              height: 150,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: SvgPicture.asset(
                        'assets/icon_img/account/paint.svg',
                        width: 300,
                        height: 180,
                        color: paintColor,
                      ),
                    ),
                  ),
                  Center(
                    child: SvgPicture.asset(
                      svgPath,
                      width: 120,
                      height: 120,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black54,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}


class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
