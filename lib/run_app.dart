import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:async';
import 'app_entry_screen.dart';
import 'package:http/http.dart' as http;      // 프리페치용
import 'dart:convert';                         // 프리페치용
import 'ads/full_overlay_ads.dart';           // 광고


class SplashStoryPage extends StatefulWidget {
  @override
  _SplashStoryPageState createState() => _SplashStoryPageState();
}

class _SplashStoryPageState extends State<SplashStoryPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progress;

  // 스플래시 진행 중 이미지 미리 받아서 캐시에 넣기(빠른 표시)
// 1) 베이스 URL은 서버에 맞게 한 군데에서 관리
static const String _adsBase = 'http://15.165.253.125:3000';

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
      final res = await http
          .get(Uri.parse('http://15.165.253.125:3000/post-ads/overlay'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) {
        debugPrint('[Splash Prefetch] HTTP ${res.statusCode}');
        return;
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final enabled = data['enabled'] == true;
      final ad = (data['ad'] as Map?)?.cast<String, dynamic>();

      final adUrl = _resolveUrl(ad?['image_url'] as String?);
      final fbUrl = _resolveUrl(data['fallbackImageUrl'] as String?);
      final url = enabled ? adUrl : fbUrl;

      if (url == null || url.isEmpty) {
        debugPrint('[Splash Prefetch] no url (enabled=$enabled)');
        return;
      }

      debugPrint('[Splash Prefetch] precache: $url');
      await precacheImage(NetworkImage(url), context);
    } catch (e) {
      debugPrint('[Splash Prefetch] error: $e');
    }
  }





  // 네비게이션 한 군데로 모으기: 광고 끝나면 다음 화면으로 이동
  Future<void> _showOverlayThenGo() async {
    if (!mounted) return;

    // 스플래시 이미지가 계속 깔려있는 상태에서 광고 로더를 호출
    final shouldShow = await OverlayFullAds.shouldShow();
    if (shouldShow) {
      await showGeneralDialog(
        context: context,
        useRootNavigator: true,   
        barrierLabel: 'overlay_ads',
        barrierDismissible: true,
        barrierColor: Colors.transparent, // 배경 그대로 보이게
        pageBuilder: (_, __, ___) {
          return const OverlayFullAdsLoader(
            endpoint: 'http://15.165.253.125:3000/post-ads/overlay',
          );
        },
        transitionDuration: const Duration(milliseconds: 180),
        transitionBuilder: (ctx, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      );
    }

    // 광고 종료 후 다음 화면으로 이동 (이때는 광고 다시 띄우지 않음)
    if (!mounted) return;

  // 팝 직후 같은 프레임에서 pushReplacement를 호출하면 빈 프레임이 보일 수 있습니다.
  // 다음 프레임에 이동하여 깜빡임 제거
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const AppEntryScreen(
            showAdOnEnter: false, // 스플래시에서 이미 광고 처리
          ),
        ),
      );
    });
  }



  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..forward();

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _showOverlayThenGo();  // ← 스플래시 위에서 광고 먼저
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

            // ② 필요하면 아주 옅은 딤을 추가해서 브랜드/가독성 보정 (선택)
            // Positioned.fill(
            //   child: Container(color: Colors.black.withOpacity(0.0)),
            // ),
          ],
        ),
      ),
    );
  }
}
