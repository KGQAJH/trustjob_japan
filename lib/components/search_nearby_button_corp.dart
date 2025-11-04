import 'package:flutter/material.dart';
import 'package:trustjob/search_main_page.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 주변 검색으로 이동 버튼
///
/// • 기존 광고 카드(폭:가로 2칸, childAspectRatio=0.50)의 **높이를 2 배**로 계산해 만듭니다.
/// • 배경은 흰색, 테두리 검은색(2 px)
/// • 가운데에 지도 아이콘, 아래에 "주변 검색으로 이동" 텍스트
/// • 탭하면 `SearchType()` 페이지로 `Navigator.push`
class SearchNearbyButtonCorp extends StatelessWidget {
  const SearchNearbyButtonCorp({Key? key}) : super(key: key);

  /// 아이콘 경로 (프로젝트에 복사한 PNG 혹은 SVG)
  static const _iconAsset = 'assets/icon_img/map_button.svg';

  /// 광고 카드와 동일한 계산식:
  ///   crossAxisCount = 2,  mainAxisSpacing = 10,  childAspectRatio = 0.50
  double _calculateButtonHeight(double screenWidth) {
    const hPad = 10; // match_card_all_list 좌·우 padding
    const spacing = 10; // 카드 사이 간격
    const ratio = 0.50; // childAspectRatio (W/H)

    final cardWidth = (screenWidth - hPad * 2 - spacing) / 2;
    final cardHeight = cardWidth / ratio;
    return cardHeight * 0.5; // ← 2 배
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final buttonH = _calculateButtonHeight(screenW);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => const SearchMainPage(
                  currentUserType: 'corp',
                  initialTabIndex: 0, // 근처 탭
                )),
      ),
      child: Container(
        height: buttonH,
        width: double.infinity, // 2칸 모두 차지
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: buttonH * 0.45 * 1.5,
              child: SvgPicture.asset(_iconAsset, fit: BoxFit.contain),
            ),
            const SizedBox(height: 12),
            const Text(
              '주변에 인재들이 있는지 찾아볼까요!?',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black),
            ),
          ],
        ),
      ),
    );
  }
}
