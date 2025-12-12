import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class JobReviewFormPage extends StatefulWidget {
  final int matchId;
  final String currentUserType; // 'user' or 'corp'
  final String targetUsername; // 상대방 이름
  final bool isTargetApplicant; // 상대방이 지원자인지 (true: 지원자 평가, false: 게시자 평가)

  const JobReviewFormPage({
    super.key,
    required this.matchId,
    required this.currentUserType,
    required this.targetUsername,
    this.isTargetApplicant = false, // 기본값: 상대방이 게시자 (seller 평가)
  });

  @override
  State<JobReviewFormPage> createState() => _JobReviewFormPageState();
}

class _JobReviewFormPageState extends State<JobReviewFormPage> {
  // 구매자(기업) 평가 체크박스 상태
  bool buyerKind = false;
  bool buyerResponse = false;
  bool buyerSkilled = false;
  bool buyerPunctual = false;
  bool buyerRehire = false;

  // 판매자(유저) 평가 체크박스 상태
  bool sellerDetailed = false;
  bool sellerResponse = false;
  bool sellerPayment = false;
  bool sellerKind = false;
  bool sellerTimekeeping = false;

  bool _isSubmitting = false;

  // 서버 URL
  final String serverUrl = "${AppConfig.apiBaseUrl}";

  // 체크박스 라벨 (상대방이 지원자인지 게시자인지에 따라 다름)
  List<String> get checkboxLabels {
    if (widget.isTargetApplicant) {
      // 상대방이 지원자 → 지원자(buyer) 평가 항목
      return [
        '친절해요!',
        '잇톡 응답이 빨라요!',
        '일잘러에요!',
        '근무 시간을 잘 지켜요!',
        '다음에도 일을 맡기고 싶어요!',
      ];
    } else {
      // 상대방이 게시자 → 게시자(seller) 평가 항목
      return [
        '해야할 일에 대해 자세히 설명해줬어요!',
        '잇톡 응답이 빨라요!',
        '페이 지급이 빨라요!',
        '친절해요!',
        '약속된 시간을 잘 지켜요!',
      ];
    }
  }

  Future<void> _submitReview() async {
    if (_isSubmitting) return;

    // 최소 1개 이상 선택 확인 (상대방이 지원자인지 게시자인지에 따라)
    bool hasSelection = widget.isTargetApplicant
        ? (buyerKind || buyerResponse || buyerSkilled || buyerPunctual || buyerRehire)
        : (sellerDetailed || sellerResponse || sellerPayment || sellerKind || sellerTimekeeping);

    if (!hasSelection) {
      _showMessage('최소 1개 이상의 항목을 선택해주세요.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');  // ✅ 'corp_id' → 'corpId' 수정

      final reviewerId = widget.currentUserType == 'user' ? userId : corpId;

      final response = await http.post(
        Uri.parse('$serverUrl/job_review'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'matchId': widget.matchId,
          'reviewerType': widget.currentUserType,
          'reviewerId': reviewerId,
          // 구매자(기업) 평가 항목
          'buyerKind': buyerKind,
          'buyerResponse': buyerResponse,
          'buyerSkilled': buyerSkilled,
          'buyerPunctual': buyerPunctual,
          'buyerRehire': buyerRehire,
          // 판매자(유저) 평가 항목
          'sellerDetailed': sellerDetailed,
          'sellerResponse': sellerResponse,
          'sellerPayment': sellerPayment,
          'sellerKind': sellerKind,
          'sellerTimekeeping': sellerTimekeeping,
        }),
      );

      // 응답 상태 코드 확인
      if (response.statusCode != 200) {
        debugPrint('[리뷰 작성 오류] HTTP ${response.statusCode}: ${response.body}');
        _showMessage('서버 오류가 발생했습니다. (${response.statusCode})');
        return;
      }

      // 응답이 HTML인지 확인
      final contentType = response.headers['content-type'] ?? '';
      if (contentType.contains('text/html')) {
        debugPrint('[리뷰 작성 오류] 서버가 HTML을 반환했습니다. 응답: ${response.body.substring(0, 200)}');
        _showMessage('서버 경로를 찾을 수 없습니다. 관리자에게 문의하세요.');
        return;
      }

      final result = jsonDecode(utf8.decode(response.bodyBytes));

      if (result['success'] == true) {
        if (mounted) {
          _showMessage('리뷰가 등록되었습니다.', isSuccess: true);
          await Future.delayed(const Duration(seconds: 1));
          if (mounted) {
            Navigator.pop(context, true); // 리뷰 작성 성공 전달
          }
        }
      } else {
        _showMessage(result['error'] ?? '리뷰 등록에 실패했습니다.');
      }
    } catch (e) {
      debugPrint('[리뷰 작성 오류] $e');
      _showMessage('서버 연결에 실패했습니다.');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showMessage(String message, {bool isSuccess = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontSize: 14.sp,
            fontFamily: 'NotoSansKR',
            color: Colors.white,
          ),
        ),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          '리뷰 작성',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(20.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 타이틀
                    Text(
                      '${widget.targetUsername}님은!',
                      style: TextStyle(
                        fontSize: 22.sp,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'NotoSansKR',
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(height: 30.h),

                    // 체크박스 목록 (상대방이 지원자인지 게시자인지에 따라)
                    if (widget.isTargetApplicant) ...[
                      // 상대방이 지원자 → 지원자(buyer) 평가 항목
                      _buildCheckbox(
                        label: checkboxLabels[0],
                        value: buyerKind,
                        onChanged: (val) => setState(() => buyerKind = val ?? false),
                      ),
                      SizedBox(height: 12.h),
                      _buildCheckbox(
                        label: checkboxLabels[1],
                        value: buyerResponse,
                        onChanged: (val) => setState(() => buyerResponse = val ?? false),
                      ),
                      SizedBox(height: 12.h),
                      _buildCheckbox(
                        label: checkboxLabels[2],
                        value: buyerSkilled,
                        onChanged: (val) => setState(() => buyerSkilled = val ?? false),
                      ),
                      SizedBox(height: 12.h),
                      _buildCheckbox(
                        label: checkboxLabels[3],
                        value: buyerPunctual,
                        onChanged: (val) => setState(() => buyerPunctual = val ?? false),
                      ),
                      SizedBox(height: 12.h),
                      _buildCheckbox(
                        label: checkboxLabels[4],
                        value: buyerRehire,
                        onChanged: (val) => setState(() => buyerRehire = val ?? false),
                      ),
                    ] else ...[
                      // 상대방이 게시자 → 게시자(seller) 평가 항목
                      _buildCheckbox(
                        label: checkboxLabels[0],
                        value: sellerDetailed,
                        onChanged: (val) => setState(() => sellerDetailed = val ?? false),
                      ),
                      SizedBox(height: 12.h),
                      _buildCheckbox(
                        label: checkboxLabels[1],
                        value: sellerResponse,
                        onChanged: (val) => setState(() => sellerResponse = val ?? false),
                      ),
                      SizedBox(height: 12.h),
                      _buildCheckbox(
                        label: checkboxLabels[2],
                        value: sellerPayment,
                        onChanged: (val) => setState(() => sellerPayment = val ?? false),
                      ),
                      SizedBox(height: 12.h),
                      _buildCheckbox(
                        label: checkboxLabels[3],
                        value: sellerKind,
                        onChanged: (val) => setState(() => sellerKind = val ?? false),
                      ),
                      SizedBox(height: 12.h),
                      _buildCheckbox(
                        label: checkboxLabels[4],
                        value: sellerTimekeeping,
                        onChanged: (val) => setState(() => sellerTimekeeping = val ?? false),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // 하단 버튼
            Container(
              padding: EdgeInsets.all(20.r),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50.h,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitReview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFFEAB349),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  child: _isSubmitting
                      ? SizedBox(
                          width: 40.w,
                          height: 40.h,
                          child: Lottie.asset(
                            'assets/lottie/loading_ui.json',
                            fit: BoxFit.contain,
                          ),
                        )
                      : Text(
                          '리뷰 등록',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'NotoSansKR',
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckbox({
    required String label,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: value ? Color(0xFFEAB349) : Colors.white,
          border: Border.all(
            color: value ? Color(0xFFEAB349) : Colors.grey[300]!,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Row(
          children: [
            Container(
              width: 20.w,
              height: 20.h,
              decoration: BoxDecoration(
                color: value ? Colors.white : Colors.transparent,
                border: Border.all(
                  color: value ? Colors.white : Colors.grey[400]!,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(4.r),
              ),
              child: value
                  ? Icon(
                      Icons.check,
                      size: 14.sp,
                      color: Color(0xFFEAB349),
                    )
                  : null,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'NotoSansKR',
                  color: value ? Colors.white : Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
