import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class MatchUserCardInfoco extends StatefulWidget {
  final Map<String, dynamic> item;
  final String userId;
  final List<Map<String, dynamic>> allCorps;
  final int currentIndex;

  const MatchUserCardInfoco({
    Key? key,
    required this.item,
    required this.userId,
    required this.allCorps,
    required this.currentIndex,
  }) : super(key: key);

  @override
  _MatchUserCardInfoStateco createState() => _MatchUserCardInfoStateco();
}

class _MatchUserCardInfoStateco extends State<MatchUserCardInfoco> {
  Map<String, dynamic>? companyData;
  bool isLoading = true;
  String corpImage1 = "";
  String corpImage2 = "";
  String corpImage3 = "";

  @override
  void initState() {
    super.initState();
    _fetchCompanyDetail();
  }

  Future<void> _fetchCompanyDetail() async {
    final userId = widget.userId;
    final corpId = widget.item['corpId'].toString();
    final url = Uri.parse(
        "http://43.203.226.194:3000/matching_user_corp?userId=$userId");

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final dataList = jsonDecode(response.body) as List<dynamic>;
        final foundItem = dataList.firstWhere(
          (e) => e['corpId'].toString() == corpId,
          orElse: () => null,
        );

        if (foundItem != null) {
          setState(() {
            companyData = foundItem;
            corpImage1 = foundItem['corpImage1'] ?? "";
            corpImage2 = foundItem['corpImage2'] ?? "";
            corpImage3 = foundItem['corpImage3'] ?? "";
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
          });
        }
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Widget _buildImageSection(String imageUrl) {
    return Container(
      height: 200,
      width: double.infinity,
      color: Colors.grey[300],
      child: (imageUrl.isNotEmpty)
          ? Image.network(imageUrl, fit: BoxFit.cover)
          : Icon(Icons.image, size: 80, color: Colors.grey),
    );
  }

  Widget _buildTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Text(
        title,
        style: TextStyle(
            fontSize: 18, fontWeight: FontWeight.bold, color: Colors.purple),
      ),
    );
  }

  Widget _buildTextItem(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("$label: ", style: TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value ?? "-", style: TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImageSection(corpImage1),
            _buildTitle('기업 설명'),
            _buildTextItem("기업명", companyData?['corpName']),
            _buildTextItem("직종", companyData?['category']),
            _buildTextItem("대표 이름", companyData?['ceoName']),
            _buildTextItem("대표 번호", companyData?['ceoPhone']),
            _buildTextItem("주소", companyData?['corpAdrees']),
            _buildImageSection(corpImage2),
            _buildTitle("우리 기업은!?"),
            _buildTextItem("기업 소개", companyData?['corpIntro']),
            _buildTextItem("기업 차별점", companyData?['corpDifferent']),
            _buildImageSection(corpImage3),
            _buildTitle("기업이 요구하는 인재"),
            _buildTextItem("희망 나이대", companyData?['worker_age']),
            _buildTextItem(
                "경력 무관 여부", companyData?['careerNoPref']?.toString()),
            _buildTextItem(
                "근무 형태", (companyData?['corpWorkTypes'] as List?)?.join(', ')),
            _buildTextItem(
                "근무 지역", (companyData?['corpLocations'] as List?)?.join(', ')),
            _buildTextItem(
                "모집 직종", (companyData?['corpJobs'] as List?)?.join(', ')),
            _buildTextItem("급여", companyData?['workPay']),
          ],
        ),
      ),
    );
  }
}
