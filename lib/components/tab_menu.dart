import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class TabMenu extends StatefulWidget {
  @override
  _TabMenuState createState() => _TabMenuState();
}

class _TabMenuState extends State<TabMenu> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _showAll = false; // 확장 여부를 관리하는 상태 변수

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.index = 0; // 초기 인덱스를 0으로 설정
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
        // AnimatedSize를 사용하여 높이가 부드럽게 변화하도록 합니다.
        AnimatedSize(
          duration: Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: Container(
            // 확장 상태에 따라 전체 영역 높이를 제한하지 않습니다.
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // _showAll 상태에 따라 고정 높이 또는 자연스럽게 확장
                _showAll
                    ? TabBarView(
                        controller: _tabController,
                        physics: NeverScrollableScrollPhysics(),
                        children: [
                          _buildCategoryView('요식업'),
                          _buildCategoryView('스포츠'),
                          _buildCategoryView('딜리버리'),
                          _buildCategoryView('건축업'),
                        ],
                      )
                    : SizedBox(
                        height: 220, // 기본 상태에서는 220 높이로 제한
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
                // InkWell로 감싸 클릭 시 _showAll 상태 토글
                InkWell(
                  onTap: () {
                    setState(() {
                      _showAll = !_showAll;
                    });
                  },
                  child: Container(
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
                          _showAll ? "간략히 보기" : "자세히 보기",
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
                ),
              ],
            ),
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
        {
          'label': '치킨',
          'imagePath': 'assets/icon_img/items/category_1/item_icon_1.svg'
        },
        {
          'label': '중식',
          'imagePath': 'assets/icon_img/items/category_1/item_icon_2.svg'
        },
        {
          'label': '일식',
          'imagePath': 'assets/icon_img/items/category_1/item_icon_3.svg'
        },
        {
          'label': '양식',
          'imagePath': 'assets/icon_img/items/category_1/item_icon_4.svg'
        },
        {
          'label': '한식',
          'imagePath': 'assets/icon_img/items/category_1/item_icon_5.svg'
        },
        {
          'label': '패스트푸드',
          'imagePath': 'assets/icon_img/items/category_1/item_icon_6.svg'
        },
        {
          'label': '카페',
          'imagePath': 'assets/icon_img/items/category_1/item_icon_7.svg'
        },
        {
          'label': '호프',
          'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'
        },
      ];
    } else if (category == '스포츠') {
      items = [
        {
          'label': '골프',
          'imagePath': 'assets/icon_img/items/category_2/item_icon_1.svg'
        },
        {
          'label': '축구',
          'imagePath': 'assets/icon_img/items/category_2/item_icon_2.svg'
        },
        {
          'label': '당구',
          'imagePath': 'assets/icon_img/items/category_2/item_icon_3.svg'
        },
        {
          'label': '헬스',
          'imagePath': 'assets/icon_img/items/category_2/item_icon_4.svg'
        },
      ];
    } else if (category == '딜리버리') {
      items = [
        {
          'label': '배달',
          'imagePath': 'assets/icon_img/items/category_3/item_icon_1.svg'
        },
        {
          'label': '택배',
          'imagePath': 'assets/icon_img/items/category_3/item_icon_1.svg'
        },
        {
          'label': '이사',
          'imagePath': 'assets/icon_img/items/category_3/item_icon_1.svg'
        },
      ];
    } else {
      items = [
        {
          'label': '일용직',
          'imagePath': 'assets/icon_img/items/category_4/item_icon_1.svg'
        },
        {
          'label': '미장',
          'imagePath': 'assets/icon_img/items/category_4/item_icon_2.svg'
        },
        {
          'label': '도배',
          'imagePath': 'assets/icon_img/items/category_4/item_icon_3.svg'
        },
      ];
    }

    // 기본 10개 노출 후 확장 시 전체 아이템을 보여줍니다.
    while (items.length < 10) {
      items.add({
        'label': '임시',
        'imagePath': 'assets/icon_img/items/placeholder.svg'
      });
    }

    double itemSize = (MediaQuery.of(context).size.width - 60) / 5;

    return GridView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 10.0,
        crossAxisSpacing: 5.0,
        childAspectRatio: itemSize / (itemSize + 30),
      ),
      // _showAll 상태에 따라 전체 아이템 또는 처음 10개만 노출
      itemCount: _showAll ? items.length : 10,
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
      // 스크롤을 막아 자연스럽게 높이가 확장되도록 합니다.
      physics: NeverScrollableScrollPhysics(),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
