import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import '../components/top_navigation_bar_nomal_form.dart';
import '../components/popup/msgbox.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class JobPostDetailPage extends StatefulWidget {
  final String postId;
  final String currentUserType; // 'user' or 'corp'
  final bool isMyPost; // 내 작성글 여부
  const JobPostDetailPage({
    super.key,
    required this.postId,
    required this.currentUserType,
    this.isMyPost = false,
  });

  @override
  State<JobPostDetailPage> createState() => _JobPostDetailPageState();
}

class _JobPostDetailPageState extends State<JobPostDetailPage>
    with TickerProviderStateMixin {
  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();
  late AnimationController _imageAnimationController;
  late Animation<double> _imageScaleAnimation;
  String? _currentUserId;
  String? _currentCorpId;
  late Future<Map<String, dynamic>?> _dataFuture;
  double _scrollOffset = 0.0;
  bool _hasApplied = false; // 지원 여부 상태
  bool _isApplying = false; // 지원 처리 중 여부 (중복 방지)
  final Map<String, NLatLng?> _geocodeCache = {}; // 지오코딩 결과 캐시
  final Map<String, Future<NLatLng?>> _geocodeFutureCache =
      {}; // 지오코딩 Future 캐시
  bool _isMapReady = false; // 지도 로딩 완료 여부

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    // 이미지 애니메이션 컨트롤러 초기화
    _imageAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _imageScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _imageAnimationController,
      curve: Curves.easeOut,
    ));

    _loadUserInfo();
    _dataFuture = _fetch();
    _checkApplicationStatus();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _imageAnimationController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final scrollOffset = _scrollController.offset;
    final isScrolled = scrollOffset > 50;

    setState(() {
      _scrollOffset = scrollOffset;
      _isScrolled = isScrolled;
    });

    // 이미지 확대/축소 애니메이션
    if (scrollOffset < 0) {
      // 위로 스크롤할 때 이미지 확대
      final scale = 1.0 + (-scrollOffset / 200).clamp(0.0, 0.2);
      _imageAnimationController.value = (scale - 1.0) / 0.2;
    } else {
      // 아래로 스크롤할 때 이미지 원래 크기로
      if (_imageAnimationController.value > 0) {
        _imageAnimationController.reverse();
      }
    }
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentUserId = prefs.getString('userId');
      _currentCorpId = prefs.getString('corpId');
    });
  }

  // 지원 상태 확인 (로컬 저장소 우선, 백엔드 대안)
  Future<void> _checkApplicationStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');
      final currentUserType = prefs.getString('currentUserType') ?? 'user';

      if (userId == null && corpId == null) return;

      final currentUserId = currentUserType == 'user' ? userId : corpId;
      if (currentUserId == null) return;

      // 1. 먼저 로컬 저장소에서 확인
      final localAppliedPosts =
          prefs.getStringList('applied_posts_$currentUserId') ?? [];
      final isLocallyApplied = localAppliedPosts.contains(widget.postId);

      if (mounted) {
        setState(() {
          _hasApplied = isLocallyApplied;
        });
      }

      print('🔍 로컬 저장소 지원 여부: $isLocallyApplied');

      // 2. 백엔드에서도 확인 시도 (실패해도 로컬 데이터 사용)
      try {
        final resp = await http.get(
          Uri.parse(
              '${AppConfig.apiBaseUrl}/job_posts/${widget.postId}/applications/$currentUserId'),
          headers: {'Content-Type': 'application/json'},
        ).timeout(Duration(seconds: 3)); // 3초 타임아웃

        if (resp.statusCode == 200) {
          // 백엔드에서 지원 확인됨
          if (mounted) {
            setState(() {
              _hasApplied = true;
            });
          }

          // 로컬 저장소에도 저장 (없는 경우)
          if (!isLocallyApplied) {
            localAppliedPosts.add(widget.postId);
            await prefs.setStringList(
                'applied_posts_$currentUserId', localAppliedPosts);
            print('📋 백엔드에서 지원 확인, 로컬 저장소에 추가');
          }
        }
      } catch (backendError) {
        print('🔍 백엔드 지원 상태 확인 실패, 로컬 데이터 사용: $backendError');
      }
    } catch (e) {
      print('지원 상태 확인 오류: $e');
    }
  }

  bool _checkIsAuthor(Map<String, dynamic> data) {
    final authorUserId = data['author_user_id']?.toString();
    final authorCorpId = data['author_corp_id']?.toString();

    if (widget.currentUserType == 'user') {
      return authorUserId == _currentUserId;
    } else {
      return authorCorpId == _currentCorpId;
    }
  }

  // 서버에서 상세 정보를 가져오는 메서드
  Future<Map<String, dynamic>?> _fetch() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = widget.currentUserType == 'user'
        ? prefs.getString('userId')
        : prefs.getString('corpId'); // ✅ 'corp_id' → 'corpId' 수정

    // user_id와 user_type을 쿼리 파라미터로 추가
    final uri = Uri.parse('${AppConfig.apiBaseUrl}/job_posts/${widget.postId}')
        .replace(queryParameters: {
      if (userId != null && userId.isNotEmpty) 'user_id': userId,
      if (widget.currentUserType.isNotEmpty)
        'user_type': widget.currentUserType,
    });

    final resp = await http.get(uri);
    if (resp.statusCode == 200) {
      return jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight =
        dynamicTopPadding + 50.h; // dynamicTopPadding + title area (increased for iPhone 15)

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 본문 (탑 네비게이션 바로 아래부터 시작)
          Positioned(
            top: navHeight,
            left: 0,
            right: 0,
            bottom: 0,
            child: FutureBuilder<Map<String, dynamic>?>(
              future: _dataFuture,
              builder: (context, snap) {
                final data = snap.data;
                if (snap.connectionState != ConnectionState.done) {
                  return Center(
                    child: SizedBox(
                      width: 60,
                      height: 60,
                      child: Lottie.asset(
                        'assets/lottie/loading_ui.json',
                        fit: BoxFit.contain,
                      ),
                    ),
                  );
                }
                if (data == null) {
                  return Center(
                      child: Text('게시글을 불러오지 못했습니다.',
                          style: TextStyle(fontFamily: 'NotoSansKR')));
                }

                return SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 첨부 사진 (탑 네비게이션 바로 아래, 가로 여백 없이)
                      if (data['image_url'] != null &&
                          data['image_url'].toString().isNotEmpty)
                        _buildImagePreview(context, data),

                      if (data['image_url'] != null &&
                          data['image_url'].toString().isNotEmpty)
                        SizedBox(height: 16.h),

                      // 제목
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20.r),
                        child: Text(
                          (data['title'] ?? '제목 없음').toString(),
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'NotoSansKR',
                            color: Colors.black,
                          ),
                        ),
                      ),

                      SizedBox(height: 20.h),

                      // 나머지 정보
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20.r),
                        child: _buildCardInfo(data),
                      ),

                      SizedBox(height: 20.h),

                      // 게시물 등록자 정보
                      _buildAuthorInfo(data),

                      SizedBox(height: 20.h),

                      // 리뷰 통계 섹션 (항상 표시, 데이터 없으면 0으로 표시)
                      _buildReviewStats(
                          data['reviewStats'], data['author_type']),

                      // 하단 버튼을 위한 여백 (버튼 높이 + 패딩 + SafeArea 고려)
                      SizedBox(
                          height: MediaQuery.of(context).padding.bottom + 92.h),
                    ],
                  ),
                );
              },
            ),
          ),

          // 스크롤 그라데이션 (스크롤 위치에 따라 동적 조절)
          if (_scrollOffset > 0)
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
                        Colors.black
                            .withOpacity((_scrollOffset / 100).clamp(0.0, 0.2)),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 상단 네비게이션 (그림자 효과 포함)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalForm(
              title: '게시글 상세',
              onBack: () => Navigator.pop(context),
              isScrolled: _isScrolled,
            ),
          ),

          // 하단 고정 지원하기 버튼
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.all(20.r),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  height: 52.h,
                  child: FutureBuilder<Map<String, dynamic>?>(
                    future: _dataFuture,
                    builder: (context, snap) {
                      final data = snap.data;
                      final isAuthor =
                          data != null ? _checkIsAuthor(data) : false;

                      if (isAuthor) {
                        // 작성자: applyInfo 먼저 확인 (지원자가 있는지)
                        final applyInfo =
                            data['applyInfo'] as Map<String, dynamic>?;
                        final applyStatus = applyInfo?['status']?.toString();
                        final transactionStatus =
                            applyInfo?['transactionStatus']?.toString();

                        // 거래 중인 경우 (지원이 수락된 상태)
                        if (applyStatus == 'accepted' &&
                            transactionStatus != 'completed' &&
                            transactionStatus != 'cancelled') {
                          return _buildTransactionButtons(applyInfo!,
                              isAuthor: true);
                        }

                        // 거래가 완료된 경우
                        if (transactionStatus == 'completed' ||
                            applyStatus == 'completed') {
                          return ElevatedButton(
                            onPressed: null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade400,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              '거래가 종료된 글입니다',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'NotoSansKR',
                                color: Colors.white,
                              ),
                            ),
                          );
                        }

                        // 활성 지원자가 있는 경우 (rejected가 아닌 지원자) - 수정 불가
                        if (applyInfo != null &&
                            applyInfo['id'] != null &&
                            applyStatus != 'rejected') {
                          return ElevatedButton(
                            onPressed: null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade400,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              '지원자가 있어 수정/삭제할 수 없습니다',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'NotoSansKR',
                                color: Colors.white,
                              ),
                            ),
                          );
                        }

                        // 지원자가 없는 경우, 삭제 + 수정하기 버튼 표시
                        return Row(
                          children: [
                            // 게시물 삭제 버튼 (좌측)
                            Expanded(
                              child: SizedBox(
                                height: 52.h,
                                child: ElevatedButton(
                                  onPressed: () =>
                                      _showDeleteConfirmDialog(context),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    elevation: 0,
                                    minimumSize: Size(double.infinity, 52.h),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                  ),
                                  child: Text(
                                    '게시물 삭제',
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'NotoSansKR',
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            // 수정하기 버튼 (우측)
                            Expanded(
                              child: SizedBox(
                                height: 52.h,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.pushNamed(
                                        context, '/job_post_create',
                                        arguments: {
                                          'currentUserType':
                                              widget.currentUserType,
                                          'postMode': '수정',
                                          'postId': widget.postId,
                                        });
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.orange,
                                    elevation: 0,
                                    minimumSize: Size(double.infinity, 52.h),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                  ),
                                  child: Text(
                                    '수정하기',
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'NotoSansKR',
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      } else {
                        // applyInfo로 거래 상태 확인
                        final applyInfo =
                            data?['applyInfo'] as Map<String, dynamic>?;
                        final applyStatus = applyInfo?['status']?.toString();
                        final transactionStatus =
                            applyInfo?['transactionStatus']?.toString();

                        // 지원이 수락되어 거래 중인 경우
                        if (applyStatus == 'accepted' &&
                            transactionStatus != 'completed' &&
                            transactionStatus != 'cancelled') {
                          return _buildTransactionButtons(applyInfo!,
                              isAuthor: false);
                        }

                        // 지원하기 버튼 (지원 상태에 따라 다르게 표시)
                        // applyInfo가 있고 applied 상태인 경우 (수락 대기 중)
                        if (applyInfo != null && applyStatus == 'applied') {
                          return ElevatedButton(
                            onPressed: null, // 비활성화
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade400,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              '상대방 수락 대기 중!',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'NotoSansKR',
                                color: Colors.white,
                              ),
                            ),
                          );
                        } else if (_hasApplied) {
                          // 로컬에서 지원 완료로 표시되지만 서버에서 아직 반영 안 됨
                          return ElevatedButton(
                            onPressed: null, // 비활성화
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade400,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              '상대방 수락 대기 중!',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'NotoSansKR',
                                color: Colors.white,
                              ),
                            ),
                          );
                        } else {
                          // 지원하지 않은 경우 - 활성화 버튼
                          return ElevatedButton(
                            onPressed: () => _showSupportOptions(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFFEAB349),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              '지원하기',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'NotoSansKR',
                                color: Colors.white,
                              ),
                            ),
                          );
                        }
                      }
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

  // 이미지 미리보기 (가로 여백 없이, 애니메이션 적용)
  Widget _buildImagePreview(BuildContext context, Map<String, dynamic> data) {
    final originalImageUrl = (data['image_url'] ?? '').toString();
    final imageKey = (data['image_key'] ?? '').toString();

    String imageUrl = '';
    if (originalImageUrl.isNotEmpty && imageKey.isNotEmpty) {
      final encodedKey = Uri.encodeComponent(imageKey);
      imageUrl = '${AppConfig.apiBaseUrl}/job_posts/image/$encodedKey';
    }

    return GestureDetector(
      onTap: () => _showImagePopup(context, imageUrl),
      child: Container(
        width: double.infinity,
        height: 200.h,
        child: Stack(
          children: [
            // 고정된 프레임
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                ),
              ),
            ),
            // 확대 가능한 이미지
            if (imageUrl.isNotEmpty)
              Positioned.fill(
                child: ClipRect(
                  child: AnimatedBuilder(
                    animation: _imageScaleAnimation,
                    builder: (context, child) {
                      return Transform(
                        transform: Matrix4.identity()
                          ..scale(_imageScaleAnimation.value),
                        alignment: Alignment.center,
                        child: Image.network(
                          imageUrl,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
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
                        ),
                      );
                    },
                  ),
                ),
              )
            else
              Positioned.fill(
                child: Center(
                  child: Icon(
                    Icons.image,
                    color: Colors.grey.shade400,
                    size: 32.sp,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // 이미지 확대 팝업
  void _showImagePopup(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: [
            Center(
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.9,
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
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
                        child: Text(
                          '이미지를 불러올 수 없습니다',
                          style: TextStyle(color: Colors.white),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 카드 정보
  Widget _buildCardInfo(Map<String, dynamic> data) {
    final content = (data['content'] ?? '').toString();
    final payInfo = _formatPayInfo(data);
    final startDate =
        _formatDateShort(data['work_date_from'] ?? data['start_date']);
    final workStyle = _formatWorkStyle(data['work_style']);
    final workDays = (data['work_days'] ?? '').toString();
    final workType = _getWorkTypeLabel(data['type']?.toString());

    return Container(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 작업 유형 (알바, 프로젝트, 심부름)
          if (workType != null) ...[
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.r, vertical: 4.r),
              decoration: BoxDecoration(
                color: workType['color'],
                borderRadius: BorderRadius.circular(4.r),
              ),
              child: Text(
                workType['text'],
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansKR',
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(height: 12.h),
          ],

          // 2. 가격 정보 (더 강조하여 표시)
          if (payInfo.isNotEmpty) ...[
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.r, vertical: 8.r),
              decoration: BoxDecoration(
                color: const Color(0xFFFF6B35).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(
                  color: const Color(0xFFFF6B35).withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Text(
                payInfo,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'NotoSansKR',
                  color: const Color(0xFFFF6B35),
                ),
              ),
            ),
            SizedBox(height: 12.h),
          ],

          // 3. 진행 가능 날짜
          if (startDate.isNotEmpty) ...[
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 16.sp,
                  color: Colors.grey[600],
                ),
                SizedBox(width: 8.w),
                Text(
                  startDate,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'NotoSansKR',
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
          ],

          // 4. 설명
          Text(
            content.isNotEmpty ? content : '자세한 설명이 없습니다.',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
              fontFamily: 'NotoSansKR',
              color: Colors.grey[600],
              height: 1.5,
            ),
          ),
          SizedBox(height: 12.h),

          // 5. 근무 형태 / 근무 가능 요일
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 근무 형태 (가장 왼쪽)
              if (workStyle.isNotEmpty)
                Text(
                  workStyle,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'NotoSansKR',
                    color: Colors.grey[700],
                  ),
                )
              else
                const SizedBox.shrink(),

              // 근무 가능 요일 (가장 오른쪽)
              if (workDays.isNotEmpty)
                Text(
                  workDays,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'NotoSansKR',
                    color: Colors.grey[700],
                  ),
                )
              else
                const SizedBox.shrink(),
            ],
          ),

          // 5-1. 시작일 / 급여 형태
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 시작일 (가장 왼쪽)
              if (startDate.isNotEmpty)
                Row(
                  children: [
                    Icon(
                      Icons.event,
                      size: 14.sp,
                      color: Colors.grey[600],
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      '시작일: $startDate',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'NotoSansKR',
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                )
              else
                const SizedBox.shrink(),

              // 급여 형태 (가장 오른쪽)
              if (payInfo.isNotEmpty)
                Row(
                  children: [
                    Icon(
                      Icons.payments_outlined,
                      size: 14.sp,
                      color: const Color(0xFFFF6B35),
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      payInfo,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'NotoSansKR',
                        color: const Color(0xFFFF6B35),
                      ),
                    ),
                  ],
                )
              else
                const SizedBox.shrink(),
            ],
          ),

          // 6. 추가 정보 (슬롯 수, 등록 시간 등)
          SizedBox(height: 12.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 슬롯 수
              if (data['slots'] != null)
                Row(
                  children: [
                    Icon(
                      Icons.people,
                      size: 14.sp,
                      color: Colors.grey[600],
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      '모집 ${data['slots']}명',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'NotoSansKR',
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                )
              else
                const SizedBox.shrink(),

              // 조회수
              if (data['views'] != null)
                Row(
                  children: [
                    Icon(
                      Icons.visibility,
                      size: 14.sp,
                      color: Colors.grey[600],
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      '조회 ${data['views']}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'NotoSansKR',
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        ],
      ),
    );
  }

  // 페이 정보 포맷팅
  String _formatPayInfo(Map<String, dynamic> data) {
    // 목록 API: pay_amount, pay_unit
    final payAmount = data['pay_amount'];
    final payUnit = (data['pay_unit'] ?? '').toString();

    // 상세 API: salary, salary_type
    final salaryType = (data['salary_type'] ?? '').toString();
    final salary = data['salary'];

    // pay_amount 우선 사용
    if (payAmount != null) {
      try {
        final amount = double.parse(payAmount.toString());
        final formattedAmount = amount.toInt().toString().replaceAllMapped(
              RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
              (Match m) => '${m[1]},',
            );

        switch (payUnit) {
          case 'hourly':
            return '시급 $formattedAmount원';
          case 'daily':
            return '일급 $formattedAmount원';
          case 'project':
          case 'task':
            return '건당 $formattedAmount원';
          default:
            return '$formattedAmount원';
        }
      } catch (_) {}
    }

    // salary fallback
    if (salary != null) {
      try {
        final salaryNum = double.parse(salary.toString());
        final formattedSalary = salaryNum.toInt().toString().replaceAllMapped(
              RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
              (Match m) => '${m[1]},',
            );

        switch (salaryType) {
          case 'hourly':
            return '시급 $formattedSalary원';
          case 'daily':
            return '일급 $formattedSalary원';
          case 'project':
            return '건당 $formattedSalary원';
          default:
            return '$formattedSalary원';
        }
      } catch (_) {}
    }

    return '';
  }

  // 날짜 포맷팅 (짧은 형식)
  String _formatDateShort(dynamic date) {
    if (date == null) return '';

    try {
      final dateTime = DateTime.parse(date.toString());
      final now = DateTime.now();
      final difference = dateTime.difference(now).inDays;

      if (difference == 0) {
        return '오늘 시작';
      } else if (difference == 1) {
        return '내일 시작';
      } else if (difference > 0) {
        return '${dateTime.month}월${dateTime.day}일 시작';
      } else {
        return '${dateTime.month}월${dateTime.day}일 시작';
      }
    } catch (_) {
      return '';
    }
  }

  // 근무 형태 포맷팅
  String _formatWorkStyle(dynamic workStyle) {
    if (workStyle == null) return '';

    final style = workStyle.toString();
    return style == '상관없음' ? '근무형태 상관없음' : style;
  }

  // 작업 유형 라벨 정보 반환
  Map<String, dynamic>? _getWorkTypeLabel(String? type) {
    switch (type) {
      case 'short_term':
        return {
          'text': '알바',
          'color': const Color(0xFFFF6B35).withOpacity(0.8),
        };
      case 'freelancer':
        return {
          'text': '프로젝트',
          'color': const Color(0xFF6DD075).withOpacity(0.8),
        };
      case 'errand':
        return {
          'text': '심부름',
          'color': const Color(0xFF4A90E2).withOpacity(0.8),
        };
      default:
        return null;
    }
  }

  // 게시물 등록자 정보
  Widget _buildAuthorInfo(Map<String, dynamic> data) {
    final locationText = (data['location_text'] ?? '').toString();

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20.r),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '게시물 등록자 정보',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansKR',
              color: Colors.black,
            ),
          ),
          SizedBox(height: 12.h),
          if (locationText.isNotEmpty) ...[
            Row(
              children: [
                Icon(
                  Icons.location_on,
                  size: 16.sp,
                  color: Colors.grey[600],
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    locationText,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'NotoSansKR',
                      color: Colors.grey[700],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            GestureDetector(
              onTap: () => _showLocationMap(locationText),
              child: Container(
                height: 120.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: _buildLocationMap(locationText),
                ),
              ),
            ),
            SizedBox(height: 12.h),
          ],
          Row(
            children: [
              Icon(
                Icons.person,
                size: 16.sp,
                color: Colors.grey[600],
              ),
              SizedBox(width: 8.w),
              Text(
                widget.currentUserType == 'corp' ? '기업 등록자' : '개인 등록자',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'NotoSansKR',
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              Icon(
                Icons.access_time,
                size: 16.sp,
                color: Colors.grey[600],
              ),
              SizedBox(width: 8.w),
              Text(
                _formatCreatedAt(data['created_at']),
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'NotoSansKR',
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 등록 시간 포맷팅
  String _formatCreatedAt(dynamic createdAt) {
    if (createdAt == null) return '등록일 정보 없음';

    try {
      final dateTime = DateTime.parse(createdAt.toString());
      return '${dateTime.year}년 ${dateTime.month}월 ${dateTime.day}일 등록';
    } catch (_) {
      return '등록일 정보 없음';
    }
  }

  // 지도 위젯 생성
  Widget _buildLocationMap(String address) {
    // Future 캐싱: 동일한 주소에 대해 Future를 재사용
    if (!_geocodeFutureCache.containsKey(address)) {
      _geocodeFutureCache[address] = _addressToLatLng(address);
    }

    return FutureBuilder<NLatLng?>(
      future: _geocodeFutureCache[address],
      builder: (context, snapshot) {
        // 지오코딩 로딩 중
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            color: Colors.grey.shade200,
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

        if (snapshot.hasData && snapshot.data != null) {
          final latLng = snapshot.data!;
          // Stack으로 지도와 로딩 오버레이를 함께 표시
          return Stack(
            children: [
              // NaverMap (뒤에서 로딩)
              NaverMap(
                key: ValueKey('map_$address'), // 주소별로 고유한 Key 부여
                options: NaverMapViewOptions(
                  initialCameraPosition: NCameraPosition(
                    target: latLng,
                    zoom: 15,
                  ),
                  indoorEnable: false,
                  locationButtonEnable: false,
                  scrollGesturesEnable: false,
                  tiltGesturesEnable: false,
                  stopGesturesEnable: false,
                ),
                onMapReady: (controller) {
                  // 마커 추가
                  controller.addOverlay(NMarker(
                    id: 'location_marker',
                    position: latLng,
                  ));
                  // 지도 로딩 완료
                  if (mounted) {
                    setState(() {
                      _isMapReady = true;
                    });
                  }
                },
              ),
              // 로딩 오버레이 (지도 로딩 완료 전까지 표시)
              if (!_isMapReady)
                Positioned.fill(
                  child: Container(
                    color: Colors.grey.shade200,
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
                  ),
                ),
            ],
          );
        } else {
          return Container(
            color: Colors.grey.shade200,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_off,
                    color: Colors.grey.shade400,
                    size: 32.sp,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    '위치 정보를\n불러올 수 없습니다',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
      },
    );
  }

  // 주소를 좌표로 변환 (영구 캐싱 적용)
  Future<NLatLng?> _addressToLatLng(String address) async {
    // 메모리 캐시에 있으면 바로 반환
    if (_geocodeCache.containsKey(address)) {
      return _geocodeCache[address];
    }

    // SharedPreferences에서 캐시 확인 (영구 저장소)
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'geocode_$address';
      final cachedData = prefs.getString(cacheKey);

      if (cachedData != null) {
        final decoded = jsonDecode(cachedData);
        final lat = decoded['lat'] as double?;
        final lng = decoded['lng'] as double?;

        if (lat != null && lng != null) {
          final latLng = NLatLng(lat, lng);
          _geocodeCache[address] = latLng; // 메모리 캐시에도 저장
          return latLng;
        }
      }
    } catch (e) {
      print('캐시 로드 오류: $e');
    }

    // 캐시에 없으면 API 호출
    try {
      final uri = Uri.parse(
          '${AppConfig.apiBaseUrl}/map/geocode?q=${Uri.encodeComponent(address)}');
      final res = await http.get(uri);

      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        final addresses = json['addresses'];
        if (addresses != null && addresses.isNotEmpty) {
          final x = double.tryParse(addresses[0]['x'] ?? ''); // 경도
          final y = double.tryParse(addresses[0]['y'] ?? ''); // 위도
          if (x != null && y != null) {
            final latLng = NLatLng(y, x); // NLatLng(위도, 경도) 순서

            // 메모리 캐시에 저장
            _geocodeCache[address] = latLng;

            // SharedPreferences에 영구 저장
            try {
              final prefs = await SharedPreferences.getInstance();
              final cacheKey = 'geocode_$address';
              final cacheData = jsonEncode({
                'lat': y,
                'lng': x,
                'timestamp': DateTime.now().millisecondsSinceEpoch,
              });
              await prefs.setString(cacheKey, cacheData);
            } catch (e) {
              print('캐시 저장 오류: $e');
            }

            return latLng;
          }
        }
      }
      _geocodeCache[address] = null; // 실패 시에도 캐시에 null 저장
      return null;
    } catch (e) {
      print('지오코딩 오류: $e');
      _geocodeCache[address] = null; // 오류 시에도 캐시에 null 저장
      return null;
    }
  }

  // 지도 확대 보기
  void _showLocationMap(String address) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            color: Colors.white,
          ),
          child: Column(
            children: [
              // 헤더
              Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '위치 정보',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Icon(
                        Icons.close,
                        size: 24.sp,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              // 지도
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(12.r),
                    bottomRight: Radius.circular(12.r),
                  ),
                  child: _buildLocationMap(address),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 게시물 삭제 확인 다이얼로그 표시
  Future<void> _showDeleteConfirmDialog(BuildContext context) async {
    await msgbox(
      context,
      '게시물 삭제',
      '정말 이 게시물을 삭제하시겠습니까?\n삭제된 게시물은 복구할 수 없습니다.',
      false, // yesOnly = false (예/아니오 버튼 표시)
      () async {
        // 확인 버튼 클릭 시 삭제 처리
        await _deletePost(context);
      },
      yesText: '삭제',
      noText: '취소',
    );
  }

  // 게시물 삭제 API 호출
  Future<void> _deletePost(BuildContext context) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts/${widget.postId}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': widget.currentUserType == 'user'
              ? _currentUserId
              : _currentCorpId,
          'user_type': widget.currentUserType,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 8.w),
                  Text('게시물이 삭제되었습니다.'),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
          // 이전 페이지로 돌아가기 (삭제 결과 전달)
          Navigator.pop(context, 'deleted');
        }
      } else {
        final responseData = jsonDecode(response.body);
        String errorMessage = '게시물 삭제에 실패했습니다.';

        if (responseData['error'] == 'not_author') {
          errorMessage = '작성자만 게시물을 삭제할 수 있습니다.';
        } else if (responseData['error'] == 'has_applicants') {
          errorMessage = '지원자가 있는 게시물은 삭제할 수 없습니다.';
        } else if (responseData['error'] == 'post_not_found') {
          errorMessage = '게시물을 찾을 수 없습니다.';
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.white),
                  SizedBox(width: 8.w),
                  Text(errorMessage),
                ],
              ),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      print('게시물 삭제 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.white),
                SizedBox(width: 8.w),
                Text('게시물 삭제 중 오류가 발생했습니다.'),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // 지원하기 옵션 팝업 표시
  Future<void> _showSupportOptions(BuildContext context) async {
    // 이미 지원 처리 중이면 중복 호출 방지
    if (_isApplying) {
      print('🔍 이미 지원 처리 중입니다. 중복 호출 방지.');
      return;
    }

    // 지원 처리 시작
    setState(() {
      _isApplying = true;
    });

    await msgbox(
      context,
      '지원하시겠습니까?',
      '상대방이 수락하면 자동으로 채팅방이 개설됩니다! 😊',
      false, // yesOnly = false (예/아니오 버튼 표시)
      () async {
        // 확인 버튼 클릭 시 바로 지원 처리
        await _submitApplicationDirect(context);
      },
      yesText: '지원하기',
      noText: '취소',
      onNoPressed: () {
        // 취소 버튼 클릭 시 플래그 해제
        setState(() {
          _isApplying = false;
        });
      },
    );

    // msgbox가 닫히면 플래그 해제 (사용자가 취소하지 않은 경우는 _submitApplicationDirect에서 처리)
    if (!_hasApplied) {
      setState(() {
        _isApplying = false;
      });
    }
  }

  // 제안하기 폼 팝업 표시
  Future<void> _showProposalForm(BuildContext context) async {
    final TextEditingController messageController = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(
          '제안하기',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: messageController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: '상대방에게 전달할 제안 메시지를 작성해주세요',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              '취소',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.grey.shade600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (messageController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('메시지를 입력해주세요.'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              Navigator.pop(context);
              await _submitProposal(context, messageController.text.trim());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              '제안하기',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 지원하기 폼 팝업 표시
  Future<void> _showApplicationForm(BuildContext context) async {
    final TextEditingController messageController = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(
          '지원하기',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: messageController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: '지원 메시지를 작성해 주세요',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              '취소',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.grey.shade600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (messageController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('메시지를 입력해주세요.'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              Navigator.pop(context);
              await _submitApplication(context, messageController.text.trim());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFEAB349),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              '지원하기',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 제안하기 API 호출
  Future<void> _submitProposal(BuildContext context, String message) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';

      final body = {
        'post_id': widget.postId,
        'message': message,
        'proposer_type': widget.currentUserType,
        'proposer_id': widget.currentUserType == 'corp' ? corpId : userId,
      };

      final resp = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/proposals'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (!context.mounted) return;
      if (resp.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('제안이 전송되었습니다.')),
        );
      } else if (resp.statusCode == 409) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('이미 제안한 게시물입니다.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('제안 실패: ${resp.body}')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('오류: $e')),
      );
    }
  }

  // 지원하기 직접 처리 (폼 없이)
  Future<void> _submitApplicationDirect(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';

      final body = {
        'user_id': userId.isNotEmpty ? int.parse(userId) : null,
        'corp_id': corpId.isNotEmpty ? int.parse(corpId) : null,
        'message': '지원합니다.',
      };

      final resp = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts/${widget.postId}/apply'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (!context.mounted) return;
      if (resp.statusCode == 201) {
        print('🔍 지원 API 성공 - DB에 저장됨');

        // 지원 성공 시 상대방에게 알림 전송 (백엔드에서 자동 처리)

        // 지원 상태 업데이트
        setState(() {
          _hasApplied = true;
          _isApplying = false; // 지원 처리 완료
        });

        // DB 저장 성공 후 로컬 저장소에도 저장
        await _saveAppliedPostToLocal();

        // 성공 메시지 표시
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('지원이 완료되었습니다! 상대방이 수락하면 자동으로 채팅방이 개설됩니다.'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          // 리스트 페이지로 돌아가기 전에 지원 상태를 알림
          Navigator.pop(context, true); // true는 지원 완료를 의미
        }
      } else if (resp.statusCode == 409) {
        print('🔍 이미 지원한 게시물 - DB에 이미 존재');
        // 이미 지원한 경우 상태 업데이트
        setState(() {
          _hasApplied = true;
          _isApplying = false; // 지원 처리 완료
        });

        // 이미 DB에 저장되어 있으므로 로컬에도 저장
        await _saveAppliedPostToLocal();

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('이미 지원한 게시물입니다.')),
          );
        }
      } else {
        print('🔍 지원 API 실패 - DB에 저장되지 않음: ${resp.statusCode}');
        // API 실패 시 플래그 해제
        setState(() {
          _isApplying = false;
        });

        // API 실패 시 로컬 저장소에 저장하지 않음
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('지원 실패: ${resp.body}')),
          );
        }
      }
    } catch (e) {
      print('지원 처리 오류: $e');
      // 오류 발생 시 플래그 해제
      setState(() {
        _isApplying = false;
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('오류가 발생했습니다: $e')),
        );
      }
    }
  }

  // 게시물 작성자에게 지원 알림 전송
  Future<void> _sendNotificationToPostOwner() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final userName = prefs.getString('userName') ?? '사용자';

      print('🔔 [알림 전송 시작] userId: $userId, userName: $userName');

      // 게시물 정보에서 작성자 정보 가져오기
      final postData = await _dataFuture;
      print('🔔 [게시물 데이터] $postData');

      if (postData != null && postData['author_user_id'] != null) {
        final postOwnerId = postData['author_user_id'].toString();
        final postTitle = postData['title'] ?? '게시물';

        print('🔔 [User 타겟] postOwnerId: $postOwnerId, postTitle: $postTitle');

        // 알림 전송 API 호출
        final notificationBody = {
          'typeCode': 'job_apply',
          'targetType': 'user', // 게시물 작성자가 user인 경우
          'targetId': postOwnerId,
          'senderType': 'user',
          'senderId': userId,
          'variables': {
            'user': userName,
            'postTitle': postTitle,
          },
          'linkUrl': '/job_post_detail?postId=${widget.postId}',
        };

        print('🔔 [알림 요청 데이터] $notificationBody');

        final notificationResp = await http.post(
          Uri.parse('${AppConfig.apiBaseUrl}/notifications/send'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(notificationBody),
        );

        print(
            '🔔 [알림 응답] 상태코드: ${notificationResp.statusCode}, 바디: ${notificationResp.body}');

        if (notificationResp.statusCode == 200) {
          print('🔔 지원 알림 전송 성공: $userName이 $postTitle에 지원');
        } else {
          print(
              '🔔 지원 알림 전송 실패: ${notificationResp.statusCode} - ${notificationResp.body}');
        }
      } else if (postData != null && postData['author_corp_id'] != null) {
        // 게시물 작성자가 기업인 경우
        final postOwnerId = postData['author_corp_id'].toString();
        final postTitle = postData['title'] ?? '게시물';

        print('🔔 [Corp 타겟] postOwnerId: $postOwnerId, postTitle: $postTitle');

        final notificationBody = {
          'typeCode': 'job_apply',
          'targetType': 'corp', // 게시물 작성자가 corp인 경우
          'targetId': postOwnerId,
          'senderType': 'user',
          'senderId': userId,
          'variables': {
            'user': userName,
            'postTitle': postTitle,
          },
          'linkUrl': '/job_post_detail?postId=${widget.postId}',
        };

        print('🔔 [알림 요청 데이터] $notificationBody');

        final notificationResp = await http.post(
          Uri.parse('${AppConfig.apiBaseUrl}/notifications/send'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(notificationBody),
        );

        print(
            '🔔 [알림 응답] 상태코드: ${notificationResp.statusCode}, 바디: ${notificationResp.body}');

        if (notificationResp.statusCode == 200) {
          print('🔔 지원 알림 전송 성공: $userName이 $postTitle에 지원');
        } else {
          print(
              '🔔 지원 알림 전송 실패: ${notificationResp.statusCode} - ${notificationResp.body}');
        }
      } else {
        print('🔔 [오류] 게시물 작성자 정보를 찾을 수 없음');
      }
    } catch (e) {
      print('🔔 지원 알림 전송 오류: $e');
    }
  }

  // 지원하기 API 호출
  Future<void> _submitApplication(BuildContext context, String message) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';

      final body = {
        'user_id': userId.isNotEmpty ? int.parse(userId) : null,
        'corp_id': corpId.isNotEmpty ? int.parse(corpId) : null,
        'message': message,
      };

      final resp = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts/${widget.postId}/apply'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (!context.mounted) return;
      if (resp.statusCode == 201) {
        // 지원 성공 시 상대방에게 알림 전송 (백엔드에서 자동 처리)

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('지원이 완료되었습니다! 상대방이 수락하면 자동으로 채팅방이 개설됩니다.')),
        );
      } else if (resp.statusCode == 409) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('이미 지원한 게시물입니다.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('지원 실패: ${resp.body}')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('오류: $e')),
      );
    }
  }

  // 로컬 저장소에 지원한 게시물 ID 저장
  Future<void> _saveAppliedPostToLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');
      final currentUserType = prefs.getString('currentUserType') ?? 'user';

      if (userId == null && corpId == null) return;

      final currentUserId = currentUserType == 'user' ? userId : corpId;
      if (currentUserId == null) return;

      // 기존 지원한 게시물 목록 가져오기
      final existingAppliedPosts =
          prefs.getStringList('applied_posts_$currentUserId') ?? [];

      // 현재 게시물 ID 추가 (중복 방지)
      if (!existingAppliedPosts.contains(widget.postId)) {
        existingAppliedPosts.add(widget.postId);
        await prefs.setStringList(
            'applied_posts_$currentUserId', existingAppliedPosts);
        print('📋 로컬 저장소에 지원한 게시물 저장: ${widget.postId}');
      }
    } catch (e) {
      print('로컬 저장소 저장 오류: $e');
    }
  }

  // 거래 버튼 (페이 요청/지급 또는 거래 취소)
  // 새 플로우:
  // 1. 지원자: 페이 요청 → 리뷰 작성 → 거래 완료 버튼 (게시자 페이 지급 후 활성화)
  // 2. 게시자: 페이 지급 (지원자 페이 요청 + 리뷰 완료 후 활성화) → 리뷰 작성
  Widget _buildTransactionButtons(Map<String, dynamic> applyInfo,
      {required bool isAuthor}) {
    final applyId = applyInfo['id'];
    final paymentRequestedByWorker =
        applyInfo['paymentRequestedByWorker'] == true;
    final paymentConfirmedByEmployer =
        applyInfo['paymentConfirmedByEmployer'] == true;
    final workerReviewCompleted = applyInfo['workerReviewCompleted'] == true;
    final employerReviewCompleted =
        applyInfo['employerReviewCompleted'] == true;
    final cancelRequestedByWorker =
        applyInfo['cancelRequestedByWorker'] == true;
    final cancelRequestedByEmployer =
        applyInfo['cancelRequestedByEmployer'] == true;

    // 작성자(employer/구매자)인지 지원자(worker/판매자)인지 확인
    // isAuthor가 true면 작성자(구매자), false면 지원자(판매자)
    final isWorker = !isAuthor; // 작성자가 아니면 worker

    // 버튼 텍스트 및 활성화 상태 결정
    String buttonText;
    bool buttonEnabled;
    VoidCallback? buttonAction;

    if (isWorker) {
      // 지원자(Worker) 플로우
      // 페이 요청 버튼 클릭 → 바로 리뷰 페이지로 이동 → 리뷰 완료
      if (!paymentRequestedByWorker) {
        // Step 1: 페이 요청 (클릭 시 바로 리뷰 페이지로 이동)
        buttonText = '페이 요청';
        buttonEnabled = true;
        buttonAction = () => _handleRequestPayment(applyId);
      } else if (!workerReviewCompleted) {
        // Step 2: 리뷰 작성 (페이 요청은 했지만 리뷰를 완료하지 않은 경우)
        buttonText = '리뷰 작성';
        buttonEnabled = true;
        buttonAction =
            () => _navigateToReviewPageAndComplete(applyId, isWorker: true);
      } else if (!paymentConfirmedByEmployer) {
        // Step 3: 대기 중 (게시자 페이 지급 대기)
        buttonText = '게시자 페이 지급 대기';
        buttonEnabled = false;
        buttonAction = null;
      } else {
        // Step 4: 거래 완료 (게시자 페이 지급 완료 후)
        buttonText = '거래 완료';
        buttonEnabled = true;
        buttonAction = () => _handleCompleteTransaction(applyId);
      }
    } else {
      // 게시자(Employer) 플로우
      if (!paymentRequestedByWorker) {
        // Step 1: 대기 중 (지원자 페이 요청 대기)
        buttonText = '지원자 페이 요청 대기 중';
        buttonEnabled = false;
        buttonAction = null;
      } else if (!workerReviewCompleted) {
        // Step 2: 대기 중 (지원자 리뷰 대기)
        buttonText = '지원자 리뷰 대기 중';
        buttonEnabled = false;
        buttonAction = null;
      } else if (!paymentConfirmedByEmployer) {
        // Step 3: 페이 지급 (지원자 페이 요청 + 리뷰 완료 후) - 클릭 시 바로 리뷰 페이지로 이동
        buttonText = '페이 지급';
        buttonEnabled = true;
        buttonAction = () => _handleConfirmPayment(applyId);
      } else {
        // Step 4: 지원자가 거래 완료 버튼 클릭 대기
        buttonText = '지원자 거래 완료 대기중!';
        buttonEnabled = false;
        buttonAction = null;
      }
    }

    return Row(
      children: [
        // 거래 취소 버튼
        Expanded(
          child: SizedBox(
            height: 52.h,
            child: ElevatedButton(
              onPressed: () => _handleCancelTransaction(applyId),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Text(
                isWorker
                    ? (cancelRequestedByWorker ? '취소 대기 중' : '취소')
                    : (cancelRequestedByEmployer ? '취소 대기 중' : '취소'),
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'NotoSansKR',
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        // 페이 요청/지급/거래완료 버튼
        Expanded(
          child: SizedBox(
            height: 52.h,
            child: ElevatedButton(
              onPressed: buttonEnabled ? buttonAction : null,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    buttonEnabled ? Color(0xFFEAB349) : Colors.grey[400],
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Text(
                buttonText,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'NotoSansKR',
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // 페이 요청 (지원자) - 새 플로우: 페이 요청 후 바로 리뷰 페이지로 이동
  Future<void> _handleRequestPayment(int applyId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = widget.currentUserType == 'user'
          ? prefs.getString('userId')
          : prefs.getString('corpId');

      final response = await http.post(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/job_posts/apply/$applyId/request-payment'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'user_type': widget.currentUserType,
        }),
      );

      if (!mounted) return;

      final result = jsonDecode(response.body);

      if (result['success'] == true) {
        // 페이 요청 성공 후 바로 리뷰 페이지로 이동
        _navigateToReviewPageAndComplete(applyId, isWorker: true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['error'] ?? '페이 요청에 실패했습니다.')),
        );
      }
    } catch (e) {
      debugPrint('[페이 요청 오류] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('서버 연결에 실패했습니다.')),
        );
      }
    }
  }

  // 페이 지급 확인 (게시자) - 페이 지급 후 리뷰 페이지로 이동
  Future<void> _handleConfirmPayment(int applyId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = widget.currentUserType == 'user'
          ? prefs.getString('userId')
          : prefs.getString('corpId');

      final response = await http.post(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/job_posts/apply/$applyId/confirm-payment'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'user_type': widget.currentUserType,
        }),
      );

      if (!mounted) return;

      final result = jsonDecode(response.body);

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('페이 지급이 완료되었습니다. 리뷰를 작성해주세요.')),
        );
        // 리뷰 페이지로 이동 (게시자가 지원자를 평가 - isWorker: false)
        await _navigateToReviewPageAndComplete(applyId, isWorker: false);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['error'] ?? '페이 지급 확인에 실패했습니다.')),
        );
      }
    } catch (e) {
      debugPrint('[페이 지급 확인 오류] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('서버 연결에 실패했습니다.')),
        );
      }
    }
  }

  // 리뷰 페이지로 이동 후 리뷰 완료 처리
  Future<void> _navigateToReviewPageAndComplete(int applyId,
      {required bool isWorker}) async {
    final data = await _dataFuture;
    if (data == null || !mounted) return;

    // 상대방 이름 가져오기
    String targetUsername = '';
    if (widget.currentUserType == 'user') {
      targetUsername = data['author_corp_name']?.toString() ?? '상대방';
    } else {
      targetUsername = data['author_user_name']?.toString() ?? '상대방';
    }

    if (!mounted) return;

    // 리뷰 페이지로 이동
    // isWorker: 내가 지원자인지 여부
    // isTargetApplicant: 상대방이 지원자인지 여부 (내가 게시자면 상대방은 지원자)
    final result = await Navigator.pushNamed(
      context,
      '/job_review_form',
      arguments: {
        'matchId': applyId,
        'currentUserType': widget.currentUserType,
        'targetUsername': targetUsername,
        'isTargetApplicant': !isWorker, // 내가 지원자가 아니면 상대방이 지원자
      },
    );

    // 리뷰 작성 후 돌아오면 리뷰 완료 API 호출
    if (result == true && mounted) {
      await _completeReview(applyId, isWorker: isWorker);
    }
  }

  // 리뷰 완료 처리
  Future<void> _completeReview(int applyId, {required bool isWorker}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = widget.currentUserType == 'user'
          ? prefs.getString('userId')
          : prefs.getString('corpId');

      final endpoint = isWorker
          ? '${AppConfig.apiBaseUrl}/job_posts/apply/$applyId/complete-worker-review'
          : '${AppConfig.apiBaseUrl}/job_posts/apply/$applyId/complete-employer-review';

      final response = await http.post(
        Uri.parse(endpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'user_type': widget.currentUserType,
        }),
      );

      if (!mounted) return;

      final result = jsonDecode(response.body);

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('리뷰 작성이 완료되었습니다.')),
        );
        // 페이지 새로고침
        setState(() {
          _dataFuture = _fetch();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['error'] ?? '리뷰 완료 처리에 실패했습니다.')),
        );
      }
    } catch (e) {
      debugPrint('[리뷰 완료 처리 오류] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('서버 연결에 실패했습니다.')),
        );
      }
    }
  }

  // 거래 완료 (지원자가 최종 완료) - 확인 팝업 표시
  Future<void> _handleCompleteTransaction(int applyId) async {
    // 확인 팝업 표시
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          title: Text(
            '잠깐!',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              color: Colors.red,
              fontFamily: 'NotoSansKR',
            ),
            textAlign: TextAlign.center,
          ),
          content: Text(
            '거래 금액을 확인 하였나요?',
            style: TextStyle(
              fontSize: 16.sp,
              fontFamily: 'NotoSansKR',
            ),
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(); // 팝업 닫기
              },
              child: Text(
                '취소',
                style: TextStyle(
                  fontSize: 16.sp,
                  color: Colors.grey,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(); // 팝업 닫기
                _executeCompleteTransaction(applyId); // 거래 완료 실행
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFEAB349),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
              child: Text(
                '확인',
                style: TextStyle(
                  fontSize: 16.sp,
                  color: Colors.white,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // 실제 거래 완료 API 호출
  Future<void> _executeCompleteTransaction(int applyId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = widget.currentUserType == 'user'
          ? prefs.getString('userId')
          : prefs.getString('corpId');

      final response = await http.post(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/job_posts/apply/$applyId/complete-transaction'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'user_type': widget.currentUserType,
        }),
      );

      if (!mounted) return;

      final result = jsonDecode(response.body);

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('거래가 완료되었습니다.')),
        );
        // 뒤로가기 (히스토리 페이지로 이동하면 거래 완료로 표시됨)
        if (mounted) {
          Navigator.pop(context, true);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['error'] ?? '거래 완료에 실패했습니다.')),
        );
      }
    } catch (e) {
      debugPrint('[거래 완료 오류] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('서버 연결에 실패했습니다.')),
        );
      }
    }
  }

  // 거래 취소
  Future<void> _handleCancelTransaction(int applyId) async {
    // msgbox를 사용한 확인 다이얼로그 표시
    await msgbox(
      context,
      '거래 취소',
      '정말 거래를 취소하시겠습니까?\n양측 모두 취소를 요청하면 거래가 취소됩니다.',
      false, // yesOnly = false (아니오/예 버튼 둘 다 표시)
      () async {
        // 예 버튼 클릭 시 실행
        if (!mounted) return;

        try {
          final prefs = await SharedPreferences.getInstance();
          final userId = widget.currentUserType == 'user'
              ? prefs.getString('userId')
              : prefs.getString('corpId');

          final response = await http.post(
            Uri.parse(
                '${AppConfig.apiBaseUrl}/job_posts/apply/$applyId/cancel-transaction'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': userId,
              'user_type': widget.currentUserType,
            }),
          );

          if (!mounted) return;

          final result = jsonDecode(response.body);

          if (result['success'] == true) {
            if (result['cancelled'] == true) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('거래가 취소되었습니다.')),
              );
              // 페이지 새로고침 - 지원 전 상태로 완전 초기화
              setState(() {
                _dataFuture = _fetch();
                _hasApplied = false; // 지원 상태 초기화
              });
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content:
                        Text('거래 취소 요청이 완료되었습니다. 상대방도 취소를 요청하면 거래가 취소됩니다.')),
              );
              // 페이지 새로고침
              setState(() {
                _dataFuture = _fetch();
              });
            }
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(result['error'] ?? '거래 취소에 실패했습니다.')),
            );
          }
        } catch (e) {
          debugPrint('[거래 취소 오류] $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('서버 연결에 실패했습니다.')),
            );
          }
        }
      },
      yesText: '예',
      noText: '아니오',
    );
  }

  // 페이 요청 알림 전송 (상대방에게)
  Future<void> _sendPaymentRequestNotification({
    required String targetType,
    required String targetId,
    required String senderName,
  }) async {
    try {
      final notificationBody = {
        'typeCode': 'payment_request',
        'targetType': targetType,
        'targetId': targetId,
        'senderType': widget.currentUserType,
        'senderId': widget.currentUserType == 'user'
            ? (await SharedPreferences.getInstance()).getString('userId') ?? ''
            : (await SharedPreferences.getInstance()).getString('corpId') ?? '',
        'variables': {
          'username': senderName,
        },
        'linkUrl': '/job_post_detail?postId=${widget.postId}',
      };

      final notificationResp = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/notifications/create'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'target_type': targetType,
          'target_id': targetId,
          'type_code': 'payment_request',
          'sender_id': notificationBody['senderId'],
          'message': '$senderName님이 페이 지급을 요청하였습니다!',
          'link_url': '/job_post_detail?postId=${widget.postId}',
          'fcm_title': '페이 지급 요청',
        }),
      );

      if (notificationResp.statusCode == 200) {
        print('🔔 페이 요청 알림 전송 성공 (상대방): $senderName');
      } else {
        print('🔔 페이 요청 알림 전송 실패 (상대방): ${notificationResp.statusCode}');
      }
    } catch (e) {
      print('🔔 페이 요청 알림 전송 오류 (상대방): $e');
    }
  }

  // 페이 요청 알림 전송 (요청한 사람에게)
  Future<void> _sendPaymentRequestNotificationToRequester({
    required String senderName,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserId = widget.currentUserType == 'user'
          ? prefs.getString('userId') ?? ''
          : prefs.getString('corpId') ?? '';
      final currentUserType = widget.currentUserType;

      final notificationResp = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/notifications/create'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'target_type': currentUserType,
          'target_id': currentUserId,
          'type_code': 'payment_request',
          'sender_id': currentUserId,
          'message': '$senderName님의 페이 지급을 기다리고 있습니다! 잠시만 기다려주세요😓',
          'link_url': '/job_post_detail?postId=${widget.postId}',
          'fcm_title': '페이 요청 완료',
        }),
      );

      if (notificationResp.statusCode == 200) {
        print('🔔 페이 요청 알림 전송 성공 (요청자): $senderName');
      } else {
        print('🔔 페이 요청 알림 전송 실패 (요청자): ${notificationResp.statusCode}');
      }
    } catch (e) {
      print('🔔 페이 요청 알림 전송 오류 (요청자): $e');
    }
  }

  // 페이 지급 확인 알림 전송 (지원자에게)
  Future<void> _sendPaymentConfirmNotification({
    required String targetType,
    required String targetId,
    required String senderName,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final senderId = widget.currentUserType == 'user'
          ? prefs.getString('userId') ?? ''
          : prefs.getString('corpId') ?? '';

      final notificationResp = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/notifications/create'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'target_type': targetType,
          'target_id': targetId,
          'type_code': 'payment_confirmed',
          'sender_id': senderId,
          'message': '$senderName님이 페이 지급을 확인하였습니다!',
          'link_url': '/job_post_detail?postId=${widget.postId}',
          'fcm_title': '페이 지급 확인',
        }),
      );

      if (notificationResp.statusCode == 200) {
        print(
            '🔔 페이 지급 확인 알림 전송 성공 (지원자): $senderName -> $targetType:$targetId');
      } else {
        print('🔔 페이 지급 확인 알림 전송 실패 (지원자): ${notificationResp.statusCode}');
      }
    } catch (e) {
      print('🔔 페이 지급 확인 알림 전송 오류 (지원자): $e');
    }
  }

  // 리뷰 페이지로 이동
  void _navigateToReviewPage() async {
    final data = await _dataFuture;
    if (data == null || !mounted) return;

    // 상대방 이름 가져오기
    String targetUsername = '';
    if (widget.currentUserType == 'user') {
      targetUsername = data['author_corp_name']?.toString() ?? '상대방';
    } else {
      targetUsername = data['author_user_name']?.toString() ?? '상대방';
    }

    // 내가 게시자인지 확인 (게시자면 상대방은 지원자)
    final prefs = await SharedPreferences.getInstance();
    final currentUserId = widget.currentUserType == 'user'
        ? prefs.getString('userId')
        : prefs.getString('corpId');

    final authorType = data['author_type']?.toString();
    final authorId = authorType == 'user'
        ? data['author_user_id']?.toString()
        : data['author_corp_id']?.toString();

    // 내가 게시자인지 확인
    final bool isPostAuthor = authorType == widget.currentUserType &&
                              authorId == currentUserId;
    // 상대방이 지원자인지 (내가 게시자면 상대방은 지원자)
    final bool isTargetApplicant = isPostAuthor;

    if (!mounted) return;

    // 리뷰 페이지로 이동
    final result = await Navigator.pushNamed(
      context,
      '/job_review_form',
      arguments: {
        'matchId': data['applyInfo']?['id'],
        'currentUserType': widget.currentUserType,
        'targetUsername': targetUsername,
        'isTargetApplicant': isTargetApplicant,
      },
    );

    // 리뷰 작성 후 돌아오면 페이지 새로고침
    if (result == true && mounted) {
      setState(() {
        _dataFuture = _fetch();
      });
    }
  }

  // 리뷰 통계 섹션 빌드
  Widget _buildReviewStats(Map<String, dynamic>? stats, String? authorType) {
    // stats가 null이면 빈 객체로 처리
    final reviewStats = stats ?? {};

    // 기업 작성자(구매자) - 판매자가 남긴 리뷰
    final isCorpAuthor = authorType == 'corp';

    final labels = isCorpAuthor
        ? [
            '해야할 일에 대해 자세히 설명해줬어요!',
            '잇톡 응답이 빨라요!',
            '페이 지급이 빨라요!',
            '친절해요!',
            '약속된 시간을 잘 지켜요!',
          ]
        : [
            '친절해요!',
            '잇톡 응답이 빨라요!',
            '일잘러에요!',
            '근무 시간을 잘 지켜요!',
            '다음에도 일을 맡기고 싶어요!',
          ];

    final counts = isCorpAuthor
        ? [
            reviewStats['sellerDetailed'] ?? 0,
            reviewStats['sellerResponse'] ?? 0,
            reviewStats['sellerPayment'] ?? 0,
            reviewStats['sellerKind'] ?? 0,
            reviewStats['sellerTimekeeping'] ?? 0,
          ]
        : [
            reviewStats['buyerKind'] ?? 0,
            reviewStats['buyerResponse'] ?? 0,
            reviewStats['buyerSkilled'] ?? 0,
            reviewStats['buyerPunctual'] ?? 0,
            reviewStats['buyerRehire'] ?? 0,
          ];

    final totalReviews = reviewStats['totalReviews'] ?? 0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '받은 리뷰',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black54,
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: Color(0xFFEAB349),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  '$totalReviews',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          // 리뷰 항목 항상 표시 (데이터 없으면 0으로 표시)
          ...List.generate(labels.length, (index) {
            return Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: _buildReviewItem(labels[index], counts[index]),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildReviewItem(String label, int count) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: Colors.grey[200]!, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.black87,
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: count > 0 ? Color(0xFFEAB349) : Colors.grey[300],
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 모집 마감
  Future<void> _closeRecruitment() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('모집 마감'),
        content: const Text('모집을 마감하시겠습니까?\n마감 후에도 다시 모집할 수 있습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('마감', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final response = await http.patch(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts/${widget.postId}/status'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'status': 'closed'}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('모집이 마감되었습니다.')),
        );
        setState(() {
          _dataFuture = _fetch();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('모집 마감에 실패했습니다.')),
        );
      }
    } catch (e) {
      debugPrint('[모집 마감 오류] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('서버 연결에 실패했습니다.')),
        );
      }
    }
  }

  // 다시 모집
  Future<void> _reopenRecruitment() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('다시 모집'),
        content: const Text('다시 모집을 시작하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('확인', style: TextStyle(color: Colors.blue)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final response = await http.patch(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts/${widget.postId}/status'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'status': 'open'}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('다시 모집을 시작했습니다.')),
        );
        setState(() {
          _dataFuture = _fetch();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('다시 모집에 실패했습니다.')),
        );
      }
    } catch (e) {
      debugPrint('[다시 모집 오류] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('서버 연결에 실패했습니다.')),
        );
      }
    }
  }

  // 완료하기
  Future<void> _completePost() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('완료하기'),
        content: const Text('게시글을 완료 처리하시겠습니까?\n완료 후에는 다시 되돌릴 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('완료', style: TextStyle(color: Colors.green)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final response = await http.patch(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts/${widget.postId}/status'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'status': 'completed'}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('게시글이 완료되었습니다.')),
        );
        setState(() {
          _dataFuture = _fetch();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('완료 처리에 실패했습니다.')),
        );
      }
    } catch (e) {
      debugPrint('[완료 처리 오류] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('서버 연결에 실패했습니다.')),
        );
      }
    }
  }
}
