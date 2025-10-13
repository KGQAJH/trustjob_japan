import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import 'components/top_navigation_bar_nomal_form_main.dart';
import 'components/bottom_nv.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class JobPostListPage extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'
  const JobPostListPage({super.key, required this.currentUserType});

  @override
  State<JobPostListPage> createState() => _JobPostListPageState();
}

class _JobPostListPageState extends State<JobPostListPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // 데이터/상태
  bool isLoading = true;
  bool _isScrolled = false;
  List<Map<String, dynamic>> posts = [];
  
  // 필터 상태
  String selectedFilter = '전체'; // '전체', '단기 알바', '프로젝트', '심부름'
  
  // 플로팅 버튼 위치
  Offset _floatingButtonPosition = Offset(0, 0);
  bool _isButtonPositionInitialized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    try {
      final uri = Uri.parse('http://15.165.253.125:3000/job_posts?page=1&size=20');
      final resp = await http.get(uri);
      if (resp.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(resp.bodyBytes));
        if (mounted) setState(() {
          posts = data.cast<Map<String, dynamic>>();
          isLoading = false;
        });
      } else {
        if (mounted) setState(() => isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // 필터링된 게시글 가져오기
  List<Map<String, dynamic>> get filteredPosts {
    if (selectedFilter == '전체') return posts;
    return posts.where((p) {
      final type = (p['job_type'] ?? '').toString();
      return type == selectedFilter;
    }).toList();
  }

  // 주소를 시/군/구까지만 추출
  String _extractLocalAddress(String fullAddress) {
    if (fullAddress.isEmpty) return '위치 정보 없음';
    
    // 시/군/구 추출 로직 (마지막에 오는 것을 찾음)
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
      // 공백 제거하고 반환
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

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double navHeight = media.padding.top + 60.h + 24.h; // top + title + tab
    
    // 플로팅 버튼 초기 위치 설정 (우측 하단)
    if (!_isButtonPositionInitialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _floatingButtonPosition = Offset(
            media.size.width - 80.w,
            media.size.height - 160.h, // 바텀 네비게이션 원래대로
          );
          _isButtonPositionInitialized = true;
        });
      });
    }

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '매칭',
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
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildListTab(),
                        _buildHistoryTab(),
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
              top: navHeight,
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
                        Colors.black.withOpacity(0.15),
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
            child: TopNavigationBarNomalFormMain(
              title: '게시글',
              currentUserType: widget.currentUserType,
              tabs: const [
                Tab(text: '리스트'),
                Tab(text: '히스토리'),
              ],
              tabController: _tabController,
              isScrolled: _isScrolled,
            ),
          ),
          
          // 드래그 가능한 플로팅 버튼 (리스트 탭에서만 표시)
          if (_tabController.index == 0 && _isButtonPositionInitialized)
            Positioned(
              left: _floatingButtonPosition.dx,
              top: _floatingButtonPosition.dy,
              child: GestureDetector(
                onPanUpdate: (details) {
                  setState(() {
                    _floatingButtonPosition = Offset(
                      (_floatingButtonPosition.dx + details.delta.dx).clamp(0.0, media.size.width - 48.w),
                      (_floatingButtonPosition.dy + details.delta.dy).clamp(navHeight, media.size.height - 160.h),
                    );
                  });
                },
                onTap: () {
                  // TODO: 글 작성 페이지로 이동
                  Navigator.pushNamed(context, '/job_post_write');
                },
                child: Container(
                  width: 48.w,
                  height: 48.w,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.blue,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Image.asset(
                      'assets/icon_img/gicjob/write.png',
                      width: 24.w,
                      height: 24.w,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.edit,
                          size: 24.sp,
                          color: Colors.blue,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 필터 탭 위젯
  Widget _buildFilterTabs() {
    final filters = ['전체', '단기 알바', '프로젝트', '심부름'];
    
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        children: filters.map((filter) {
          final isSelected = selectedFilter == filter;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedFilter = filter;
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

  // 리스트 탭: 로딩 시 스켈레톤, 이후 placeholder
  Widget _buildListTab() {
    if (isLoading) return _buildSkeletonList();

    return Column(
      children: [
        // 필터 탭
        _buildFilterTabs(),
        
        // 게시글 리스트
        Expanded(
          child: filteredPosts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                            ),
                            child: Image.asset(
                              'assets/icon_img/gicjob/no_list.png',
                              width: 200.w,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (context, error, stackTrace) {
                                return SizedBox(
                                  width: 200.w,
                                  height: 200.w,
                                );
                              },
                            ),
                          ),
                          Positioned(
                            top: 75.h,
                            child: Text(
                              '텅..',
                              style: TextStyle(
                                fontSize: 36.sp,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'NotoSansKR',
                                color: Colors.grey[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        '도움이 필요한 분이 없습니다',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontFamily: 'NotoSansKR',
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                  itemCount: filteredPosts.length,
                  separatorBuilder: (_, __) => SizedBox(height: 12.h),
                  itemBuilder: (context, index) {
                    final p = filteredPosts[index];
                    return _buildPostCard(p);
                  },
                ),
        ),
      ],
    );
  }

  // 게시글 카드 위젯
  Widget _buildPostCard(Map<String, dynamic> post) {
    final imageUrl = (post['image_url'] ?? '').toString();
    final title = (post['title'] ?? '제목 없음').toString();
    final fullAddress = (post['location_text'] ?? '').toString();
    final localAddress = _extractLocalAddress(fullAddress);
    final createdAt = post['created_at']?.toString();
    final timeAgo = _formatTimeAgo(createdAt);
    final views = (post['views'] ?? 0).toString();

    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        '/job_post_detail',
        arguments: {
          'postId': (post['id'] ?? '').toString(),
          'currentUserType': widget.currentUserType,
        },
      ),
      child: Container(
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
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 왼쪽 사진 (여백 없이 풀로 채움, 우측 상단만 라운드)
              Stack(
                children: [
                  Container(
                    width: 100.w,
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
                            fit: BoxFit.cover,
                            width: 100.w,
                            errorBuilder: (_, __, ___) => Center(
                              child: Icon(
                                Icons.image_not_supported,
                                color: Colors.grey.shade400,
                                size: 32.sp,
                              ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              Icons.image,
                              color: Colors.grey.shade400,
                              size: 32.sp,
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
                    // 첫 번째 줄: 제목 + 톱니바퀴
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
                        GestureDetector(
                          onTap: () => _showPostOptions(context, post),
                          child: Icon(
                            Icons.more_vert,
                            size: 20.sp,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    
                    SizedBox(height: 6.h),
                    
                    // 두 번째 줄: 주소
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            localAddress,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.grey[600],
                              fontFamily: 'NotoSansKR',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    
                    SizedBox(height: 6.h),
                    
                    // 세 번째 줄: 시간 + 조회수 (우측 끝)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (timeAgo.isNotEmpty) ...[
                          Text(
                            timeAgo,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Colors.grey[500],
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                          SizedBox(width: 8.w),
                        ],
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
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }

  // 톱니바퀴 클릭 시 바텀시트 표시
  void _showPostOptions(BuildContext context, Map<String, dynamic> post) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20.r),
              topRight: Radius.circular(20.r),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 헤더 (닫기 버튼)
              Padding(
                padding: EdgeInsets.all(16.r),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Icon(
                        Icons.close,
                        size: 24.sp,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              
              // 포스트 숨기기
              ListTile(
                leading: Icon(
                  Icons.visibility_off_outlined,
                  color: Colors.grey.shade700,
                ),
                title: Text(
                  '포스트 숨기기',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  // TODO: 포스트 숨기기 로직 구현
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('포스트를 숨겼습니다.')),
                  );
                },
              ),
              
              Divider(height: 1, color: Colors.grey.shade200),
              
              // 신고하기
              ListTile(
                leading: Icon(
                  Icons.flag_outlined,
                  color: Colors.red.shade400,
                ),
                title: Text(
                  '신고하기',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w500,
                    color: Colors.red.shade400,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  // TODO: 신고하기 로직 구현
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('신고가 접수되었습니다.')),
                  );
                },
              ),
              
              SizedBox(height: 16.h),
            ],
          ),
        );
      },
    );
  }

  // 히스토리 탭: placeholder
  Widget _buildHistoryTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 80.sp, color: Colors.grey),
          SizedBox(height: 16.h),
          Text(
            '지원/매칭 히스토리',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            '아직 히스토리가 없습니다.',
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.grey[600],
              fontFamily: 'NotoSansKR',
            ),
          ),
        ],
      ),
    );
  }

  // 스켈레톤 리스트 UI
  Widget _buildSkeletonList() {
    return Column(
      children: [
        // 필터 탭 스켈레톤
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: Row(
            children: List.generate(
              4,
              (index) => Padding(
                padding: EdgeInsets.only(right: 8.w),
                child: Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(
                    width: 70.w,
                    height: 32.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        
        // 리스트 스켈레톤
        Expanded(
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              itemCount: 8,
              separatorBuilder: (_, __) => SizedBox(height: 12.h),
              itemBuilder: (context, index) {
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Stack(
                          children: [
                            Container(
                              width: 100.w,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(12.r),
                                  bottomLeft: Radius.circular(12.r),
                                  topRight: Radius.circular(20.r),
                                ),
                              ),
                            ),
                          ],
                        ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.all(12.r),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(height: 16.h, width: 150.w, color: Colors.white),
                              SizedBox(height: 8.h),
                              Container(height: 12.h, width: 180.w, color: Colors.white),
                              SizedBox(height: 8.h),
                              Container(height: 10.h, width: 50.w, color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                      ],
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
}
