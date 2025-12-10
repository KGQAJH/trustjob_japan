import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

/// 직잡 리뷰 섹션 위젯
/// 게시자(seller)로서 받은 리뷰와 지원자(buyer)로서 받은 리뷰를 각각 표시
class JobReviewSection extends StatefulWidget {
  final String targetType; // 'user' 또는 'corp'
  final String targetId;

  const JobReviewSection({
    Key? key,
    required this.targetType,
    required this.targetId,
  }) : super(key: key);

  @override
  State<JobReviewSection> createState() => _JobReviewSectionState();
}

class _JobReviewSectionState extends State<JobReviewSection> {
  bool isLoading = true;
  Map<String, dynamic> reviewStats = {};
  List<dynamic> reviews = [];
  int totalReviews = 0;

  @override
  void initState() {
    super.initState();
    _fetchReviewData();
  }

  Future<void> _fetchReviewData() async {
    try {
      // 리뷰 통계 조회
      final statsUrl = Uri.parse(
          '${AppConfig.apiBaseUrl}/job_review/stats/${widget.targetType}/${widget.targetId}');
      final statsResponse = await http.get(statsUrl);

      if (statsResponse.statusCode == 200) {
        final statsData = jsonDecode(statsResponse.body);
        if (statsData['success'] == true) {
          setState(() {
            reviewStats = statsData['stats'] ?? {};
            totalReviews = reviewStats['totalReviews'] ?? 0;
          });
        }
      }

      // 리뷰 목록 조회
      final reviewsUrl = widget.targetType == 'user'
          ? Uri.parse(
              '${AppConfig.apiBaseUrl}/job_review/user/${widget.targetId}?limit=10')
          : Uri.parse(
              '${AppConfig.apiBaseUrl}/job_review/corp/${widget.targetId}?limit=10');
      final reviewsResponse = await http.get(reviewsUrl);

      if (reviewsResponse.statusCode == 200) {
        final reviewsData = jsonDecode(reviewsResponse.body);
        if (reviewsData['success'] == true) {
          setState(() {
            reviews = reviewsData['reviews'] ?? [];
          });
        }
      }
    } catch (e) {
      debugPrint('리뷰 데이터 로드 오류: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(
            color: Color(0xFFEAB349),
          ),
        ),
      );
    }

    // 리뷰가 없으면 표시하지 않음
    if (totalReviews == 0) {
      return _buildEmptyReviewSection();
    }

    // 직잡에서는 유저/기업 모두 게시자일 수도 있고 지원자일 수도 있음
    // 따라서 buyer_*(지원자로서 받은 리뷰)와 seller_*(게시자로서 받은 리뷰) 모두 표시
    final int buyerReviewCount = _getBuyerReviewCount();
    final int sellerReviewCount = _getSellerReviewCount();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 지원자로서 받은 리뷰 (상대방이 나를 평가)
        if (buyerReviewCount > 0)
          _buildReviewCategory(
            title: '지원자로서 받은 리뷰',
            subtitle: '게시자가 나를 평가한 항목',
            icon: Icons.person,
            items: _buildBuyerReviewItems(),
            itemCount: buyerReviewCount,
          ),
        if (buyerReviewCount > 0 && sellerReviewCount > 0)
          SizedBox(height: 16.h),
        // 게시자로서 받은 리뷰 (지원자가 나를 평가)
        if (sellerReviewCount > 0)
          _buildReviewCategory(
            title: '게시자로서 받은 리뷰',
            subtitle: '지원자가 나를 평가한 항목',
            icon: Icons.business_center,
            items: _buildSellerReviewItems(),
            itemCount: sellerReviewCount,
          ),
      ],
    );
  }

  Widget _buildEmptyReviewSection() {
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(
            Icons.rate_review_outlined,
            size: 48.sp,
            color: Colors.grey[400],
          ),
          SizedBox(height: 12.h),
          Text(
            '아직 받은 리뷰가 없습니다',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
              fontFamily: 'NotoSansKR',
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            '직잡 거래 완료 후 상대방의 리뷰가 여기에 표시됩니다',
            style: TextStyle(
              fontSize: 13.sp,
              color: Colors.grey[500],
              fontFamily: 'NotoSansKR',
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCategory({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<_ReviewItem> items,
    required int itemCount,
  }) {
    // 해당 카테고리에 리뷰가 없으면 표시하지 않음
    if (itemCount == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: const Color(0xFFEAB349).withOpacity(0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12.r),
                topRight: Radius.circular(12.r),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: const BoxDecoration(
                    color: Color(0xFFEAB349),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: Colors.white, size: 20.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.grey[600],
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAB349),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    '$itemCount개',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 리뷰 항목들
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              children: items.map((item) => _buildReviewItemRow(item)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItemRow(_ReviewItem item) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          Icon(item.icon, color: const Color(0xFFEAB349), size: 20.sp),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              item.label,
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.black87,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: item.count > 0
                  ? const Color(0xFFEAB349).withOpacity(0.15)
                  : Colors.grey[100],
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Text(
              '${item.count}회',
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color:
                    item.count > 0 ? const Color(0xFFEAB349) : Colors.grey[500],
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 지원자로서 받은 리뷰 항목 (게시자가 나를 평가 - buyer_* 필드)
  List<_ReviewItem> _buildBuyerReviewItems() {
    return [
      _ReviewItem(
        icon: Icons.sentiment_satisfied,
        label: '친절해요',
        count: reviewStats['buyerKind'] ?? 0,
      ),
      _ReviewItem(
        icon: Icons.flash_on,
        label: '응답이 빨라요',
        count: reviewStats['buyerResponse'] ?? 0,
      ),
      _ReviewItem(
        icon: Icons.star,
        label: '실력이 좋아요',
        count: reviewStats['buyerSkilled'] ?? 0,
      ),
      _ReviewItem(
        icon: Icons.access_time,
        label: '시간 약속을 잘 지켜요',
        count: reviewStats['buyerPunctual'] ?? 0,
      ),
      _ReviewItem(
        icon: Icons.refresh,
        label: '다시 고용하고 싶어요',
        count: reviewStats['buyerRehire'] ?? 0,
      ),
    ];
  }

  /// 게시자로서 받은 리뷰 항목 (지원자가 나를 평가 - seller_* 필드)
  List<_ReviewItem> _buildSellerReviewItems() {
    return [
      _ReviewItem(
        icon: Icons.description,
        label: '업무 설명이 자세해요',
        count: reviewStats['sellerDetailed'] ?? 0,
      ),
      _ReviewItem(
        icon: Icons.flash_on,
        label: '응답이 빨라요',
        count: reviewStats['sellerResponse'] ?? 0,
      ),
      _ReviewItem(
        icon: Icons.payments,
        label: '페이 지급이 빨라요',
        count: reviewStats['sellerPayment'] ?? 0,
      ),
      _ReviewItem(
        icon: Icons.sentiment_satisfied,
        label: '친절해요',
        count: reviewStats['sellerKind'] ?? 0,
      ),
      _ReviewItem(
        icon: Icons.access_time,
        label: '시간 약속을 잘 지켜요',
        count: reviewStats['sellerTimekeeping'] ?? 0,
      ),
    ];
  }

  /// 지원자로서 받은 리뷰 개수 (buyer_* 필드 합계)
  int _getBuyerReviewCount() {
    return (reviewStats['buyerKind'] ?? 0) +
        (reviewStats['buyerResponse'] ?? 0) +
        (reviewStats['buyerSkilled'] ?? 0) +
        (reviewStats['buyerPunctual'] ?? 0) +
        (reviewStats['buyerRehire'] ?? 0);
  }

  /// 게시자로서 받은 리뷰 개수 (seller_* 필드 합계)
  int _getSellerReviewCount() {
    return (reviewStats['sellerDetailed'] ?? 0) +
        (reviewStats['sellerResponse'] ?? 0) +
        (reviewStats['sellerPayment'] ?? 0) +
        (reviewStats['sellerKind'] ?? 0) +
        (reviewStats['sellerTimekeeping'] ?? 0);
  }
}

class _ReviewItem {
  final IconData icon;
  final String label;
  final int count;

  _ReviewItem({
    required this.icon,
    required this.label,
    required this.count,
  });
}
