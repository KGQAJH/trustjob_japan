import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class BottomNavigationBarWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    double iconSize = 25; // 아이콘의 가로 크기 설정
    double fontSize = 12; // 텍스트의 폰트 크기 설정

    return BottomAppBar(
      color: Color(0xFF2F2043),
      child: Container(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          crossAxisAlignment: CrossAxisAlignment.start, // 아이템들이 상단에 배치되도록 설정
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: buildNavItem('홈', 'assets/icon_img/btn_home_cheked.svg', Colors.white, iconSize, fontSize),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: buildNavItem('커뮤니티', 'assets/icon_img/btn_chat_nomal.svg', Color(0xFF7851A9), iconSize, fontSize),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: buildNavItem('AI 매칭', 'assets/icon_img/btn_match_nomal.svg', Color(0xFF7851A9), iconSize, fontSize),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: buildNavItem('잡챗', 'assets/icon_img/btn_chat.svg', Color(0xFF7851A9), iconSize, fontSize),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: buildNavItem('내 정보', 'assets/icon_img/btn_info_nomal.svg', Color(0xFF7851A9), iconSize, fontSize),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildNavItem(String label, String iconPath, Color color, double iconSize, double fontSize) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          iconPath,
          width: iconSize,
          height: iconSize,
          color: color,
        ),
        SizedBox(height: 4), // 아이콘과 텍스트 사이의 간격
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontFamily: 'NotoSansKR-Regular',
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
