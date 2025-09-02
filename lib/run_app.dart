import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:async';
import 'app_entry_screen.dart';
import 'ads/full_overlay_ads.dart';           // DB 광고 다이얼로그
import 'package:http/http.dart' as http;      // 프리페치용
import 'dart:convert';                         // 프리페치용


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
  Future<void> _onSplashEnd() async {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const AppEntryScreen(
          showAdOnEnter: true, // ✅ 다음 화면에서 광고 띄우기
        ),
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

    // 애니메이션이 완료되면 광고 → 다음 화면
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _onSplashEnd();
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
      body: Center(
        child: AnimatedBuilder(
          animation: _progress,
          builder: (context, child) {
            double t = _progress.value;

            double offset = 30.w * t; // 사/잇 벌어짐
            double fadeOpacity = (t * 2 - 1).clamp(0.0, 1.0);
            double slideOffset = (1 - fadeOpacity) * 40.w;

            double centerX = MediaQuery.of(context).size.width / 2;

            return Stack(
              alignment: Alignment.center,
              children: [
                // '사' - 기준을 왼쪽으로 더 벌림
                Positioned(
                  left: centerX - 70.w - offset,
                  child: Text(
                    '사',
                    style: TextStyle(
                      fontSize: 64.sp,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),

                // '잇'
                Positioned(
                  left: centerX + 10.w + offset,
                  child: Text(
                    '잇',
                    style: TextStyle(
                      fontSize: 64.sp,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),

                // '람을' → 사 오른쪽
                Positioned(
                  left: centerX - 70.w - offset + 60.w - slideOffset,
                  top: MediaQuery.of(context).size.height / 2.h,
                  child: Opacity(
                    opacity: fadeOpacity,
                    child: Text(
                      '람을',
                      style: TextStyle(
                        fontSize: 25.sp,
                        fontWeight: FontWeight.w400,
                        color: textColor,
                      ),
                    ),
                  ),
                ),

                // '다' → 잇 오른쪽
                Positioned(
                  left: centerX + 10.w + offset + 60.w - slideOffset,
                  top: MediaQuery.of(context).size.height / 2.h,
                  child: Opacity(
                    opacity: fadeOpacity,
                    child: Text(
                      '다.',
                      style: TextStyle(
                        fontSize: 25.sp,
                        fontWeight: FontWeight.w400,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
