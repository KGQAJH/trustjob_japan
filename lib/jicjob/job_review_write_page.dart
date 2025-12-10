import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../components/top_navigation_bar_nomal_form.dart';
import '../components/popup/msgbox.dart';
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class JobReviewWritePage extends StatefulWidget {
  final int matchId;
  final String currentUserType; // 'user' or 'corp'
  final int reviewerId;

  const JobReviewWritePage({
    super.key,
    required this.matchId,
    required this.currentUserType,
    required this.reviewerId,
  });

  @override
  State<JobReviewWritePage> createState() => _JobReviewWritePageState();
}

class _JobReviewWritePageState extends State<JobReviewWritePage> {
  final TextEditingController _contentController = TextEditingController();

  double _ratingKindness = 0;
  double _ratingResponseSpeed = 0;
  double _ratingDetail = 0;
  double _ratingEnvironment = 0;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkIfAlreadyReviewed();
  }

  // 이미 리뷰를 작성했는지 확인
  Future<void> _checkIfAlreadyReviewed() async {
    try {
      final response = await http.get(
        Uri.parse(
          '${AppConfig.apiBaseUrl}/job_review/check/${widget.matchId}/${widget.currentUserType}',
        ),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['hasReview'] == true) {
          if (mounted) {
            await msgbox(
              context,
              '알림',
              '이미 리뷰를 작성하셨습니다.',
              true,
              () {
                Navigator.pop(context);
              },
            );
          }
        }
      }
    } catch (e) {
      debugPrint('리뷰 확인 오류: $e');
    }
  }

  // 평균 평점 계산
  double get _averageRating {
    final ratings = [
      _ratingKindness,
      _ratingResponseSpeed,
      _ratingDetail,
      _ratingEnvironment,
    ].where((r) => r > 0).toList();

    if (ratings.isEmpty) return 0;
    return ratings.reduce((a, b) => a + b) / ratings.length;
  }

  // 점수에 따른 색상 반환
  Color _getRatingColor(double rating) {
    if (rating >= 4) return Colors.green;
    if (rating >= 2) return Colors.orange;
    return Colors.red;
  }

  // 리뷰 제출
  Future<void> _submitReview() async {
    // 모든 항목이 0인지 확인
    if (_ratingKindness == 0 &&
        _ratingResponseSpeed == 0 &&
        _ratingDetail == 0 &&
        _ratingEnvironment == 0) {
      await msgbox(
        context,
        '알림',
        '최소 한 가지 항목은 평가해주세요.',
        true,
        () {},
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/job_review'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'matchId': widget.matchId,
          'reviewerType': widget.currentUserType,
          'reviewerId': widget.reviewerId,
          'ratingKindness': _ratingKindness,
          'ratingResponseSpeed': _ratingResponseSpeed,
          'ratingDetail': _ratingDetail,
          'ratingEnvironment': _ratingEnvironment,
          'content': _contentController.text.trim(),
        }),
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          if (mounted) {
            await msgbox(
              context,
              '완료',
              '리뷰가 등록되었습니다!',
              true,
              () {
                Navigator.pop(context);
                Navigator.pop(context); // 리뷰 작성 페이지 닫기
              },
            );
          }
        } else {
          if (mounted) {
            await msgbox(
              context,
              '오류',
              data['error'] ?? '리뷰 등록에 실패했습니다.',
              true,
              () {},
            );
          }
        }
      } else {
        final data = json.decode(response.body);
        if (mounted) {
          await msgbox(
            context,
            '오류',
            data['error'] ?? '리뷰 등록에 실패했습니다.',
            true,
            () {},
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        await msgbox(
          context,
          '오류',
          '네트워크 오류가 발생했습니다.',
          true,
          () {},
        );
      }
      debugPrint('리뷰 제출 오류: $e');
    }
  }

  Widget _buildRatingSlider({
    required String label,
    required double value,
    required Function(double) onChanged,
  }) {
    final color = _getRatingColor(value);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansKR',
                ),
              ),
              Row(
                children: [
                  Icon(Icons.star, color: Colors.amber, size: 20.sp),
                  SizedBox(width: 4.w),
                  Text(
                    value.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 8.h),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: color,
              inactiveTrackColor: Colors.grey[300],
              thumbColor: color,
              overlayColor: color.withValues(alpha: 0.2),
              trackHeight: 6.h,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 10.r),
            ),
            child: Slider(
              value: value,
              min: 0,
              max: 5,
              divisions: 10,
              onChanged: onChanged,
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
            title: '후기 작성',
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(20.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.rate_review,
                          size: 48.sp,
                          color: Colors.black87,
                        ),
                        SizedBox(height: 12.h),
                        Text(
                          '거래를 평가해주세요',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          '여러분의 소중한 후기가 다른 분들에게 도움이 됩니다',
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.grey[600],
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24.h),

                  // 친절함
                  _buildRatingSlider(
                    label: '친절함',
                    value: _ratingKindness,
                    onChanged: (val) => setState(() => _ratingKindness = val),
                  ),

                  Divider(height: 1.h, color: Colors.grey[300]),

                  // 답변 속도
                  _buildRatingSlider(
                    label: '답변 속도',
                    value: _ratingResponseSpeed,
                    onChanged: (val) =>
                        setState(() => _ratingResponseSpeed = val),
                  ),

                  Divider(height: 1.h, color: Colors.grey[300]),

                  // 설명의 구체성
                  _buildRatingSlider(
                    label: '설명의 구체성',
                    value: _ratingDetail,
                    onChanged: (val) => setState(() => _ratingDetail = val),
                  ),

                  Divider(height: 1.h, color: Colors.grey[300]),

                  // 일하는 환경
                  _buildRatingSlider(
                    label: '일하는 환경',
                    value: _ratingEnvironment,
                    onChanged: (val) =>
                        setState(() => _ratingEnvironment = val),
                  ),

                  SizedBox(height: 24.h),

                  // 자유 텍스트 리뷰
                  Text(
                    '자유롭게 후기를 작성해주세요',
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                  SizedBox(height: 12.h),
                  TextField(
                    controller: _contentController,
                    maxLines: 6,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText: '좋았던 점이나 아쉬웠던 점을 자유롭게 작성해주세요',
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        color: Colors.grey[400],
                        fontFamily: 'NotoSansKR',
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                        borderSide:
                            BorderSide(color: Color(0xFFEAB349), width: 2),
                      ),
                      contentPadding: EdgeInsets.all(12.r),
                    ),
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),

                  SizedBox(height: 24.h),

                  // 평균 점수 표시
                  if (_averageRating > 0)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16.r),
                      decoration: BoxDecoration(
                        color: _getRatingColor(_averageRating)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(
                          color: _getRatingColor(_averageRating),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.stars,
                            color: _getRatingColor(_averageRating),
                            size: 24.sp,
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            '평균: ${_averageRating.toStringAsFixed(1)} / 5.0',
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: _getRatingColor(_averageRating),
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ],
                      ),
                    ),

                  SizedBox(height: 32.h),

                  // 등록 버튼
                  SizedBox(
                    width: double.infinity,
                    height: 50.h,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submitReview,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFEAB349),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? SizedBox(
                              width: 40.w,
                              height: 40.h,
                              child: Lottie.asset(
                                'assets/lottie/loading_ui.json',
                                fit: BoxFit.contain,
                              ),
                            )
                          : Text(
                              '등록하기',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontFamily: 'NotoSansKR',
                              ),
                            ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }
}
