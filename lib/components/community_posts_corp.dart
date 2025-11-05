// community_posts_corp.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// ───────────────────────── 커뮤니티 인기글 위젯 ─────────────────────────
/// 페이지 뷰, 고정 높이를 모두 제거하고 Column 안에 카드들을 바로
/// 나열합니다. 각 카드(Container)는 `mainAxisSize: MainAxisSize.min`
/// 덕분에 **글 길이만큼 자동으로 세로가 확장**되며, 부모도 높이를
/// 제한하지 않으므로 RenderFlex overflow 가 발생하지 않습니다.
class CommunityPostsCorp extends StatefulWidget {
  const CommunityPostsCorp({Key? key}) : super(key: key);

  @override
  State<CommunityPostsCorp> createState() => _CommunityPostsCorpState();
}

class _CommunityPostsCorpState extends State<CommunityPostsCorp> {
  static const String baseUrl = 'https://api.itlab.io.kr';
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchPosts();
  }

  /* ---------------- 서버에서 데이터 가져오기 ---------------- */
  Future<void> _fetchPosts() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final response = await http.get(
        Uri.parse('$baseUrl/community-posts?type=corp'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _posts = data.map((post) => post as Map<String, dynamic>).toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = '게시글을 불러오는데 실패했습니다';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ 커뮤니티 게시글 로딩 오류: $e');
      setState(() {
        _error = '네트워크 오류가 발생했습니다';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            '직장인 생활 백서!',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
          ),
        ),
        const SizedBox(height: 8),

        /* 로딩 중 */
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          ),

        /* 에러 발생 */
        if (_error != null && !_isLoading)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ),

        /* 카드들을 세로로 바로 나열 */
        if (!_isLoading && _error == null)
          ..._posts.map(
            (post) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: _buildCard(post),
            ),
          ),
      ],
    );
  }

  /* ---------------- 카드 ---------------- */
  Widget _buildCard(Map<String, dynamic> post) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, // 글 길이만큼 세로 확장
        children: [
          Text(
            post['title'] ?? '',
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black),
          ),
          const SizedBox(height: 8),
          Text(
            post['snippet'] ?? '',
            style: const TextStyle(fontSize: 12, color: Colors.black),
          ),
        ],
      ),
    );
  }
}
