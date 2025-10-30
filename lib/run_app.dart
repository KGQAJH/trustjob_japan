import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:async';
import 'app_entry_screen.dart';
import 'package:http/http.dart' as http; // 프리페치용
import 'dart:convert'; // 프리페치용
import 'ads/full_overlay_ads.dart'; // 광고

class SplashStoryPage extends StatefulWidget {
  @override
  _SplashStoryPageState createState() => _SplashStoryPageState();
}

class _SplashStoryPageState extends State<SplashStoryPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progress;

  // 로딩 퍼센트 상태
  double _loadingPercent = 0.0;

  // 스플래시 진행 중 이미지 미리 받아서 캐시에 넣기(빠른 표시)
// 1) 베이스 URL은 서버에 맞게 한 군데에서 관리
  static const String _adsBase = 'https://api.itlab.io.kr';

// 2) 상대경로를 절대경로로 바꿔주는 도우미
  String? _resolveUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    // '/static/...' 또는 'static/...' 모두 대응
    final path = url.startsWith('/') ? url : '/$url';
    return '$_adsBase$path';
  }

  Future<void> _prefetchOverlayImage() async {
    try {
      setState(() => _loadingPercent = 10.0); // 프리패치 시작

      final res = await http
          .get(Uri.parse('https://api.itlab.io.kr/post-ads/overlay'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) {
        debugPrint('[Splash Prefetch] HTTP ${res.statusCode}');
        setState(() => _loadingPercent = 30.0);
        return;
      }

      setState(() => _loadingPercent = 20.0); // API 응답 완료

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final enabled = data['enabled'] == true;
      final ad = (data['ad'] as Map?)?.cast<String, dynamic>();

      final adUrl = _resolveUrl(ad?['image_url'] as String?);
      final fbUrl = _resolveUrl(data['fallbackImageUrl'] as String?);
      final url = enabled ? adUrl : fbUrl;

      if (url == null || url.isEmpty) {
        debugPrint('[Splash Prefetch] no url (enabled=$enabled)');
        setState(() => _loadingPercent = 30.0);
        return;
      }

      debugPrint('[Splash Prefetch] precache: $url');
      await precacheImage(NetworkImage(url), context);
      setState(() => _loadingPercent = 30.0); // 이미지 캐시 완료
    } catch (e) {
      debugPrint('[Splash Prefetch] error: $e');
      setState(() => _loadingPercent = 30.0);
    }
  }

  // 네비게이션 한 군데로 모으기: 광고 끝나면 다음 화면으로 이동
  Future<void> _showOverlayThenGo() async {
    if (!mounted) return;

    setState(() => _loadingPercent = 70.0); // 광고 준비

    // 스플래시 이미지가 계속 깔려있는 상태에서 광고 로더를 호출
    final shouldShow = await OverlayFullAds.shouldShow();
    setState(() => _loadingPercent = 80.0); // 광고 체크 완료

    if (shouldShow) {
      await showGeneralDialog(
        context: context,
        useRootNavigator: true,
        barrierLabel: 'overlay_ads',
        barrierDismissible: true,
        barrierColor: Colors.transparent, // 배경 그대로 보이게
        pageBuilder: (_, __, ___) {
          return const OverlayFullAdsLoader(
            endpoint: 'https://api.itlab.io.kr/post-ads/overlay',
          );
        },
        transitionDuration: const Duration(milliseconds: 180),
        transitionBuilder: (ctx, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      );
    }

    setState(() => _loadingPercent = 95.0); // 광고 완료

    // 짧은 딜레이 후 100%로 업데이트하고 다음 화면으로 이동
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() => _loadingPercent = 100.0);

    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    // 광고 종료 후 다음 화면으로 이동 (이때는 광고 다시 띄우지 않음)
    // 즉시 전환하여 스플래시 이미지가 끊기지 않고 연결되도록 함
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const AppEntryScreen(
          showAdOnEnter: false, // 스플래시에서 이미 광고 처리
        ),
        transitionDuration: Duration.zero, // 애니메이션 없이 즉시 전환
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..forward();

    // 애니메이션 진행에 따라 30-70% 진행률 업데이트
    _controller.addListener(() {
      final animValue = _controller.value; // 0.0 ~ 1.0
      // 애니메이션이 진행되는 동안 30% ~ 70% 범위로 매핑
      final percent = 30.0 + (animValue * 40.0);
      if (mounted && percent > _loadingPercent) {
        setState(() => _loadingPercent = percent);
      }
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _showOverlayThenGo(); // ← 스플래시 위에서 광고 먼저
      }
    });

    // 첫 프레임 이후 광고 이미지 미리 받기(표시 가속)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prefetchOverlayImage();
    });

    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  final Color mainColor = Colors.black;
  final Color textColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: mainColor,
      body: FadeTransition(
        opacity: _progress, // 0→1 페이드인 유지
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ① 전체 화면을 이미지로 채움
            Positioned.fill(
              child: Image.asset(
                'assets/app_splash.png',
                fit: BoxFit.cover, // 화면 가득 채우기 (잘림 허용)
              ),
            ),

            // ② 로딩 퍼센트 표시 (화면 중앙)
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '나에게 딱 맞는 사잇... ',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  Text(
                    '${_loadingPercent.toInt()}%',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
                    ),
                  ),
                ],
              ),
            ),

            // ③ 필요하면 아주 옅은 딤을 추가해서 브랜드/가독성 보정 (선택)
            // Positioned.fill(
            //   child: Container(color: Colors.black.withOpacity(0.0)),
            // ),
          ],
        ),
      ),
    );
  }
}
