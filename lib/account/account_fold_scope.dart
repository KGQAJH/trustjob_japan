import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AccountFoldScope extends StatelessWidget {
  const AccountFoldScope({
    super.key,
    required this.child,
  });

  final Widget child;

  bool _isFold(BuildContext context) {
    final size = MediaQuery.of(context).size;
    if (size.height == 0) return false;
    return (size.width / size.height) > 0.6;
  }

  @override
  Widget build(BuildContext context) {
    if (!_isFold(context)) {
      return child;
    }

    return ScreenUtilInit(
      // 세로 공간을 더 확보하기 위해 디자인 높이를 늘려 전체 비율을 축소
      designSize: const Size(390, 920),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, _) => child,
    );
  }
}
