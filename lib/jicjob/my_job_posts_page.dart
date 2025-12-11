import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../components/top_navigation_bar_nomal_form.dart';
import '../components/bottom_nv.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class MyJobPostsPage extends StatefulWidget {
  final String currentUserType;

  const MyJobPostsPage({
    super.key,
    required this.currentUserType,
  });

  @override
  State<MyJobPostsPage> createState() => _MyJobPostsPageState();
}

class _MyJobPostsPageState extends State<MyJobPostsPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _jobPosts = [];
  bool _isScrolled = false;
  String _selectedFilter = '전체'; // '전체', '도와드림', '함께해요'

  @override
  void initState() {
    super.initState();
    _loadJobPosts();
  }

  Future<void> _loadJobPosts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';
      final currentUserType = prefs.getString('currentUserType') ?? widget.currentUserType;

      final authorId = currentUserType == 'corp' ? corpId : userId;

      print('📋 로드 시작 - currentUserType: $currentUserType');
      print('📋 userId: $userId');
      print('📋 corpId: $corpId');
      print('📋 authorId: $authorId');

      if (authorId.isEmpty) {
        print('❌ authorId가 비어있습니다');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // 내가 작성한 게시글만 가져오기 (수정된 엔드포인트)
      final url = '${AppConfig.apiBaseUrl}/job_posts?author_type=$currentUserType&author_id=$authorId';
      print('📋 API 호출 URL: $url');

      final response = await http.get(Uri.parse(url));

      print('📋 내 작성글 API 응답 코드: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        print('📋 받은 작성글 수: ${data.length}');
        if (data.isNotEmpty) {
          print('📋 첫 번째 작성글 작성자: author_type=${data[0]['author_type']}, author_corp_id=${data[0]['author_corp_id']}, author_user_id=${data[0]['author_user_id']}');
        }
        setState(() {
          _jobPosts = List<Map<String, dynamic>>.from(data ?? []);
          _isLoading = false;
        });
      } else {
        print('❌ API 오류: ${response.statusCode}');
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ 내 작성글 로드 오류: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredJobPosts {
    if (_selectedFilter == '전체') {
      return _jobPosts;
    }
    return _jobPosts.where((post) {
      final postMode = post['post_mode']?.toString() ?? '';
      return postMode == _selectedFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // TopNavigationBarNomalForm의 실제 높이 계산
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding ? media.viewPadding.top : baseTopPadding;
    final double navHeight = dynamicTopPadding + 50.h; // TopNavigationBarNomalForm 높이
    final double filterHeight = 56.h; // 필터 탭의 높이

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '직잡',
        currentUserType: widget.currentUserType,
      ),
      body: Stack(
        children: [
          // 본문
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (ScrollNotification n) {
                      if (n is ScrollUpdateNotification) {
                        final scrolled = n.metrics.pixels > 10;
                        if (scrolled != _isScrolled) {
                          setState(() => _isScrolled = scrolled);
                        }
                      }
                      return false;
                    },
                    child: Column(
                      children: [
                        // 필터 탭
                        _buildFilterTabs(),

                        // 내용
                        Expanded(
                          child: _isLoading
                              ? Center(
                                  child: SizedBox(
                                    width: 60,
                                    height: 60,
                                    child: Lottie.asset(
                                      'assets/lottie/loading_ui.json',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                )
                              : _filteredJobPosts.isEmpty
                                  ? _buildEmptyState()
                                  : _buildJobPostList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 스크롤 그라데이션
          if (_isScrolled)
            Positioned(
              top: navHeight + filterHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFEAB349).withOpacity(0.15),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 상단 네비게이션
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalForm(
              title: '내 작성글',
              onBack: () => Navigator.pop(context),
              isScrolled: _isScrolled,
            ),
          ),
        ],
      ),
    );
  }

  // 필터 탭 위젯
  Widget _buildFilterTabs() {
    final filters = ['전체', '도와드림', '함께해요'];

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedFilter = filter;
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF6DD075) : Colors.white,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF6DD075) : Colors.grey.shade300,
                    width: 1,
                  ),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    fontFamily: 'NotoSansKR',
                    color: isSelected ? Colors.white : Colors.grey.shade700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.description_outlined,
            size: 80.sp,
            color: Colors.grey.shade400,
          ),
          SizedBox(height: 16.h),
          Text(
            _selectedFilter == '전체'
                ? '아직 작성한 글이 없습니다'
                : '$_selectedFilter 글이 없습니다',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansKR',
              color: Colors.grey.shade600,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            '새로운 게시글을 작성해보세요',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
              fontFamily: 'NotoSansKR',
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobPostList() {
    return ListView.builder(
      padding: EdgeInsets.all(16.r),
      itemCount: _filteredJobPosts.length,
      itemBuilder: (context, index) {
        final jobPost = _filteredJobPosts[index];
        return _buildJobPostCard(jobPost);
      },
    );
  }

  Widget _buildJobPostCard(Map<String, dynamic> jobPost) {
    // 이미지 URL 처리
    final originalImageUrl = jobPost['image_url']?.toString() ?? '';
    String imageUrl = '';
    if (originalImageUrl.isNotEmpty) {
      final imageKey = jobPost['image_key']?.toString() ?? '';
      final encodedKey = Uri.encodeComponent(imageKey);
      imageUrl = '${AppConfig.apiBaseUrl}/job_posts/image/$encodedKey';
    }

    final title = jobPost['title']?.toString() ?? '제목 없음';
    final fullAddress = jobPost['location_text']?.toString() ?? '';
    final localAddress = _extractLocalAddress(fullAddress);
    final createdAt = jobPost['created_at']?.toString() ?? '';
    final timeAgo = _formatTimeAgo(createdAt);
    final views = (jobPost['views'] ?? 0).toString();
    final typeLabel = _getTypeLabel(jobPost['type']?.toString());
    final payInfo = _formatPayInfo(jobPost);
    final status = jobPost['status']?.toString() ?? 'open';
    final postId = jobPost['id']?.toString() ?? '';

    Color statusColor;
    String statusText;
    switch (status) {
      case 'closed':
        statusColor = Colors.red;
        statusText = '마감';
        break;
      case 'completed':
        statusColor = Colors.green;
        statusText = '완료';
        break;
      default:
        statusColor = Colors.blue;
        statusText = '모집중';
    }

    return GestureDetector(
      onTap: () async {
        // 상세 페이지로 이동
        await Navigator.pushNamed(
          context,
          '/job_post_detail',
          arguments: {
            'postId': postId,
            'currentUserType': widget.currentUserType,
            'isMyPost': true, // 내 작성글임을 표시
          },
        );
        // 돌아왔을 때 목록 새로고침
        _loadJobPosts();
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: Colors.grey.shade200,
            width: 1,
          ),
        ),
        child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 왼쪽 이미지
          Stack(
            children: [
              Container(
                width: 100.w,
                height: 120.h,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12.r),
                    bottomLeft: Radius.circular(12.r),
                    topRight: Radius.circular(20.r),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.fill,
                        width: 100.w,
                        height: 120.h,
                        headers: {
                          'User-Agent': 'Mozilla/5.0 (compatible; Flutter)',
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Lottie.asset(
                                'assets/lottie/loading_ui.json',
                                fit: BoxFit.contain,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.image_not_supported,
                                  color: Colors.grey.shade400,
                                  size: 24.sp,
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  '이미지\n로딩 실패',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 8.sp,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    : Center(
                        child: Icon(
                          Icons.image,
                          color: Colors.grey.shade400,
                          size: 32.sp,
                        ),
                      ),
              ),
              // 작업 유형 라벨
              if (typeLabel != null)
                Positioned(
                  top: 6.h,
                  left: 6.w,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: typeLabel['color'],
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                    child: Text(
                      typeLabel['text'],
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'NotoSansKR',
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // 우측 정보 영역
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(12.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 제목 + 상태 뱃지
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'NotoSansKR',
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.visible,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: statusColor.withOpacity(0.3)),
                        ),
                        child: Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'NotoSansKR',
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 8.h),

                  // 가격과 장소
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (payInfo.isNotEmpty)
                        Expanded(
                          child: Text(
                            payInfo,
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFFF6B35),
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        )
                      else
                        const SizedBox.shrink(),

                      if (localAddress.isNotEmpty)
                        Expanded(
                          child: Text(
                            localAddress,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Colors.grey[500],
                              fontFamily: 'NotoSansKR',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                    ],
                  ),

                  SizedBox(height: 6.h),

                  // 등록시간과 조회수
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (timeAgo.isNotEmpty)
                        Text(
                          timeAgo,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: Colors.grey[500],
                            fontFamily: 'NotoSansKR',
                          ),
                        )
                      else
                        const SizedBox.shrink(),

                      Row(
                        children: [
                          Icon(
                            Icons.visibility_outlined,
                            size: 14.sp,
                            color: Colors.grey.shade500,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            views,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Colors.grey[500],
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ],
                      ),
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

  // 주소에서 시/군/구만 추출
  String _extractLocalAddress(String fullAddress) {
    if (fullAddress.isEmpty) return '위치 정보 없음';

    final patterns = ['시 ', '군 ', '구 '];
    int lastIndex = -1;
    String lastPattern = '';

    for (var pattern in patterns) {
      final index = fullAddress.lastIndexOf(pattern);
      if (index != -1 && index > lastIndex) {
        lastIndex = index;
        lastPattern = pattern;
      }
    }

    if (lastIndex != -1) {
      return fullAddress.substring(0, lastIndex + lastPattern.trim().length);
    }

    return fullAddress;
  }

  // 시간 포맷팅 (예: "1시간 전", "2일 전")
  String _formatTimeAgo(String? createdAt) {
    if (createdAt == null || createdAt.isEmpty) return '';

    try {
      final created = DateTime.parse(createdAt);
      final now = DateTime.now();
      final diff = now.difference(created);

      if (diff.inMinutes < 1) return '방금 전';
      if (diff.inMinutes < 60) return '${diff.inMinutes}분 전';
      if (diff.inHours < 24) return '${diff.inHours}시간 전';
      if (diff.inDays < 30) return '${diff.inDays}일 전';
      if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}개월 전';
      return '${(diff.inDays / 365).floor()}년 전';
    } catch (_) {
      return '';
    }
  }

  // 작업 유형 라벨 정보 반환
  Map<String, dynamic>? _getTypeLabel(String? type) {
    switch (type) {
      case 'short_term':
        return {
          'text': '알바',
          'color': const Color(0xFFFF6B35).withOpacity(0.6),
        };
      case 'freelancer':
        return {
          'text': '프로젝트',
          'color': const Color(0xFF6DD075).withOpacity(0.6),
        };
      case 'errand':
        return {
          'text': '심부름',
          'color': const Color(0xFF4A90E2).withOpacity(0.6),
        };
      default:
        return null;
    }
  }

  // 페이 정보 포맷팅
  String _formatPayInfo(Map<String, dynamic> post) {
    final payUnit = post['pay_unit']?.toString();
    final payAmount = post['pay_amount'];

    if (payAmount == null || payUnit == null) return '';

    String formattedPay = '';
    try {
      final payValue = int.parse(payAmount.toString());
      formattedPay = payValue.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]},',
      );
    } catch (_) {
      formattedPay = payAmount.toString();
    }

    switch (payUnit) {
      case 'hour':
        return '시급 $formattedPay원';
      case 'day':
        return '일급 $formattedPay원';
      case 'task':
        return '건당 $formattedPay원';
      default:
        return '';
    }
  }
}
