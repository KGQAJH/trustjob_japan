import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class WidthTabMenu extends StatefulWidget {
  final TabController tabController;
  final Function(String) onSubCategorySelected;

  const WidthTabMenu(
      {Key? key,
      required this.tabController,
      required this.onSubCategorySelected})
      : super(key: key);

  @override
  _WidthTabMenuState createState() => _WidthTabMenuState();
}

class _WidthTabMenuState extends State<WidthTabMenu> {
  Map<String, List<String>> subCategories = {
    '추천': ['전체', '인기', '신규'],
    '요식업': ['서빙', '바리스타', '주방보조', '조리사'],
    '스포츠': ['골프', '축구', '헬스', '수영'],
    '딜리버리': ['배달', '택배', '이사', '퀵서비스'],
    '건축업': ['미장', '도배', '전기', '설비'],
  };

  String _selectedMainCategory = '추천';
  String _selectedSubCategory = '전체';

  @override
  void initState() {
    super.initState();
    _selectedMainCategory = '추천';
    _selectedSubCategory = subCategories[_selectedMainCategory]![0];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 120,
          color: Color(0xFFF3F3F3),
          child: TabBar(
            controller: widget.tabController,
            isScrollable: false,
            labelColor: Color.fromARGB(255, 0, 0, 0),
            unselectedLabelColor: Colors.black,
            indicatorColor: Color.fromARGB(255, 0, 0, 0),
            indicatorWeight: 4,
            indicatorSize: TabBarIndicatorSize.label,
            indicatorPadding: EdgeInsets.zero,
            labelPadding: EdgeInsets.symmetric(horizontal: 0),
            onTap: (index) {
              setState(() {
                _selectedMainCategory = subCategories.keys.toList()[index];
                _selectedSubCategory = subCategories[_selectedMainCategory]![0];
              });
            },
            tabs: [
              _buildMainTab('추천', '', Icons.star),
              _buildMainTab(
                  '요식업',
                  'assets/icon_img/items/category_1/item_icon_1.svg',
                  Icons.restaurant),
              _buildMainTab(
                  '스포츠',
                  'assets/icon_img/items/category_2/item_icon_1.svg',
                  Icons.sports),
              _buildMainTab(
                  '딜리버리',
                  'assets/icon_img/items/category_3/item_icon_1.svg',
                  Icons.delivery_dining),
              _buildMainTab(
                  '건축업',
                  'assets/icon_img/items/category_4/item_icon_1.svg',
                  Icons.construction),
            ],
          ),
        ),
        Container(
          color: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 10),
          child: SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 20),
              itemCount: subCategories[_selectedMainCategory]!.length,
              itemBuilder: (context, index) {
                String sub = subCategories[_selectedMainCategory]![index];
                bool isSelected = _selectedSubCategory == sub;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedSubCategory = sub;
                    });
                    widget.onSubCategorySelected(sub);
                  },
                  child: Container(
                    margin: EdgeInsets.only(right: 10),
                    padding: EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Color.fromARGB(255, 0, 0, 0)
                          : Colors.white,
                      border: Border.all(
                          color: Color.fromARGB(255, 0, 0, 0), width: 1.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      sub,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? Colors.white
                            : Color.fromARGB(255, 0, 0, 0),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMainTab(String label, String imagePath, IconData fallbackIcon) {
    return SizedBox(
      width: MediaQuery.of(context).size.width / 5,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: _loadIcon(imagePath, fallbackIcon),
          ),
          SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _loadIcon(String path, IconData fallbackIcon) {
    return path.isEmpty
        ? Icon(fallbackIcon, size: 48)
        : FutureBuilder(
            future: _checkAssetExists(path),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.done &&
                  snapshot.data == true) {
                return SvgPicture.asset(
                  path,
                  width: 48,
                  height: 48,
                  fit: BoxFit.contain,
                );
              } else {
                return Icon(fallbackIcon, size: 48);
              }
            },
          );
  }

  Future<bool> _checkAssetExists(String asset) async {
    try {
      await DefaultAssetBundle.of(context).load(asset);
      return true;
    } catch (_) {
      return false;
    }
  }
}
