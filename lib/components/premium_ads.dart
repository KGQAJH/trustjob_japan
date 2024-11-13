import 'package:flutter/material.dart';

class PremiumAds extends StatelessWidget {
  final double screenWidth;
  final double screenHeight;

  PremiumAds({required this.screenWidth, required this.screenHeight});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: screenWidth,
      color: Colors.white,
      padding: EdgeInsets.all(screenWidth * 0.03),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '내 주변 최근 채용 등록 업체!',
            style: TextStyle(
              color: Colors.black,
              fontSize: screenWidth * 0.035,
              fontFamily: 'NotoSansKR-Bold',
              fontWeight: FontWeight.w700,
              height: 2,
            ),
          ),
          SizedBox(height: screenHeight * 0.005),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildCompanyItem('홈플러스', 'assets/icon_corp/item_nomal.svg'),
                _buildCompanyItem('CU', 'assets/icon_corp/item_nomal.svg'),
                _buildCompanyItem('GS25', 'assets/icon_corp/item_nomal.svg'),
                _buildCompanyItem('짬뽕지존', 'assets/icon_corp/item_nomal.svg'),
                _buildCompanyItem('삼성스토어', 'assets/icon_corp/item_nomal.svg'),
                _buildCompanyItem('LG', 'assets/icon_corp/item_nomal.svg'),
              ],
            ),
          ),
          SizedBox(height: screenHeight * 0.005),
        ],
      ),
    );
  }

  Widget _buildCompanyItem(String name, String imagePath, {Color color = Colors.grey}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.02),
      child: Column(
        children: [
          Container(
            width: screenWidth * 0.12,
            height: screenWidth * 0.12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.rectangle,
              borderRadius: BorderRadius.circular(screenWidth * 0.03),
            ),
            child: imagePath.isNotEmpty
                ? Image.asset(imagePath, fit: BoxFit.cover)
                : Center(
                    child: Text(
                      name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: screenWidth * 0.025,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
          ),
          SizedBox(height: screenWidth * 0.02),
          Text(
            name,
            style: TextStyle(
              color: Colors.black,
              fontSize: screenWidth * 0.03,
              fontFamily: 'NotoSansKR-Regular',
              fontWeight: FontWeight.w400,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
