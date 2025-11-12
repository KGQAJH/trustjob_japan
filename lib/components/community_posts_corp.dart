// community_posts_corp.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

/// ───────────────────────── 커뮤니티 인기글 위젯 ─────────────────────────
/// 페이지 진입 시 랜덤으로 1개의 게시글을 선택하여 note_type.png 배경 위에 표시합니다.
class CommunityPostsCorp extends StatefulWidget {
  const CommunityPostsCorp({Key? key}) : super(key: key);

  @override
  State<CommunityPostsCorp> createState() => _CommunityPostsCorpState();
}

class _CommunityPostsCorpState extends State<CommunityPostsCorp> {
  static const String baseUrl = 'https://api.itlab.io.kr';
  Map<String, dynamic>? _selectedPost; // 랜덤으로 선택된 1개의 게시글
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
        final List<Map<String, dynamic>> posts =
            data.map((post) => post as Map<String, dynamic>).toList();

        // 랜덤으로 1개 선택
        if (posts.isNotEmpty) {
          final random = Random();
          final randomIndex = random.nextInt(posts.length);
          setState(() {
            _selectedPost = posts[randomIndex];
            _isLoading = false;
          });
        } else {
          setState(() {
            _error = '게시글이 없습니다';
            _isLoading = false;
          });
        }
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
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Text(
            '커뮤니티 인기글 추천!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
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

        /* 랜덤으로 선택된 1개의 카드 표시 */
        if (!_isLoading && _error == null && _selectedPost != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: _buildCard(_selectedPost!),
          ),
      ],
    );
  }

  /* ---------------- 카드 ---------------- */
  Widget _buildCard(Map<String, dynamic> post) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      child: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.topLeft,
          children: [
            // Render PNG background across full width
            Image.asset(
              'assets/daily/note_type.png',
              width: double.infinity,
              fit: BoxFit.fitWidth,
            ),
            // Overlay fetched text on top of the PNG
            LayoutBuilder(
              builder: (context, constraints) {
                // 사용 가능한 너비 계산 (좌우 패딩 제외)
                // note_type.png의 텍스트 영역에 맞춰 패딩 설정
                final availableWidth =
                    constraints.maxWidth - 70 - 40; // left: 70, right: 40

                // 타이틀 스타일
                const titleStyle = TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                  height: 1.3,
                );

                // 설명 스타일
                const snippetStyle = TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  height: 1.4,
                );

                // 타이틀 텍스트
                final titleText = post['title'] ?? '';
                // 설명 텍스트
                final snippetText = post['snippet'] ?? '';

                return Padding(
                  padding: const EdgeInsets.only(
                      top: 100, left: 70, right: 40, bottom: 60),
                  child: SizedBox(
                    width: availableWidth,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 타이틀 텍스트
                        if (titleText.isNotEmpty)
                          Text(
                            titleText,
                            style: titleStyle,
                            textAlign: TextAlign.left,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 2,
                            softWrap: true,
                          ),
                        // 타이틀과 설명 사이 간격
                        if (titleText.isNotEmpty && snippetText.isNotEmpty)
                          const SizedBox(height: 12),
                        // 설명 텍스트
                        if (snippetText.isNotEmpty)
                          Text(
                            snippetText,
                            style: snippetStyle,
                            textAlign: TextAlign.left,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 20,
                            softWrap: true,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
