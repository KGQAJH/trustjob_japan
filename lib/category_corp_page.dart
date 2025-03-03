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
  String _searchQuery = '';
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
  }

  /// 🔹 DB에서 회사 목록 불러오기
  Future<void> _fetchCompanies() async {
    final String selectedCategory = categories[_tabController.index];
    final response = await http.get(
      Uri.parse(
          'http://43.203.226.194:3000/search_companies?category=$selectedCategory&query=$_searchQuery&sort=$_selectedSort'),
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
          SizedBox(height: 30), // ✅ FixedBar 제거 후 SizedBox로 대체
          TopNavigationBarNomalForm(title: '검색'),
          WidthTabMenu(
            tabController: _tabController,
            onSubCategorySelected: (selectedSub) {
              setState(() {
                _searchQuery = selectedSub;
                _fetchCompanies();
              });
            },
          ),
          AdComponent(), // 광고 컴포넌트 사용
          SizedBox(height: 10),
          _buildSortMenu(),
          Expanded(
            child: _buildCompanyList(),
          ),
        ],
      ),
    );
  }

  /// 🔹 정렬 메뉴 (기본순, 점수순, 거리순)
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

  /// 🔹 회사 리스트 출력 (광고 UI와 동일한 스타일 적용)
  Widget _buildCompanyList() {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16),
      itemCount: _companyList.length,
      itemBuilder: (context, index) {
        final company = _companyList[index];
        return _buildCompanyCard(company);
      },
    );
  }

  /// 🔹 회사 카드 UI (광고 스타일과 동일하게 적용)
  Widget _buildCompanyCard(Map<String, dynamic> company) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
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
          // 🔹 회사 이미지 (없으면 아이콘 대체)
          _loadCompanyImage(company['logo']),

          // 🔹 회사 이름 및 평점
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    company['name'],
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.star, size: 16, color: Colors.amber),
                Text(
                  company['rating'].toString(),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                ),
              ],
            ),
          ),

          // 🔹 배달 시간 및 요금
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                Icon(Icons.access_time, size: 14, color: Colors.blueAccent),
                SizedBox(width: 4),
                Text(company["deliveryTime"] ?? "배달 시간 정보 없음",
                    style: TextStyle(fontSize: 14, color: Colors.black)),
                SizedBox(width: 8),
                Icon(Icons.local_shipping, size: 14, color: Colors.blueAccent),
                SizedBox(width: 4),
                Text(company["deliveryFee"] ?? "무료배달",
                    style: TextStyle(fontSize: 14, color: Colors.black)),
              ],
            ),
          ),

          // 🔹 하단 회색 구분선
          Container(
            height: 5,
            color: Colors.grey.shade300,
          ),
        ],
      ),
    );
  }

  /// 🔹 회사 이미지 (없을 경우 기본 아이콘 표시)
  Widget _loadCompanyImage(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return Container(
        height: 140,
        width: double.infinity,
        color: Colors.grey.shade300,
        child: Icon(
          Icons.image_not_supported,
          size: 48,
          color: Colors.grey.shade600,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      child: Image.network(
        imageUrl,
        height: 140,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 140,
            width: double.infinity,
            color: Colors.grey.shade300,
            child: Icon(
              Icons.image_not_supported,
              size: 48,
              color: Colors.grey.shade600,
            ),
          );
        },
      ),
    );
  }
}
