import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class TabMenu extends StatefulWidget {
  @override
  _TabMenuState createState() => _TabMenuState();
}

class _TabMenuState extends State<TabMenu> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.index = 0; // 초기 인덱스를 0으로 설정하여 오류 방지
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: Color(0xFFF3F3F3), // 탭 메뉴 영역 배경색
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.black,
            unselectedLabelColor: Colors.grey,
            indicatorPadding: EdgeInsets.only(left: 0, right: 0, top: 7),
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            tabs: [
              _buildTab(screenWidth, '요식업'),
              _buildTab(screenWidth, '스포츠'),
              _buildTab(screenWidth, '딜리버리'),
              _buildTab(screenWidth, '건축업'),
            ],
          ),
        ),
        SizedBox(height: 15),
        Container(
          height: 280, // 전체 높이를 고정합니다.
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(12),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 220, // GridView의 높이를 고정합니다.
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildCategoryView('요식업'),
                    _buildCategoryView('스포츠'),
                    _buildCategoryView('딜리버리'),
                    _buildCategoryView('건축업'),
                  ],
                ),
              ),
              SizedBox(height: 15),
              Divider(thickness: 0.5, height: 5, color: Colors.black54),
              Container(
                height: 40,
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "모든 업종",
                      style: TextStyle(
                        fontSize: 13,
                        fontFamily: 'NotoSansKR-Bold',
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(width: 4),
                    Text(
                      "자세히 보기",
                      style: TextStyle(
                        fontSize: 13,
                        fontFamily: 'NotoSansKR-Regular',
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(width: 4),
                    SvgPicture.asset(
                      'assets/icon_img/more.svg',
                      width: 15,
                      height: 15,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTab(double screenWidth, String label) {
    return Container(
      width: screenWidth / 4,
      height: 45,
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontFamily: 'NotoSansKR-Bold',
        ),
      ),
    );
  }

  Widget _buildCategoryView(String category) {
    List<Map<String, String>> items;

    if (category == '요식업') {
      items = [
        {'label': '치킨', 'imagePath': 'assets/icon_img/items/category_1/item_icon_1.svg'},
        {'label': '중식', 'imagePath': 'assets/icon_img/items/category_1/item_icon_2.svg'},
        {'label': '일식', 'imagePath': 'assets/icon_img/items/category_1/item_icon_3.svg'},
        {'label': '양식', 'imagePath': 'assets/icon_img/items/category_1/item_icon_4.svg'},
        {'label': '한식', 'imagePath': 'assets/icon_img/items/category_1/item_icon_5.svg'},
        {'label': '패스트푸드', 'imagePath': 'assets/icon_img/items/category_1/item_icon_6.svg'},
        {'label': '카페', 'imagePath': 'assets/icon_img/items/category_1/item_icon_7.svg'},
        {'label': '호프', 'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'},
      ];
    } else if (category == '스포츠') {
    items = [
      {'label': '골프', 'imagePath': 'assets/icon_img/items/category_2/item_icon_1.svg'},
      {'label': '축구', 'imagePath': 'assets/icon_img/items/category_2/item_icon_2.svg'},
      {'label': '당구', 'imagePath': 'assets/icon_img/items/category_2/item_icon_3.svg'},
      {'label': '헬스', 'imagePath': 'assets/icon_img/items/category_2/item_icon_4.svg'},
    ];
    } else if (category == '딜리버리') {
      items = [
        {'label': '배달', 'imagePath': 'assets/icon_img/items/category_3/item_icon_1.svg'},
        {'label': '택배', 'imagePath': 'assets/icon_img/items/category_3/item_icon_1.svg'},
        {'label': '이사', 'imagePath': 'assets/icon_img/items/category_3/item_icon_1.svg'},
      ];
    } else {
      items = [
        {'label': '일용직', 'imagePath': 'assets/icon_img/items/category_4/item_icon_1.svg'},
        {'label': '미장', 'imagePath': 'assets/icon_img/items/category_4/item_icon_2.svg'},
        {'label': '도배', 'imagePath': 'assets/icon_img/items/category_4/item_icon_3.svg'},
      ];
    }

    while (items.length < 10) {
      items.add({'label': '임시', 'imagePath': 'assets/icon_img/items/placeholder.svg'});
    }

    double itemSize = (MediaQuery.of(context).size.width - 60) / 5;

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 10.0,
        crossAxisSpacing: 5.0,
        childAspectRatio: itemSize / (itemSize + 30),
      ),
      itemCount: 10,
      itemBuilder: (context, index) {
        bool isPlaceholder = items[index]['label'] == '임시';

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: itemSize,
              height: itemSize,
              decoration: BoxDecoration(
                color: Color(0xFFF3F3F3),
                borderRadius: BorderRadius.circular(15),
              ),
              child: SvgPicture.asset(
                items[index]['imagePath']!,
                fit: BoxFit.scaleDown,
              ),
            ),
            SizedBox(height: 8),
            Text(
              items[index]['label']!,
              style: TextStyle(
                fontSize: 13,
                fontFamily: 'NotoSansKR-Regular',
                color: isPlaceholder ? Colors.grey : Colors.black,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
      physics: NeverScrollableScrollPhysics(),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
