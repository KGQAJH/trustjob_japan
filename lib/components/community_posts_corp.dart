// community_posts_corp.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

/// ───────────────────────── 커뮤니티 인기글 위젯 ─────────────────────────
/// 페이지 진입 시 랜덤으로 1개의 게시글을 선택하여 note_type.png 배경 위에 표시합니다.
class CommunityPostsCorp extends StatefulWidget {
  const CommunityPostsCorp({Key? key}) : super(key: key);

  @override
  State<CommunityPostsCorp> createState() => _CommunityPostsCorpState();
}

class _CommunityPostsCorpState extends State<CommunityPostsCorp>
    with TickerProviderStateMixin {
  static final String baseUrl = '${AppConfig.apiBaseUrl}';
  Map<String, dynamic>? _selectedPost; // 랜덤으로 선택된 1개의 게시글
  bool _isLoading = true;
  String? _error;

  // 애니메이션 컨트롤러들
  late AnimationController _circleController;
  late AnimationController _rectangleController;
  late AnimationController _grayBoxController;
  late AnimationController _textController;
  late AnimationController _contentController;

  // 애니메이션들
  late Animation<double> _circleSizeAnimation;
  late Animation<double> _circlePositionAnimation;
  late Animation<double> _rectangleWidthAnimation;
  late Animation<double> _grayBoxHeightAnimation;
  late Animation<double> _textAnimation;
  late Animation<double> _contentAnimation;

  bool _hasAnimated = false;
  final GlobalKey _widgetKey = GlobalKey();
  static const double _triggerScrollOffset = 400.0; // 스크롤 400px 이상 내리면 애니메이션 시작
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 위젯이 빌드된 후 스크롤 체크 (초기 스크롤 위치 확인)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasAnimated && !_isLoading) {
        // 부모 ScrollView의 스크롤 위치 확인 시도
        _tryGetScrollPosition();
      }
    });
  }
  
  void _tryGetScrollPosition() {
    // Scrollable 위젯 찾기
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable != null && scrollable.position.pixels.isFinite) {
      _handleScroll(scrollable.position.pixels);
    }
  }
  
  void _checkAndStartAnimation() {
    if (_hasAnimated || _isLoading) return;

    // Scrollable 위젯 찾기
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable != null && scrollable.position.pixels.isFinite) {
      final scrollOffset = scrollable.position.pixels;
      print('📜 [CommunityPostsCorp] Current scroll offset: $scrollOffset');

      if (scrollOffset >= _triggerScrollOffset) {
        print('✅ [CommunityPostsCorp] Scroll offset reached, starting animation');
        _hasAnimated = true;
        _startAnimation();
      } else {
        // 스크롤 리스너 추가
        scrollable.position.addListener(_scrollListener);
      }
    } else {
      // Scrollable을 찾을 수 없으면 일정 시간 후 자동 시작 (테스트용)
      print('⚠️ [CommunityPostsCorp] Scrollable not found, will auto-start after delay');
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && !_hasAnimated) {
          _hasAnimated = true;
          _startAnimation();
        }
      });
    }
  }
  
  // 스크롤 리스너 (클로저로 저장)
  void _scrollListener() {
    if (_hasAnimated || _isLoading) return;
    
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable != null && scrollable.position.pixels.isFinite) {
      final scrollOffset = scrollable.position.pixels;
      
      if (scrollOffset >= _triggerScrollOffset) {
        scrollable.position.removeListener(_scrollListener);
        _hasAnimated = true;
        _startAnimation();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchPosts();

    // 애니메이션 컨트롤러 초기화
    _circleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _rectangleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _grayBoxController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500), // 글씨 쓰기 애니메이션 속도 느리게 조절
    );

    // 애니메이션 설정
    _circleSizeAnimation = Tween<double>(begin: 200.0, end: 80.0).animate(
      CurvedAnimation(
        parent: _circleController,
        curve: Curves.easeInOut,
      ),
    );

    _circlePositionAnimation = Tween<double>(
      begin: 0.0, // 중앙
      end: 1.0, // 왼쪽 상단으로 이동
    ).animate(
      CurvedAnimation(
        parent: _circleController,
        curve: Curves.easeInOut,
      ),
    );

    _rectangleWidthAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _rectangleController,
        curve: Curves.easeOut,
      ),
    );

    _grayBoxHeightAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _grayBoxController,
        curve: Curves.easeOut,
      ),
    );

    _textAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _textController,
        curve: Curves.easeOut,
      ),
    );

    _contentAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _contentController,
        curve: Curves.easeOut,
      ),
    );
  }

  void _handleScroll(double scrollOffset) {
    if (_hasAnimated || _isLoading) return;
    
    // 디버깅: 스크롤 위치 출력
    print('📜 [CommunityPostsCorp] Scroll offset: $scrollOffset, Trigger: $_triggerScrollOffset');
    
    // 스크롤이 일정 부분 이상 내려가면 애니메이션 시작
    if (scrollOffset >= _triggerScrollOffset) {
      print('✅ [CommunityPostsCorp] Starting animation at scroll offset: $scrollOffset');
      _hasAnimated = true;
      _startAnimation();
    }
  }

  void _startAnimation() {
    if (!mounted) {
      print('⚠️ [CommunityPostsCorp] Cannot start animation: not mounted');
      return;
    }
    
    print('🎬 [CommunityPostsCorp] Starting animation sequence');
    print('🎬 [CommunityPostsCorp] Circle controller status: ${_circleController.status}');
    print('🎬 [CommunityPostsCorp] Circle controller value: ${_circleController.value}');
    
    // 1단계: 원 애니메이션 시작 (상단으로 이동)
    _circleController.forward();
    
    // 원 애니메이션이 완료되면 직사각형 애니메이션 시작
    void statusListener(AnimationStatus status) {
      if (!mounted) return;
      
      print('🎬 [CommunityPostsCorp] Circle animation status: $status, value: ${_circleController.value}');
      
      // 원 애니메이션이 완료되면 직사각형 애니메이션 시작
      if (status == AnimationStatus.completed) {
        print('🎬 [CommunityPostsCorp] Circle animation completed - starting rectangle animation');
        _circleController.removeStatusListener(statusListener);
        
        // 2단계: 직사각형 애니메이션 시작
        _rectangleController.forward().then((_) {
          if (mounted) {
            print('🎬 [CommunityPostsCorp] Rectangle animation completed - starting gray box animation');
            // 3단계: 회색 박스 애니메이션 시작
            _grayBoxController.forward();
            // 텍스트와 콘텐츠는 직사각형이 나타난 후 시작
            Future.delayed(const Duration(milliseconds: 200), () {
              if (mounted) {
                _textController.forward();
                _contentController.forward();
                print('🎬 [CommunityPostsCorp] All animations started');
              }
            });
          }
        });
      }
    }
    _circleController.addStatusListener(statusListener);
    
    // 만약 애니메이션이 이미 완료되었으면 즉시 다음 단계 시작
    if (_circleController.status == AnimationStatus.completed) {
      print('🎬 [CommunityPostsCorp] Circle already completed, starting rectangle animation immediately');
      _rectangleController.forward().then((_) {
        if (mounted) {
          _grayBoxController.forward();
          Future.delayed(const Duration(milliseconds: 200), () {
            if (mounted) {
              _textController.forward();
              _contentController.forward();
            }
          });
        }
      });
    }
  }

  @override
  void dispose() {
    // 스크롤 리스너 제거
    try {
      final scrollable = Scrollable.maybeOf(context);
      if (scrollable != null) {
        scrollable.position.removeListener(_scrollListener);
      }
    } catch (e) {
      // Context가 이미 dispose된 경우 무시
    }
    
    // 애니메이션 리스너 제거
    _circleController.removeListener(() {});
    
    _circleController.dispose();
    _rectangleController.dispose();
    _grayBoxController.dispose();
    _textController.dispose();
    _contentController.dispose();
    super.dispose();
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
          // 데이터 로드 완료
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
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        // 모든 스크롤 이벤트 감지
        if (notification is ScrollStartNotification ||
            notification is ScrollUpdateNotification || 
            notification is ScrollEndNotification) {
          final metrics = notification.metrics;
          if (metrics.pixels.isFinite) {
            _handleScroll(metrics.pixels);
          }
        }
        return false; // 다른 위젯도 이벤트를 받을 수 있도록 false 반환
      },
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),

        /* 로딩 중 */
        if (_isLoading)
          Padding(
            padding: const EdgeInsets.all(20),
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
              child: _buildAnimatedCard(_selectedPost!),
            ),
        ],
      ),
    );
  }

  /* ---------------- 애니메이션 카드 ---------------- */
  Widget _buildAnimatedCard(Map<String, dynamic> post) {
    // 스크롤 감지를 위한 콜백 등록
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasAnimated && !_isLoading) {
        _checkAndStartAnimation();
      }
    });
    
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth;
        final minCardHeight = 300.h;
        final initialCircleSize = 200.0;
        final finalCircleSize = 80.0;
        final circleSize = (initialCircleSize +
            (_circleSizeAnimation.value * (finalCircleSize - initialCircleSize)))
            .clamp(finalCircleSize, initialCircleSize);

        return Container(
          key: _widgetKey,
          width: cardWidth,
          child: AnimatedBuilder(
            animation: Listenable.merge([
              _circleController,
              _rectangleController,
              _grayBoxController,
              _textController,
              _contentController,
            ]),
            builder: (context, child) {
              // 원의 초기 위치 (중앙)
              final initialX = cardWidth / 2;
              final initialY = minCardHeight / 2;
              // 원의 최종 위치 (왼쪽 상단) - 원과 직사각형이 같은 가로열에 위치
              // 공지사항/이벤트 확인하기 프레임과 동일한 좌우 간격 (10px)
              final finalX = finalCircleSize / 2 + 10;
              final finalY = 20.0; // 상단에서 20px 아래

              // 애니메이션에 따른 현재 위치
              final currentX = initialX +
                  (_circlePositionAnimation.value * (finalX - initialX));
              final currentY = initialY +
                  (_circlePositionAnimation.value * (finalY - initialY));

              // 광고 프레임을 위한 하단 여백 (광고 높이 + 패딩)
              final adFrameHeight = 120.0; // 광고 프레임 예상 높이
              final bottomPadding = 20.0; // 하단 패딩
              // "오늘의 팁" 직사각형의 세로 중간 지점 계산
              final tipRectangleTop = finalY - circleSize / 2;
              final tipRectangleMiddle = tipRectangleTop + circleSize / 2; // 직사각형의 세로 중간
              
              // _buildContent에서 사용할 circleSize를 클로저로 전달하기 위해 변수 저장
              final currentCircleSize = circleSize;
              
              // 콘텐츠 높이를 동적으로 계산하기 위해 LayoutBuilder 사용
              return LayoutBuilder(
                builder: (context, constraints) {
                  // 회색 박스의 실제 필요한 높이를 계산하기 위해 텍스트 렌더링
                  final snippetText = post['snippet'] ?? '';
                  final textPainter = TextPainter(
                    text: TextSpan(
                      text: snippetText,
                      style: TextStyle(
                        fontSize: 13.sp,
      color: Colors.black87,
                        fontFamily: 'NotoSansKR',
      height: 1.4,
                      ),
                    ),
                    maxLines: null,
                    textDirection: TextDirection.ltr,
                  );
                  textPainter.layout(maxWidth: cardWidth - finalX - 10 - 32.r); // right 여백 + 좌우 패딩
                  // 실제 패딩: top = circleSize / 2 + 16.r, bottom = 16.r
                  // 텍스트 높이에 패딩을 더하되, 불필요한 여유 공간 제거
                  final textHeight = textPainter.size.height;
                  final topPadding = currentCircleSize / 2 + 16.r;
                  final bottomPadding = 16.r;
                  final calculatedGrayBoxHeight = textHeight + topPadding + bottomPadding;
                  // 회색 박스 최대 높이 설정 (내용에 맞게 자동 조절, 최대값 제한)
                  final maxGrayBoxHeight = 600.h;
                  final grayBoxHeight = calculatedGrayBoxHeight < maxGrayBoxHeight ? calculatedGrayBoxHeight : maxGrayBoxHeight;
                  
                  // 전체 카드 높이 = 회색 박스 시작 위치 + 회색 박스 높이
                  final totalCardHeight = tipRectangleMiddle + grayBoxHeight;
                  
                  return SizedBox(
                    width: cardWidth,
                    height: totalCardHeight > minCardHeight ? totalCardHeight : minCardHeight,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                      // 회색 바탕 사각형 ("오늘의 팁" 세로 중간부터 시작) - 맨 뒤에 배치
                      Positioned(
                        left: finalX - circleSize / 2, // 원의 왼쪽 가장자리부터 시작
                        right: 10, // 공지사항/이벤트 확인하기 프레임과 동일한 오른쪽 여백 (10px)
                        top: tipRectangleMiddle, // "오늘의 팁" 직사각형의 세로 중간 지점부터 시작
                        child: Transform.scale(
                          scaleY: _grayBoxHeightAnimation.value,
                          alignment: Alignment.topCenter,
                          child: Container(
                            // 높이를 콘텐츠에 맞게 설정
                            height: grayBoxHeight,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12.r),
                              child: SizedBox(
                                height: grayBoxHeight,
                                child: _buildContent(post, currentCircleSize),
                              ),
                            ),
                          ),
                        ),
                      ),

                  // 흰색 직사각형 (원 뒤에서 왼쪽에서 오른쪽으로 확장) - 원과 같은 가로열, 회색 박스 앞에 배치
                  Positioned(
                    left: finalX, // 원의 가로 중간 지점에서 시작
                    top: finalY - circleSize / 2, // 원과 같은 top 위치
                    child: Transform.scale(
                      scaleX: _rectangleWidthAnimation.value,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: cardWidth - finalX - 10, // 공지사항/이벤트 확인하기 프레임과 동일한 오른쪽 여백 (10px)
                        height: circleSize, // 원의 높이와 맞춤
                        padding: EdgeInsets.only(left: circleSize / 2 + 10), // 원의 중간 지점부터 간격 (10px)
      decoration: BoxDecoration(
        color: Colors.white,
                          borderRadius: BorderRadius.circular(12.r),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: _buildTipText(post),
                      ),
                    ),
                  ),

                  // 원 (중앙에서 왼쪽 상단으로 이동하며 작아짐) - 맨 앞에 배치
                  Positioned(
                    left: currentX - circleSize / 2,
                    top: currentY - circleSize / 2, // 직사각형과 같은 top 위치
                    child: Container(
                      width: circleSize,
                      height: circleSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white, // 흰색 배경
        border: Border.all(
                          color: Color(0xFFEAB349), // 노란색 외곽선
                          width: 2.0,
        ),
        boxShadow: [
          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
                      child: Center(
                        child: SvgPicture.asset(
                          'assets/daily/teach.svg',
                          width: circleSize * 0.6,
                          height: circleSize * 0.6,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                    ],
                  ),
                );
                },
              );
            },
          ),
        );
      },
    );
  }

  // title 텍스트 애니메이션 (왼쪽에서 오른쪽으로)
  Widget _buildTipText(Map<String, dynamic> post) {
    final titleText = post['title'] ?? '';
    final visibleLength = (titleText.length * _textAnimation.value).floor();
    final visibleText = titleText.substring(0, visibleLength.clamp(0, titleText.length));

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          visibleText,
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            color: Colors.black, // 검정색 글씨
            fontFamily: 'NotoSansKR',
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  // 회색 영역의 콘텐츠 (snippet만 노출, 위에서 아래로 쓰는 듯한 애니메이션)
  Widget _buildContent(Map<String, dynamic> post, double circleSize) {
    final snippetText = post['snippet'] ?? '';

    return Opacity(
      opacity: _contentAnimation.value,
      child: Transform.translate(
        offset: Offset(0, 20 * (1 - _contentAnimation.value)),
        child: Padding(
          padding: EdgeInsets.only(
            left: 16.r,
            right: 16.r,
            top: circleSize / 2 + 16.r, // 직사각형 높이의 절반만큼 상단 패딩 추가 (글자를 더 아래에 배치)
            bottom: 16.r,
          ),
          child: snippetText.isNotEmpty
              ? Text(
                  snippetText,
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: Colors.black87,
                    fontFamily: 'NotoSansKR',
                    height: 1.4,
                  ),
                )
              : SizedBox.shrink(),
        ),
      ),
    );
  }
}
