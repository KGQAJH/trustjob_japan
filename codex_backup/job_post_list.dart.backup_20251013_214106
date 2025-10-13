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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double navHeight = media.padding.top + 60.h + 24.h; // top + title + tab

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
        ],
      ),
    );
  }

  // 리스트 탭: 로딩 시 스켈레톤, 이후 placeholder
  Widget _buildListTab() {
    if (isLoading) return _buildSkeletonList();

    if (posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '게시글이 없습니다.',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 12.h),
            ElevatedButton(
              onPressed: () => _loadInitial(),
              child: const Text('새로고침'),
            )
          ],
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(16.r),
      itemCount: posts.length,
      separatorBuilder: (_, __) => SizedBox(height: 12.h),
      itemBuilder: (context, index) {
        final p = posts[index];
        return GestureDetector(
          onTap: () => Navigator.pushNamed(
            context,
            '/job_post_detail',
            arguments: {
              'postId': (p['id'] ?? '').toString(),
              'currentUserType': widget.currentUserType,
            },
          ),
          child: Container(
          padding: EdgeInsets.all(16.r),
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
          child: Row(
            children: [
              Container(
                width: 54.w,
                height: 54.w,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (p['title'] ?? '').toString(),
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      ((p['location_text'] ?? '') as String).isNotEmpty
                          ? (p['location_text'] as String)
                          : '위치 정보 없음',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.grey[600],
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.separated(
        padding: EdgeInsets.all(16.r),
        itemCount: 8,
        separatorBuilder: (_, __) => SizedBox(height: 12.h),
        itemBuilder: (context, index) {
          return Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              children: [
                Container(
                  width: 54.w,
                  height: 54.w,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(height: 16.h, width: 180.w, color: Colors.white),
                      SizedBox(height: 8.h),
                      Container(height: 12.h, width: 220.w, color: Colors.white),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

