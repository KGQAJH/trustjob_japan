import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../components/top_navigation_bar_nomal_form.dart';
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class JobReviewListPage extends StatefulWidget {
  final String targetType; // 'user' or 'corp'
  final int targetId;
  final String targetName;

  const JobReviewListPage({
    super.key,
    required this.targetType,
    required this.targetId,
    required this.targetName,
  });

  @override
  State<JobReviewListPage> createState() => _JobReviewListPageState();
}

class _JobReviewListPageState extends State<JobReviewListPage> {
  List<dynamic> _reviews = [];
  bool _isLoading = true;
  int _total = 0;
  int _page = 1;
  final int _limit = 10;
  bool _hasMore = true;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadReviews();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore) {
        _loadMoreReviews();
      }
    }
  }

  Future<void> _loadReviews() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse(
          '${AppConfig.apiBaseUrl}/job_review/${widget.targetType}/${widget.targetId}?page=$_page&limit=$_limit',
        ),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _reviews = data['reviews'] ?? [];
            _total = data['total'] ?? 0;
            _hasMore = _reviews.length < _total;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('리뷰 조회 오류: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMoreReviews() async {
    setState(() {
      _page++;
      _isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse(
          '${AppConfig.apiBaseUrl}/job_review/${widget.targetType}/${widget.targetId}?page=$_page&limit=$_limit',
        ),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            final newReviews = data['reviews'] ?? [];
            _reviews.addAll(newReviews);
            _hasMore = _reviews.length < _total;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('리뷰 추가 로드 오류: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Color _getRatingColor(double rating) {
    if (rating >= 4) return Colors.green;
    if (rating >= 2) return Colors.orange;
    return Colors.red;
  }

  Widget _buildRatingBar(String label, dynamic rating) {
    final ratingValue = (rating is int) ? rating.toDouble() : (rating ?? 0.0);
    final color = _getRatingColor(ratingValue);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          SizedBox(
            width: 80.w,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                color: Colors.grey[600],
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: ratingValue / 5.0,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 6.h,
                    borderRadius: BorderRadius.circular(3.r),
                  ),
                ),
                SizedBox(width: 8.w),
                SizedBox(
                  width: 35.w,
                  child: Text(
                    ratingValue.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(dynamic review) {
    final avgRating = (review['rating'] is int)
        ? review['rating'].toDouble()
        : (review['rating'] ?? 0.0);

    final createdAt = DateTime.tryParse(review['created_at'] ?? '');
    final formattedDate = createdAt != null
        ? '${createdAt.year}.${createdAt.month.toString().padLeft(2, '0')}.${createdAt.day.toString().padLeft(2, '0')}'
        : '';

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 리뷰어 정보
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20.r,
                      backgroundColor: Colors.grey[300],
                      child: Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 24.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          review['reviewer_name'] ?? '익명',
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: Colors.grey[500],
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // 평균 평점
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: _getRatingColor(avgRating).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: _getRatingColor(avgRating),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star,
                        color: _getRatingColor(avgRating),
                        size: 16.sp,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        avgRating.toStringAsFixed(1),
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: _getRatingColor(avgRating),
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: 16.h),
            Divider(height: 1.h, color: Colors.grey[300]),
            SizedBox(height: 12.h),

            // 세부 평점
            _buildRatingBar('친절함', review['rating_kindness']),
            _buildRatingBar('답변 속도', review['rating_response_speed']),
            _buildRatingBar('설명의 구체성', review['rating_detail']),
            _buildRatingBar('일하는 환경', review['rating_environment']),

            // 리뷰 내용
            if (review['content'] != null &&
                review['content'].toString().isNotEmpty) ...[
              SizedBox(height: 12.h),
              Divider(height: 1.h, color: Colors.grey[300]),
              SizedBox(height: 12.h),
              Text(
                review['content'],
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.black87,
                  height: 1.5,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    if (_reviews.isEmpty) return const SizedBox.shrink();

    // 전체 평균 계산
    double totalKindness = 0;
    double totalResponseSpeed = 0;
    double totalDetail = 0;
    double totalEnvironment = 0;
    int count = _reviews.length;

    for (var review in _reviews) {
      totalKindness += (review['rating_kindness'] is int)
          ? review['rating_kindness'].toDouble()
          : (review['rating_kindness'] ?? 0.0);
      totalResponseSpeed += (review['rating_response_speed'] is int)
          ? review['rating_response_speed'].toDouble()
          : (review['rating_response_speed'] ?? 0.0);
      totalDetail += (review['rating_detail'] is int)
          ? review['rating_detail'].toDouble()
          : (review['rating_detail'] ?? 0.0);
      totalEnvironment += (review['rating_environment'] is int)
          ? review['rating_environment'].toDouble()
          : (review['rating_environment'] ?? 0.0);
    }

    final avgKindness = totalKindness / count;
    final avgResponseSpeed = totalResponseSpeed / count;
    final avgDetail = totalDetail / count;
    final avgEnvironment = totalEnvironment / count;
    final overallAvg =
        (avgKindness + avgResponseSpeed + avgDetail + avgEnvironment) / 4;

    return Container(
      margin: EdgeInsets.all(16.r),
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _getRatingColor(overallAvg),
            _getRatingColor(overallAvg).withValues(alpha: 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: _getRatingColor(overallAvg).withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            widget.targetName,
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontFamily: 'NotoSansKR',
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.stars, color: Colors.white, size: 32.sp),
              SizedBox(width: 8.w),
              Text(
                overallAvg.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: 48.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontFamily: 'NotoSansKR',
                ),
              ),
              Text(
                ' / 5.0',
                style: TextStyle(
                  fontSize: 20.sp,
                  color: Colors.white70,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            '총 $_total개의 리뷰',
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.white70,
              fontFamily: 'NotoSansKR',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TopNavigationBarNomalForm(
            title: '받은 후기',
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: _isLoading && _reviews.isEmpty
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
                : _reviews.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.rate_review_outlined,
                              size: 64.sp,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 16.h),
                            Text(
                              '아직 받은 후기가 없습니다',
                              style: TextStyle(
                                fontSize: 16.sp,
                                color: Colors.grey[600],
                                fontFamily: 'NotoSansKR',
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        itemCount:
                            _reviews.length + 2, // 요약 카드 + 리뷰들 + 로딩 인디케이터
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _buildSummaryCard();
                          }
                          if (index <= _reviews.length) {
                            return _buildReviewCard(_reviews[index - 1]);
                          }
                          // 로딩 인디케이터
                          if (_isLoading && _hasMore) {
                            return Padding(
                              padding: EdgeInsets.all(16.r),
                              child: Center(
                                child: SizedBox(
                                  width: 60,
                                  height: 60,
                                  child: Lottie.asset(
                                    'assets/lottie/loading_ui.json',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
