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
    // '요식업' 탭만 있으므로 length를 1로 설정
    _tabController = TabController(length: 1, vsync: this);
    _tabController.index = 0; // 초기 인덱스 설정

    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: 15),

          // --------------------
          // 탭별 내용 (요식업만)
          // --------------------
          AnimatedSize(
            duration: Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              child: _showAll
                  ? SingleChildScrollView(
                      child: _buildCategoryView('요식업'),
                    )
                  : SizedBox(
                      height: 250,
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildCategoryView('요식업'),
                        ],
                      ),
                    ),
            ),
          ),
          SizedBox(height: 15),
          Divider(thickness: 0.5, height: 5, color: Colors.black54),

          // --------------------
          // "모든 업종 자세히 보기" 버튼
          // --------------------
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

          // 만약 아래에 다른 위젯이 있다면 추가로 배치
          SizedBox(height: 20),
          _buildSomeOtherWidget(),
        ],
      ),
    );
  }

  /// 탭(요식업) 빌드
  Widget _buildTab(double screenWidth, String label) {
    return Container(
      width: screenWidth,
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

  /// 요식업 카테고리의 GridView 빌드
  Widget _buildCategoryView(String category) {
    // 요식업 카테고리의 아이템들만 정의
    List<Map<String, String>> items = [
      {
        'label': '내 주변 업체',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_1.svg'
      },
      {
        'label': 'VIP 업체',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_2.svg'
      },
      {
        'label': '인기가 좋은 업체',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_3.svg'
      },
      {
        'label': '바리스타',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_4.svg'
      },
      {
        'label': '일반음식점',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_5.svg'
      },
      {
        'label': '레스토랑',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_6.svg'
      },
      {
        'label': '패밀리 레스토랑',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_7.svg'
      },
      {
        'label': '패스트푸드점',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'
      },
      {
        'label': '치킨/피자 전문점',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'
      },
      {
        'label': '커피 전문점',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'
      },
      {
        'label': '아이스크림/디저트',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'
      },
      {
        'label': '베이커리/도넛/떡',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'
      },
      {
        'label': '호프/일반 주점',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'
      },
      {
        'label': '바(Bar)',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'
      },
      {
        'label': '급식/푸드 시스템',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'
      },
      {
        'label': '도시락/반찬',
        'imagePath': 'assets/icon_img/items/category_1/item_icon_8.svg'
      },
    ];

    // 기본 10개 노출 -> 확장 시 전체 목록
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
                fontSize: 10,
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

  /// 다른 위젯 예시
  Widget _buildSomeOtherWidget() {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 20),
      child: Text(
        '내 주변 최근 채용 등록 업체!',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
