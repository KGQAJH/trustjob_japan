import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart';
import '../../jicjob/job_post_detail.dart';
import '../../widgets/safe_network_image.dart';

/// 직잡 게시글 검색 페이지
class CategoryJicjobPage extends StatefulWidget {
  final String initialSearchKeyword;
  final String currentUserType;

  const CategoryJicjobPage({
    Key? key,
    this.initialSearchKeyword = '',
    required this.currentUserType,
  }) : super(key: key);

  @override
  State<CategoryJicjobPage> createState() => _CategoryJicjobPageState();
}

class _CategoryJicjobPageState extends State<CategoryJicjobPage> {
  final String serverUrl = "https://api.itlab.io.kr";

  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  String _searchKeyword = '';
  String _selectedPostMode = '전체'; // '전체', '도와드림', '함께해요'

  @override
  void initState() {
    super.initState();
    _searchKeyword = widget.initialSearchKeyword;
    _fetchJobPosts();
  }

  @override
  void didUpdateWidget(CategoryJicjobPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSearchKeyword != widget.initialSearchKeyword) {
      _searchKeyword = widget.initialSearchKeyword;
      _fetchJobPosts();
    }
  }

  Future<void> _fetchJobPosts() async {
    setState(() => _isLoading = true);

    try {
      final queryParams = <String, String>{
        'size': '50',
      };

      if (_searchKeyword.isNotEmpty) {
        queryParams['q'] = _searchKeyword;
      }

      if (_selectedPostMode != '전체') {
        queryParams['type'] = _selectedPostMode;
      }

      final uri = Uri.parse('$serverUrl/job_posts').replace(queryParameters: queryParams);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final List data = json.decode(response.body);

        if (mounted) {
          setState(() {
            _posts = data.map<Map<String, dynamic>>((post) {
              return Map<String, dynamic>.from(post);
            }).toList();
            _isLoading = false;
          });
        }
      } else {
        debugPrint('직잡 게시글 조회 실패: ${response.statusCode}');
        if (mounted) {
          setState(() {
            _posts = [];
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('직잡 게시글 조회 오류: $e');
      if (mounted) {
        setState(() {
          _posts = [];
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // 필터 칩
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            child: Row(
              children: [
                _buildFilterChip('전체'),
                SizedBox(width: 8.w),
                _buildFilterChip('도와드림'),
                SizedBox(width: 8.w),
                _buildFilterChip('함께해요'),
              ],
            ),
          ),

          // 검색 결과 개수
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            alignment: Alignment.centerLeft,
            child: Text(
              '검색 결과 ${_posts.length}개',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
                color: Colors.black54,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),

          // 게시글 리스트
          Expanded(
            child: _isLoading
                ? Center(
                    child: SizedBox(
                      width: 80.w,
                      height: 80.h,
                      child: Lottie.asset(
                        'assets/lottie/loading_ui.json',
                        fit: BoxFit.contain,
                      ),
                    ),
                  )
                : _posts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 64.sp,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 16.h),
                            Text(
                              _searchKeyword.isEmpty
                                  ? '등록된 직잡 게시글이 없습니다'
                                  : '"$_searchKeyword" 검색 결과가 없습니다',
                              style: TextStyle(
                                fontSize: 16.sp,
                                color: Colors.black54,
                                fontFamily: 'NotoSansKR',
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchJobPosts,
                        child: ListView.builder(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          itemCount: _posts.length,
                          itemBuilder: (context, index) {
                            final post = _posts[index];
                            return _buildPostCard(post);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedPostMode == label;

    return GestureDetector(
      onTap: () {
        if (_selectedPostMode != label) {
          setState(() => _selectedPostMode = label);
          _fetchJobPosts();
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected ? const Color.fromARGB(255, 76, 175, 80) : Colors.grey[200],
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.black54,
            fontFamily: 'NotoSansKR',
          ),
        ),
      ),
    );
  }

  Widget _buildPostCard(Map<String, dynamic> post) {
    final title = post['title']?.toString() ?? '제목 없음';
    final locationText = post['location_text']?.toString() ?? '';
    final payAmount = post['pay_amount'];
    final payUnit = post['pay_unit']?.toString() ?? '';
    final postMode = post['post_mode']?.toString() ?? '';
    final imageUrl = post['image_url']?.toString();
    final views = post['views'] ?? 0;
    final createdAt = post['created_at']?.toString() ?? '';

    // 날짜 포맷팅
    String formattedDate = '';
    if (createdAt.isNotEmpty) {
      try {
        final date = DateTime.parse(createdAt);
        final now = DateTime.now();
        final diff = now.difference(date);

        if (diff.inDays > 0) {
          formattedDate = '${diff.inDays}일 전';
        } else if (diff.inHours > 0) {
          formattedDate = '${diff.inHours}시간 전';
        } else if (diff.inMinutes > 0) {
          formattedDate = '${diff.inMinutes}분 전';
        } else {
          formattedDate = '방금 전';
        }
      } catch (e) {
        formattedDate = '';
      }
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => JobPostDetailPage(
              postId: post['id'].toString(),
              currentUserType: widget.currentUserType,
            ),
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: Colors.grey[200]!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 이미지
            ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12.r),
                bottomLeft: Radius.circular(12.r),
              ),
              child: SizedBox(
                width: 100.w,
                height: 100.h,
                child: imageUrl != null && imageUrl.isNotEmpty
                    ? SafeNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        width: 100.w,
                        height: 100.h,
                        errorWidget: Container(
                          color: const Color(0xFFF4F6FA),
                          child: Icon(
                            Icons.work_outline,
                            size: 32.sp,
                            color: Colors.grey[400],
                          ),
                        ),
                      )
                    : Container(
                        color: const Color(0xFFF4F6FA),
                        child: Icon(
                          Icons.work_outline,
                          size: 32.sp,
                          color: Colors.grey[400],
                        ),
                      ),
              ),
            ),

            // 텍스트 정보
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(12.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 타입 배지 + 제목
                    Row(
                      children: [
                        if (postMode.isNotEmpty)
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                            margin: EdgeInsets.only(right: 8.w),
                            decoration: BoxDecoration(
                              color: postMode == '도와드림' ? Colors.blue : Colors.orange,
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                            child: Text(
                              postMode,
                              style: TextStyle(
                                fontSize: 10.sp,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.black,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),

                    // 위치
                    if (locationText.isNotEmpty)
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14.sp,
                            color: Colors.grey[600],
                          ),
                          SizedBox(width: 4.w),
                          Expanded(
                            child: Text(
                              locationText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: Colors.grey[600],
                                fontFamily: 'NotoSansKR',
                              ),
                            ),
                          ),
                        ],
                      ),
                    SizedBox(height: 4.h),

                    // 급여
                    if (payAmount != null)
                      Text(
                        '$payAmount원 / $payUnit',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color.fromARGB(255, 76, 175, 80),
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    SizedBox(height: 4.h),

                    // 조회수 + 작성일
                    Row(
                      children: [
                        Icon(
                          Icons.visibility_outlined,
                          size: 12.sp,
                          color: Colors.grey[500],
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          '$views',
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: Colors.grey[500],
                          ),
                        ),
                        if (formattedDate.isNotEmpty) ...[
                          SizedBox(width: 12.w),
                          Text(
                            formattedDate,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
