import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'login.dart';
import 'match_card_all_list.dart';
import 'match_card_all_list_corp.dart';
import 'ads/full_overlay_ads.dart';

// ✅ 추가: 서버 모니터, 권한/로그인 팝업들
import 'server_monitor.dart';
import 'popup/popup_access.dart';
import 'popup/popup_login.dart';
import 'popup/popup_noti.dart'; // MarketingConsentPopup 들어있으면 사용
import 'ads/ads_repository.dart';
import 'services/proposal_notification_service.dart';



class AppEntryScreen extends StatefulWidget {
  final bool showAdOnEnter;
  const AppEntryScreen({super.key, this.showAdOnEnter = false});

  @override
  _AppEntryScreenState createState() => _AppEntryScreenState();
}

class _AppEntryScreenState extends State<AppEntryScreen> {
  bool? isLoggedIn;


  @override
  void initState() {
    super.initState();

    // ✅ 앱 실행 시 버전 체크
    _checkVersion();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('event_popup_active', false);

      // ① 패널 광고 이미지 프리패치 (SVG/PNG 모두)
      //    화면 전환/레이아웃 준비와 병렬로 미리 다운로드 → 그리드 렌더링 속도 ↑
      await AdsRepository.I.prefetchOnAppStart(context);

      // ✅ 최초 실행 시 권한/로그인 안내 팝업
      await _checkFirstRunAndShowPermissionPopups();

      // ✅ 진입 시 광고
      if (widget.showAdOnEnter && await OverlayFullAds.shouldShow()) {
        if (!mounted) return;
        await showGeneralDialog(
          context: context,
          barrierLabel: 'overlay_ads',
          barrierDismissible: true,
          barrierColor: Colors.transparent,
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

      // ✅ 서버 모니터링 시작 (전역 네비게이터 기반)
      ServerMonitor().startMonitoring();

      // ✅ 로그인 상태에 따라 라우팅
      await _checkLoginStatus();
    });
  }


  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool('isLoggedIn') ?? false;

    setState(() {
      isLoggedIn = loggedIn;
    });

    if (!loggedIn) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } else {
      _navigateToHome();
    }
  }

  Future<void> _navigateToHome() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');

    if (userId != null && userId != "-1") {
      // 제안 알림 서비스 시작
      ProposalNotificationService.startListening(context);
      
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => MatchCardAllList(
            title: "데일리",
            userId: userId,
            currentUserType: 'user',
          ),
        ),
      );
    } else if (corpId != null && corpId != "-1") {
      // 제안 알림 서비스 시작
      ProposalNotificationService.startListening(context);
      
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => MatchCardAllListCorp(
            title: "데일리",
            corpId: corpId,
          ),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  Future<void> _checkVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final current = info.version; // e.g. '1.2.0'
      debugPrint('📦 PackageInfo.version = ${info.version}'); // ex) 1.2.0+2 ?
      debugPrint('    buildNumber        = ${info.buildNumber}'); // ex) 2

      final url =
          Uri.parse('http://dj28w9sb1co2m.cloudfront.net/app/latest_ios.json');
      final res = await http.get(url).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return;

      final body = jsonDecode(res.body);
      final latest = body is Map ? (body['ios'] as String?) : null;
      if (latest == null || latest.isEmpty) return;

      if (_isLowerVersion(current, latest)) {
        if (!mounted) return;
        _showForceUpdateDialog(latest);
      }
    } catch (_) {
      // 네트워크 오류 등은 무시
    }
  }

  bool _isLowerVersion(String cur, String latest) {
    List<int> a = cur.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    List<int> b = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = (a.length > b.length) ? a.length : b.length;
    a = List<int>.from(a)..length = len;
    b = List<int>.from(b)..length = len;
    for (int i = 0; i < len; i++) {
      final ai = a[i] ?? 0, bi = b[i] ?? 0;
      if (ai < bi) return true;
      if (ai > bi) return false;
    }
    return false;
  }

  void _showForceUpdateDialog(String latest) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('업데이트 필요'),
        content: Text('새 버전 $latest 가 출시되었습니다.\n업데이트 후 계속 이용해 주세요.'),
        actions: [
          TextButton(
            onPressed: () async {
              const storeUrl = 'https://apps.apple.com/app/id6751824018';
              final uri = Uri.parse(storeUrl);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            child: const Text('업데이트'),
          ),
        ],
      ),
    );
  }

  Future<void> _checkFirstRunAndShowPermissionPopups() async {
    final prefs = await SharedPreferences.getInstance();
    final firstRun = prefs.getBool('first_run') ?? true;
    if (!firstRun) return;

    // 권한 동의
    await _showConstrainedDialog(
      context: context,
      child: PopupAccess(onConfirm: () => Navigator.of(context).pop()),
    );

    // (선택) 마케팅 동의 팝업
    await _showConstrainedDialog(
      context: context,
      child: MarketingConsentPopup(
        onAccept: () => Navigator.of(context).pop(),
        onDecline: () => Navigator.of(context).pop(),
      ),
    );

    // 로그인 안내 팝업
    await _showConstrainedDialog(
      context: context,
      child: LoginPopup(onConfirm: () => Navigator.of(context).pop()),
    );

    await prefs.setBool('first_run', false);
  }

  Future<T?> _showConstrainedDialog<T>({
    required BuildContext context,
    required Widget child,
    double maxWidth = 360,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image.asset('assets/app_splash.png', fit: BoxFit.cover),
          ),
          // 필요시 위에 초기 UI 위젯을 쌓습니다.
        ],
      ),
    );
  }
}