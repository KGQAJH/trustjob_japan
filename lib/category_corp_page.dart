import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/width_tab_menu.dart';
import 'components/ads_company.dart';

class CategoryCorpPage extends StatefulWidget {
  @override
  _CategoryCorpPageState createState() => _CategoryCorpPageState();
}

class _CategoryCorpPageState extends State<CategoryCorpPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _companyList = [];
  String _selectedSort = '기본순';

  final List<String> categories = ['추천', '요식업', '스포츠', '딜리버리', '건축업'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: categories.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _fetchCompanies();
      });
    });
    _fetchCompanies(); // 초기 데이터 불러오기
  }

  /// ✅ DB에서 회사 목록 가져오기
  Future<void> _fetchCompanies() async {
    final String selectedCategory = categories[_tabController.index];
    final response = await http.get(
      Uri.parse(
          'http://43.203.226.194:3000/search_companies?category=$selectedCategory&sort=$_selectedSort'),
    );

    if (response.statusCode == 200) {
      setState(() {
        _companyList =
            List<Map<String, dynamic>>.from(json.decode(response.body));
      });
    } else {
      throw Exception('회사 데이터를 불러오는 데 실패했습니다.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          SizedBox(height: 30),
          TopNavigationBarNomalForm(title: '검색'),
          WidthTabMenu(
            tabController: _tabController,
            onSubCategorySelected: (selectedSub) {
              setState(() {
                _fetchCompanies();
              });
            },
          ),
          AdComponent(), // 광고 컴포넌트
          SizedBox(height: 10),
          _buildSortMenu(),
          Expanded(
            child: _buildCompanyList(),
          ),
        ],
      ),
    );
  }

  /// ✅ 정렬 메뉴 (기본순, 점수순, 거리순)
  Widget _buildSortMenu() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 10),
      child: Wrap(
        spacing: 10,
        children: ['기본순', '점수순', '거리순'].map((label) {
          return ChoiceChip(
            label: Text(label),
            selected: _selectedSort == label,
            onSelected: (bool selected) {
              setState(() {
                _selectedSort = label;
                _fetchCompanies();
              });
            },
          );
        }).toList(),
      ),
    );
  }

  /// ✅ 회사 목록 출력 (광고와 동일한 UI)
  Widget _buildCompanyList() {
    final String selectedCategory = categories[_tabController.index];

    // 🔹 현재 선택된 카테고리와 일치하는 데이터만 필터링
    List<Map<String, dynamic>> filteredCompanies = _companyList
        .where((company) => company['category'] == selectedCategory)
        .toList();

    return ListView.builder(
      itemCount: filteredCompanies.length,
      itemBuilder: (context, index) {
        final company = filteredCompanies[index];
        return _buildCompanyCard(company);
      },
    );
  }

  /// ✅ 회사 카드 UI (광고 스타일과 동일)
  Widget _buildCompanyCard(Map<String, dynamic> company) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 5,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔹 이미지 섹션
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
            child: company['logo'] != null && company['logo'].isNotEmpty
                ? Image.network(
                    company["logo"],
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.business,
                      size: 80,
                      color: Colors.grey,
                    ),
                  )
                : Icon(
                    Icons.business,
                    size: 80,
                    color: Colors.grey,
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔹 배지 (배달비, 쿠폰 등)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    "",
                    style: TextStyle(fontSize: 10),
                  ),
                ),
                SizedBox(height: 8),
                // 🔹 회사 이름
                Text(
                  company["name"],
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.star, color: Colors.yellow, size: 16),
                    SizedBox(width: 4),
                    Text("${company['rating']}"),
                    SizedBox(width: 10),
                    Icon(Icons.access_time, color: Colors.blue, size: 16),
                    SizedBox(width: 4),
                    Text("${company['deliveryTime']}"),
                  ],
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.local_shipping, color: Colors.green, size: 16),
                    SizedBox(width: 4),
                    Text("${company['deliveryFee']}"),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
