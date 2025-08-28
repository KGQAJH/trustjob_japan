import 'package:flutter/material.dart';
import 'package:trustjob/account/account_corp_proof.dart';
import 'dart:async';
import 'dart:convert';
import 'run_app.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:trustjob/none_used/account_corp(%EB%A6%AC%EB%89%B4%EC%96%BC%EC%A0%84).dart';
import 'package:trustjob/account/account_user_certification.dart';
import 'package:trustjob/components/infomation_check.dart';
import 'package:url_launcher/link.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/account/account_corp_certification.dart';
import 'package:trustjob/account/account_type.dart';
import 'package:trustjob/account/account_tcu.dart';
import 'package:trustjob/account/account_user_certification.dart';
import 'package:trustjob/server_monitor.dart';
import 'package:trustjob/user_career_input_add.dart';
import 'corp_career_input_4_2.dart';
import 'corp_career_input_4_3.dart';
import 'popup/popup_access.dart';
import 'popup/popup_noti.dart';
import 'popup/popup_login.dart';
import 'signup.dart'; // SignUpScreen
import 'none_used/account(리뉴얼전).dart'; // AccountForm
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:kakao_flutter_sdk_auth/kakao_flutter_sdk_auth.dart'; // Kakao SDK
import 'package:google_sign_in/google_sign_in.dart'; // Google Sign-In
import 'user_career_input_0.dart';
import 'user_career_input_1.dart';
import 'user_career_input_2.dart';
import 'user_career_input_3.dart';
import 'user_career_input_4.dart';
import 'corp_career_input_1.dart';
import 'corp_career_input_2.dart';
import 'corp_career_input_3.dart';
import 'corp_career_input_4.dart';
import 'login.dart';
//import 'match_result_user.txt';
import 'none_used/account_corp(리뉴얼전).dart';
import 'popup/popup_complete.dart';
import 'match_card_corp.dart';
import 'match_card_user.dart';
import 'info_page_corp.dart';
import 'info_page_user.dart';
import 'profile_corp.dart';
import 'profile_user.dart';
import 'face.dart';
import 'match_card_all_list.dart';
import 'category_corp_page.dart';
import 'category_user_page.dart';
import 'account/sns/account_sns.dart';
import 'account/sns/account_sns_apple.dart';
import 'account/sns/account_sns_kakao.dart';
import 'match_card_all_list_corp.dart';
import 'nearmap.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'nearmap_corp.dart';
import 'package:intl/date_symbol_data_local.dart'; // ✅ 추가
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'SubscriptionPage.dart';
import 'SubscriptionPageUser.dart';
import 'chat_detail_page.dart';
import 'chat_main_page.dart';
import 'noti_page.dart';
import 'communication_tab_page.dart';
import 'user_career_input_0.dart';
import 'user_career_input_1_2.dart';
import 'user_career_input_2_2.dart';
import 'user_career_input_add_2.dart';
import 'user_career_input_3_2.dart';
import 'user_career_input_add_2.dart';
import 'user_career_input_4_1.dart';
import 'corp_career_input_0.dart';
import 'corp_career_input_3_2.dart';
import 'corp_career_input_5.dart';
import 'popup/popup_sort.dart';
import 'my_info_page.dart';
import 'hrm_page.dart';
import 'option_page.dart';
import 'in_app_notic_and_event.dart';
import 'account/account_type.dart';
import 'account/account_tcu.dart';
import 'account/account_user_info.dart';
import 'account/account_corp_info.dart';
import 'account/account_user_certification.dart';
import 'account/account_user_complete.dart';
import 'account/account_corp_complete.dart';
import 'package:screen_protector/screen_protector.dart'; // ✅ 추가
import 'package:flutter_screenutil/flutter_screenutil.dart'; // + ScreenUtilInit (LoginScreen 오류 방지)
import 'ads/full_overlay_ads.dart'; // ⬅️ 추가: Loader + View (한 파일에 합쳐둔 버전)
import 'package:hive_flutter/hive_flutter.dart'; // main.dart & summary_cache.dart
import 'package:path_provider/path_provider.dart'; // iOS 파일 경로 문제 예방(선택)
import 'account/account_country.dart';

// Create a RouteObserver instance
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NaverMapSdk.instance.initialize(clientId: '4drt838rto');
  final info = await PackageInfo.fromPlatform();
  // iOS: bundle identifier, Android: package name
  // 이 값이 콘솔에 "앱 등록"으로 들어가 있어야 합니다.
  // (예: com.itlab.saeet)
  // ANDROID: SHA-1 fingerprint도 필요할 수 있음(아래 3번 참조)
  // 이 로그 캡처 후 콘솔과 비교하세요.
  // ─────────────────────────────────────────────
  print('📦 PackageName/BundleId = ${info.packageName}');
  await initializeDateFormatting('ko', null);

  final prefs = await SharedPreferences.getInstance();
  String? savedUserId = prefs.getString('userId'); // ✅ 저장된 userId 가져오기
  String? savedCorpId = prefs.getString('corpId'); // ✅ 저장된 userId 가져오기

  // Firebase 초기화
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Hive 초기화
  await Hive.initFlutter();
  await Hive.openBox('aiSummary'); // ✅ 선-오픈 (기존 유지)

  // Kakao SDK 초기화
  KakaoSdk.init(
    nativeAppKey: 'ed69126b87625ccd6f432cbc1635c95f', // 카카오 네이티브 앱 키로 교체
  );

  // 🔒 화면 캡처/녹화 보호 (Android: 차단, iOS: 녹화/미러링/앱 스위처 마스킹)
  try {
    await ScreenProtector.preventScreenshotOn();
    await ScreenProtector.protectDataLeakageOn();
  } catch (e) {
    debugPrint('[ScreenProtector] init error: $e');
  }

  runApp(
    SecureGuard(
      child: ScreenUtilInit(
        designSize: const Size(390, 844), // ← 프로젝트에서 쓰던 값으로 맞추세요
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) => const FigmaToCodeApp(),
      ),
    ),
  );
}

/// 앱 라이프사이클 가드: 재개 시 보호 재적용 (일부 단말/OS 대응)
class SecureGuard extends StatefulWidget {
  final Widget child;
  const SecureGuard({super.key, required this.child});
  @override
  State<SecureGuard> createState() => _SecureGuardState();
}

class _SecureGuardState extends State<SecureGuard> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ScreenProtector.preventScreenshotOn();
      ScreenProtector.protectDataLeakageOn();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class FigmaToCodeApp extends StatelessWidget {
  const FigmaToCodeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      theme: ThemeData.light().copyWith(
        progressIndicatorTheme:
            const ProgressIndicatorThemeData(color: Colors.black),
        scaffoldBackgroundColor: const Color.fromARGB(255, 18, 32, 47),
        // 입력 필드 테마 지정
        inputDecorationTheme: InputDecorationTheme(
          // 🔹 포커스가 없는 기본 상태
          labelStyle: TextStyle(
            color: Colors.grey.shade400,
            fontWeight: FontWeight.w500,
          ),

          // 🔹 포커스 받으면 위로 올라가는 라벨
          floatingLabelStyle: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w700,
          ),

          // 🔹 밑줄 테두리 - 비포커스 상태
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.grey),
          ),

          // 🔹 밑줄 테두리 - 포커스 상태
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.black, width: 2),
          ),
        ),

        // TextField 입력 텍스트 색상
        textTheme: ThemeData.light().textTheme.copyWith(
              bodyMedium: const TextStyle(color: Colors.black), // 입력 값 색상
            ),
      ),
      navigatorObservers: [routeObserver],
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => SplashStoryPage(), // ← run_app.dart의 초기 애니메이션
        //'/loading': (context) => const AppEntryScreen(),
        '/nearmap': (context) => NearbyCorpsScreen(currentUserType: 'user'),
        '/nearmap_corp': (context) => NearbyUserScreen(currentUserType: 'corp'),
        '/popup_sort': (context) => PopupSort(),

        // ✅ 회원가입
        '/account_type': (context) => AccountType(),
        '/account_tcu': (context) => AccountTcu(),
        '/account_country': (context) => AccountCountry(),
        '/account_user_certification': (context) => AccountUserCertification(),
        '/account_user_info': (context) => AccountUserInfo(),
        '/account_corp_certification': (context) => AccountCorpCertification(),
        '/account_corp_proof': (context) => AccountCorpProof(),
        '/account_corp_info': (context) => AccountCorpInfo(),
        '/account_user_complete': (context) => AccountUserComplete(),
        '/account_corp_complete': (context) => AccountCorpComplete(),

        // ✅ 유저 커리어 입력 관련
        '/career_user_input_0': (context) => const UserCareerImage(userId: ''),
        '/career_user_input_1': (context) =>
            const UserEducationInput(userId: ''),
        '/career_user_input_1_2': (context) =>
            const UserCareerInput(userId: ''),
        '/career_user_input_2': (context) => const UserCareerInputJob(),
        '/career_user_input_2_2': (context) => const UserCareerInputJobType(),
        '/career_user_input_3': (context) => const UserCareerInputKeyWord(),
        '/career_user_input_add': (context) => const UserCareerbasicState(),
        '/career_user_input_add_2': (context) => const UserCareerState(),
        '/career_user_input_3_2': (context) => const UserCareerInputSelfIntro(),
        '/career_user_input_4': (context) =>
            UserCareerUploadFile(onUploadSuccess: (_) {}),
        '/career_user_input_4_1': (context) =>
            UserCareerUploadFileJob(onUploadSuccess: (_) {}),

        // ✅ 기업 커리어 입력 관련
        '/career_corp_input_0': (context) => const CorpCareerImage(corpId: ''),
        '/career_corp_input_1': (context) => const CorpCareerInput(corpId: ''),
        '/career_corp_input_2': (context) => const CorpCareerInputData(),
        '/career_corp_input_3': (context) => const CorpCareerInputTarget(),
        '/career_corp_input_3_2': (context) => const CorpCareerInputTarget2(),
        '/career_corp_input_4': (context) => const CorpCareerInputKeyWord(),
        '/career_corp_input_4_2': (context) => const CorpCareerInputKeyWord2(),
        '/career_corp_input_4_3': (context) =>
            const CorpCareerInputKeyWord3(), // ⚠️ 키 중복 방지
        '/career_corp_input_5': (context) =>
            const CorpCareerInputKeyWordIntro(),

        // ✅ 홈/계정 관련
        //'/home_belogin': (context) => HomeScreen(),
        //'/home_no_data_user': (context) => HomeScreenNoDataUser(),
        //'/home_data_user': (context) => HomeScreenDataUser(userId: ''),
        //'/home_data_corp': (context) => HomeScreenDataCorp(corpId: ''),
        '/signup': (context) => const SignUpScreen(),
        //'/account': (context) => const AccountForm(),
        '/account_corp': (context) => const AccountCorpForm(),
        '/login': (context) => const LoginScreen(),

        // ✅ 정보 페이지
        '/info_page_user': (context) => InfoPageUser(userId: '', corpId: ''),
        '/info_page_corp': (context) => InfoPageCorp(corpId: '', userId: ''),
        '/profile_user': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return UserProfile(
            userId: args['userId'] ?? '',
            currentUserType: args['currentUserType'] ?? 'user',
          );
        },
        '/profile_corp': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return CorpProfile(corpId: args['corpId'] ?? '');
        },

        // 내 업체
        '/hrm_page': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return HrmPage(
            key: const ValueKey("hrm_page"),
          );
        },

        // ✅ 매칭
        '/match_card_all_list': (context) =>
            MatchCardAllList(title: '', userId: '', currentUserType: ''),
        '/match_card_all_list_corp': (context) =>
            MatchCardAllListCorp(title: '', corpId: ''),
        '/category_corp_page': (context) => CategoryCorpPage(),
        '/category_user_page': (context) => CategoryUserPage(),

        // ✅ 기타
        '/account_sns': (context) => AccountSnsForm(),
        '/account_sns_apple': (context) => AccountSnsFormApple(),
        '/account_sns_kakao': (context) => AccountSnsFormKakao(),
        '/SubscriptionPage': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return SubscriptionPage(
            userId: args['userId'] ?? '',
            corpId: args['corpId'] ?? '',
            currentUserType: args['currentUserType'] ?? '',
          );
        },
        '/SubscriptionPageUser': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return SubscriptionPageUser(
            userId: args['userId'] ?? '',
            corpId: args['corpId'] ?? '',
            currentUserType: args['currentUserType'] ?? '',
          );
        },

        // ✅ 채팅/커뮤니케이션
        '/communication_main': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return CommunicationHubPage(
            userId: args['userId'] ?? '',
            corpId: args['corpId'] ?? '',
            currentUserType: args['currentUserType'] ?? 'user',
          );
        },
        '/alarm_redirect': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return ChatAlarmRedirectPage(
            userId: args['userId'],
            corpId: args['corpId'],
            currentUserType: args['currentUserType']!,
          );
        },
        '/chat_main': (context) {
          final args =
              ModalRoute.of(context)!.settings.arguments as Map<String, String>;
          return ChatMainPage(
            userId: args['userId']!,
            corpId: args['corpId']!,
            currentUserType: args['currentUserType']!,
          );
        },
        '/chat_detail': (context) {
          final args =
              ModalRoute.of(context)!.settings.arguments as Map<String, String>;
          return ChatDetailPage(
            userId: args['userId']!,
            corpId: args['corpId']!,
            currentUserType: args['currentUserType']!,
          );
        },
        '/my_info_page': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return MyInfoPage(
            userId: args['userId'] ?? '',
            corpId: args['corpId'] ?? '',
            corpName: args['corpName'] ?? '',
            profileImageUrl: args['profileImageUrl'] ?? '',
            coin: args['coin'] ?? 0,
            currentUserType: args['currentUserType']!,
          );
        },
        '/option_page': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return OptionPage(
            userId: args['userId'] ?? '',
            corpId: args['corpId'] ?? '',
            currentUserType: args['currentUserType']!,
          );
        },
        '/notic_and_event': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return InAppNoticAndEvent(
            currentUserType: args['currentUserType']!,
          );
        },
      },
    );
  }
}

class AppEntryScreen extends StatefulWidget {
  const AppEntryScreen({super.key});

  @override
  _AppEntryScreenState createState() => _AppEntryScreenState();
}

class _AppEntryScreenState extends State<AppEntryScreen> {
  bool? isLoggedIn;
  bool? isFirstRun;

  @override
  void initState() {
    super.initState();
    //_checkVersion(); // 앱 실행 시 버전 체크

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance(); // ✅
      await prefs.setBool('event_popup_active', false);
      debugPrint("✅ 앱 시작 시 event_popup_active 초기화 완료");

      // 1) 최초 실행 팝업들 먼저
      await checkFirstRun();

      // 2) 🔥 DB 광고 로더(스켈레톤/시간검증 포함) 노출 시도
      await _maybeShowOverlayAds(context);

      // 3) 광고가 끝난 뒤 라우팅 진행
      await checkLoginStatus();
      ServerMonitor().startMonitoring(context: context);
    });
  }

  Future<void> _maybeShowOverlayAds(BuildContext context) async {
    // “오늘 하루 안보기”로 숨김 중이면 스킵
    final needShow = await OverlayFullAds.shouldShow();
    if (!needShow) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('event_popup_active', true); // 자동 이동 잠시 정지

    // Loader가 내부에서:
    //  - DB 호출
    //  - 로컬시간 비교(start_at ≤ now ≤ end_at일 때만 표시)
    //  - 로딩 중 스켈레톤 UI 노출
    //  - 시간 미포함/에러 시 즉시 닫기
    await showGeneralDialog(
      context: context,
      barrierLabel: 'overlay_ads',
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      pageBuilder: (ctx, _, __) {
        return const OverlayFullAdsLoader(
          endpoint: 'http://15.165.253.125:3000/overlay-ad',
        );
      },
      transitionDuration: const Duration(milliseconds: 180),
      transitionBuilder: (ctx, anim, _, child) =>
          FadeTransition(opacity: anim, child: child),
    );

    await prefs.setBool('event_popup_active', false); // 라우팅 재개
  }

  Future<void> checkFirstRun() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool firstRun = prefs.getBool('first_run') ?? true;

    if (firstRun) {
      await showPermissionPopups();
      await prefs.setBool('first_run', false);
    }
  }

  Future<void> showPermissionPopups() async {
    await _showConstrainedDialog(
      context: context,
      child: PopupAccess(
        onConfirm: () => Navigator.of(context).pop(),
      ),
    );

    //최초 실행 시 마케팅 동의 (필요할 때 주석 해제)
    await _showConstrainedDialog(
      context: context,
      child: MarketingConsentPopup(
        onAccept: () => Navigator.of(context).pop(),
        onDecline: () => Navigator.of(context).pop(),
      ),
    );

    await _showConstrainedDialog(
      context: context,
      child: LoginPopup(
        onConfirm: () => Navigator.of(context).pop(),
      ),
    );
  }

  /// 공통 팝업 래퍼: 크기 제한 + 라운드 + 여백
  Future<T?> _showConstrainedDialog<T>({
    required BuildContext context,
    required Widget child,
    double maxWidth = 360, // ✅ 원하는 팝업 최대 너비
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

  Future<void> _checkVersion() async {
    // ① 현재 앱 버전
    final info = await PackageInfo.fromPlatform();
    final current = info.version; // ex) '1.2.0'
    debugPrint('📦 PackageInfo.version = ${info.version}'); // ex) 1.2.0+2 ?
    debugPrint('    buildNumber        = ${info.buildNumber}'); // ex) 2

    // ② 서버(또는 GitHub raw/json)에서 최신 버전 문자열 가져오기
    final url =
        Uri.parse('https://dj28w9sb1co2m.cloudfront.net/app/latest_ios.json');
    try {
      final res = await http.get(url).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return;
      final latest = jsonDecode(res.body)['ios']; // ex) '1.3.0'

      if (_isLower(current, latest)) {
        if (!mounted) return;
        _showForceUpdateDialog(latest);
      }
    } catch (_) {/* 네트워크 오류 시 무시 */}
  }

  /// '1.2.0' < '1.3.0' 여부
  bool _isLower(String cur, String latest) {
    List<int> a = cur.split('.').map(int.parse).toList();
    List<int> b = latest.split('.').map(int.parse).toList();
    for (int i = 0; i < a.length; i++) {
      if (i >= b.length) return false;
      if (a[i] < b[i]) return true;
      if (a[i] > b[i]) return false;
    }
    return false;
  }

  void _showForceUpdateDialog(String latest) {
    showDialog(
      context: context,
      barrierDismissible: false, // 반드시 업데이트
      builder: (_) => AlertDialog(
        title: const Text('업데이트 필요'),
        content: Text('새 버전 $latest 가 출시되었습니다.\n업데이트 후 계속 이용해 주세요.'),
        actions: [
          TextButton(
            onPressed: () async {
              const storeUrl =
                  'https://apps.apple.com/app/id6745532924'; // App Store 주소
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

  Future<void> checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final bool loggedIn = prefs.getBool('isLoggedIn') ?? false;
    final bool eventPopupActive = prefs.getBool('event_popup_active') ?? false;

    if (eventPopupActive) {
      debugPrint("⛔ 이벤트 팝업 중이므로 자동 이동 중지");
      return; // ✅ 자동 이동 중단
    }

    setState(() {
      isLoggedIn = loggedIn;
    });

    if (!loggedIn) {
      navigateToMainBeLoginScreen();
    } else {
      navigateToHomeScreen();
    }
  }

  Future<void> navigateToMainBeLoginScreen() async {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  }

  Future<void> navigateToHomeScreen() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');

    // ✅ 로그인 타입 저장
    if (corpId != null && corpId != "-1") {
      await prefs.setString('currentUserType', 'corp');
      debugPrint('🎯 currentUserType 저장됨: corp');
    } else if (userId != null && userId != "-1") {
      await prefs.setString('currentUserType', 'user');
      debugPrint('🎯 currentUserType 저장됨: user');
    }

    if (userId != null && userId != "-1") {
      // ✅ 개인회원일 경우 서버에서 경력/학력 확인
      final response = await http.get(
        Uri.parse('http://15.165.253.125:3000/user-data?userId=$userId'),
      );

      if (response.statusCode == 200) {
        final userData = jsonDecode(response.body);
        final hasCareer = userData['hasCareer'] == true;
        final hasEducation = userData['hasEducation'] == true;

        if (!hasCareer && !hasEducation) {
          // 경력/학력 없음 → 입력 페이지로 이동
          Navigator.of(context).pushReplacementNamed('/login');
          return;
        }
      }

      // 경력/학력 있음 → 매칭 페이지로 이동
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => MatchCardAllList(
              title: "데일리", userId: userId, currentUserType: 'user'),
        ),
      );
    } else if (corpId != null && corpId != "-1") {
      // ✅ 기업회원일 경우 서버에서 기업 정보 확인
      final response = await http.get(
        Uri.parse('http://15.165.253.125:3000/corp-data?corpId=$corpId'),
      );

      if (response.statusCode == 200) {
        final corpData = jsonDecode(response.body);
        final hasCorpInfo = corpData['hasCorpinformation'] == true;

        if (!hasCorpInfo) {
          Navigator.of(context).pushReplacementNamed('/corp_career_input_all');
          return;
        }
      }

      // 기업정보 있음 → 매칭 페이지로 이동
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => MatchCardAllListCorp(
            title: "데일리",
            corpId: corpId,
          ),
        ),
      );
    } else {
      // 자동 로그인 정보 없으면 로그인 화면으로
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink(); // 또는 return Container();
  }
}
