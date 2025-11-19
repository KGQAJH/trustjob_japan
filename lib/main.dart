import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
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
import 'package:trustjob/server_monitor.dart';
import 'package:trustjob/user_career_input_add.dart';
import 'corp_career_input_4_2.dart';
import 'corp_career_input_4_3.dart';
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
import 'account/sns/account_sns_unified.dart';
import 'account/sns/account_sns_corp_unified.dart';
import 'match_card_all_list_corp.dart';
import 'nearmap.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'nearmap_corp.dart';
import 'package:intl/date_symbol_data_local.dart'; // ✅ 추가
import 'SubscriptionPage.dart';
import 'SubscriptionPageUser.dart';
import 'chat_detail_page.dart';
import 'chat_main_page.dart';
import 'noti_page.dart';
import 'communication_tab_page.dart';
import 'user_career_input_1_2.dart';
import 'user_career_input_2_2.dart';
import 'user_career_input_add_2.dart';
import 'user_career_input_3_2.dart';
import 'user_career_input_4_1.dart';
import 'corp_career_input_0.dart';
import 'corp_career_input_3_2.dart';
import 'corp_career_input_5.dart';
import 'popup/popup_sort.dart';
import 'my_info_page.dart';
import 'hrm_page.dart';
import 'option_page.dart';
import 'in_app_notic_and_event.dart';
import 'package:trustjob/account/account_type.dart';
import 'package:trustjob/account/account_tcu.dart';
import 'package:trustjob/account/account_user_info.dart';
import 'package:trustjob/account/account_corp_info.dart';
import 'package:trustjob/account/account_corp_certification.dart';
import 'package:trustjob/account/account_user_complete.dart';
import 'package:trustjob/account/account_corp_complete.dart';
import 'package:trustjob/account/account_corp_noncomplete.dart'; // ✅ 미인증 기업 완료 페이지
import 'package:screen_protector/screen_protector.dart'; // ✅ 추가
import 'package:flutter_screenutil/flutter_screenutil.dart'; // + ScreenUtilInit (LoginScreen 오류 방지)
import 'ads/full_overlay_ads.dart'; // ⬅️ 추가: Loader + View (한 파일에 합쳐둔 버전)
import 'package:hive_flutter/hive_flutter.dart'; // main.dart & summary_cache.dart
import 'package:path_provider/path_provider.dart'; // iOS 파일 경로 문제 예방(선택)
import 'package:trustjob/account/account_country.dart';
import 'app_navigator.dart';
import 'package:trustjob/app_entry_screen.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'dart:math';
import 'account/account_user_certification.dart';
import 'account/account_corp_certification.dart';
import 'account/account_user_info.dart';
import 'account/account_corp_info.dart';
import 'account/account_country.dart';
import 'job_post_list.dart';
import 'job_post_detail.dart';
import 'job_post_create.dart';
// import 'job_apply_form.dart'; // 사용하지 않는 페이지
// import 'job_match_detail.dart'; // 사용하지 않는 페이지
import 'job_review_form.dart';
import 'proposal_history_page.dart';
import 'main_container.dart'; // ✅ 바텀바 고정 컨테이너
import 'utils/http_client.dart'; // ✅ 앱 버전 체크용 HTTP 클라이언트

// Create a RouteObserver instance
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

// ✅ 앱 업데이트 필요 여부 (전역 변수, run_app.dart에서 접근 가능)
bool updateRequired = false;

void main() async {
  print("===== 앱 시작 =====");

  try {
    WidgetsFlutterBinding.ensureInitialized();
    print("✅ WidgetsFlutterBinding 초기화 완료");

    // 네이버 지도 초기화 (에러 처리 추가)
    await FlutterNaverMap().init(
      clientId: 'dh0dodl8y9',
      onAuthFailed: (e) => debugPrint('❌ NaverMap auth failed: $e'),
    );

    // PackageInfo
    try {
      final info = await PackageInfo.fromPlatform();
      print('📦 PackageName/BundleId = ${info.packageName}');
    } catch (e) {
      print("❌ PackageInfo 실패: $e");
    }

    // ✅ HTTP 클라이언트 초기화 (앱 버전 헤더 추가)
    try {
      await AppHttpClient.initialize();
      print("✅ HTTP Client 초기화 완료");

      // ✅ 앱 시작 시 버전 체크
      try {
        final response = await http.get(
          Uri.parse('https://api.itlab.io.kr/ping'),
          headers: {
            'app-version': AppHttpClient.defaultHeaders['app-version'] ?? '1.5.2+8',
          },
        );

        if (response.statusCode == 426) {
          print('🚫 [Version Check] 앱 업데이트 필요 - 앱 종료 예정');
          updateRequired = true;
        } else {
          print('✅ [Version Check] 버전 체크 통과');
        }
      } catch (e) {
        print('⚠️  [Version Check] 버전 체크 실패 (서버 연결 불가): $e');
      }
    } catch (e) {
      print("❌ HTTP Client 초기화 실패: $e");
    }

    // 날짜 초기화
    try {
      await initializeDateFormatting('ko', null);
      print("✅ 날짜 포맷 초기화 완료");
    } catch (e) {
      print("❌ 날짜 포맷 초기화 실패: $e");
    }

    // SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      String? savedUserId = prefs.getString('userId'); // ✅ 저장된 userId 가져오기
      String? savedCorpId = prefs.getString('corpId'); // ✅ 저장된 userId 가져오기
      // ✅ 앱 시작 시 기존 로그인 상태면 FCM 토큰 등록
      if (savedUserId != null || savedCorpId != null) {
        final fcmToken = prefs.getString('fcm_token');
        if (fcmToken != null && fcmToken.isNotEmpty) {
          await _updateTokenOnServer(fcmToken);
        }
      }
      print("✅ SharedPreferences 초기화 완료");
    } catch (e) {
      print("❌ SharedPreferences 실패: $e");
    }

    // Firebase 초기화 (에러 처리 강화)
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      print("✅ Firebase 초기화 완료");

      // ✅ FCM 초기화 추가
      await _initializeFCM();

      // Firebase 앱 상태 확인
      for (final app in Firebase.apps) {
        print(
            '🔥 Firebase app: ${app.name}, projectId=${app.options.projectId}');
      }
    } catch (e) {
      print("❌ Firebase 초기화 실패: $e");
      // Firebase 없이도 앱이 실행되도록 처리
    }

    // Hive 초기화
    try {
      await Hive.initFlutter();
      await Hive.openBox('aiSummary');
      print("✅ Hive 초기화 완료");
    } catch (e) {
      print("❌ Hive 초기화 실패: $e");
    }

    try {
      // Kakao SDK 초기화 (프로덕션)
      // ⚠️ 보안 경고: API 키가 하드코딩되어 있습니다.
      // TODO: 프로덕션 배포 시 환경 변수로 분리하거나 backend OAuth 사용
      // 서버 측 OAuth: POST https://api.itlab.io.kr/login_kakao/oauth/token
      KakaoSdk.init(
        nativeAppKey: 'c6d113462e7c862436640538f70607b2', // 카카오 네이티브 앱 키 (프로덕션: 사잇)
      );
      print("✅ Kakao SDK 초기화 완료 (프로덕션)");
    } catch (e) {
      print("❌ Kakao SDK 초기화 실패: $e");
    }

    // Screen Protector (에러 처리 강화)
    try {
      // 🔒 화면 캡처/녹화 보호 (Android: 차단, iOS: 녹화/미러링/앱 스위처 마스킹)

      await ScreenProtector.preventScreenshotOn();
      await ScreenProtector.protectDataLeakageOn();

      print("✅ Screen Protector 초기화 완료");
    } catch (e) {
      print("❌ Screen Protector 초기화 실패: $e");
    }

    print("===== 앱 실행 준비 완료 =====");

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
  } catch (e, stackTrace) {
    print("===== main() 함수에서 오류 발생 =====");
    print("Error: $e");
    print("StackTrace: $stackTrace");
  }
}

// ✅ FCM 초기화 함수 추가
Future<void> _initializeFCM() async {
  try {
    // 알림 권한 요청
    NotificationSettings settings =
        await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('✅ FCM 알림 권한 승인됨');

      // FCM 토큰 가져오기
      String? token = await FirebaseMessaging.instance.getToken();
      print('📱 FCM Token: $token');

      // 토큰을 SharedPreferences에 임시 저장
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fcm_token', token ?? '');

      // 토큰 갱신 리스너 등록
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        print('🔄 FCM 토큰 갱신: $newToken');
        await prefs.setString('fcm_token', newToken);
        // 로그인된 상태라면 서버에 새 토큰 전송
        await _updateTokenOnServer(newToken);
      });
      // ✅ 포그라운드 메시지 처리 추가
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print('📩 포그라운드 메시지 수신: ${message.notification?.title}');

        // 강제 업데이트 메시지 처리
        final messageType = message.data['type'];
        if (messageType == 'FORCE_UPDATE') {
          print('🚫 [FCM] 강제 업데이트 푸시 수신');
          _handleForceUpdateMessage(message.data);
        }
      });

      // ✅ 백그라운드 메시지 클릭 처리 추가
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        print('📱 백그라운드에서 메시지 클릭: ${message.notification?.title}');

        // 강제 업데이트 메시지 처리
        final messageType = message.data['type'];
        if (messageType == 'FORCE_UPDATE') {
          print('🚫 [FCM] 강제 업데이트 푸시 클릭');
          _handleForceUpdateMessage(message.data);
        }
      });
    } else {
      print('❌ FCM 알림 권한 거부됨');
    }
  } catch (e) {
    print('❌ FCM 초기화 실패: $e');
  }
}

// ✅ 서버에 토큰 업데이트 함수
Future<void> _updateTokenOnServer(String token) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');

    if (userId != null || corpId != null) {
      // ✅ 서버 파라미터 형식에 맞게 수정
      final String targetType = userId != null ? 'user' : 'corp';
      final String targetId = userId ?? corpId!;
      await http.post(
        Uri.parse('https://api.itlab.io.kr/fcm_token/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'target_type': targetType,
          'target_id': targetId,
          'token': token,
          'device_id': 'flutter_app_${targetId}',
        }),
      );
      print('✅ FCM 토큰 서버 업데이트 완료: $targetType:$targetId');
    }
  } catch (e) {
    print('❌ FCM 토큰 서버 업데이트 실패: $e');
  }
}

// ✅ 강제 업데이트 메시지 처리 함수
void _handleForceUpdateMessage(Map<String, dynamic> data) async {
  final minimumVersion = data['minimum_version'] ?? '알 수 없음';
  print('🚫 [Force Update] 최소 요구 버전: $minimumVersion');

  // 전역 네비게이터 컨텍스트 사용
  final context = AppNavigator.key.currentContext;
  if (context == null) {
    print('❌ [Force Update] 컨텍스트를 찾을 수 없음');
    return;
  }

  // 강제 업데이트 다이얼로그 표시
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text(
          '업데이트 필요',
          style: TextStyle(
            fontFamily: 'NotoSansKR',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          '새로운 버전이 출시되었습니다.\n최신 버전으로 업데이트해 주세요.\n\n최소 요구 버전: $minimumVersion',
          style: const TextStyle(
            fontFamily: 'NotoSansKR',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (Platform.isAndroid) {
                // Android: 앱 종료
                SystemNavigator.pop();
              } else {
                // iOS: 앱 종료
                exit(0);
              }
            },
            child: const Text(
              '확인',
              style: TextStyle(
                color: Color(0xFFEAB349),
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ],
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
  DateTime? _pausedTime;
  static const Duration _autoReloadThreshold = Duration(minutes: 15);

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
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      // 백그라운드로 진입 시 시간 기록
      _pausedTime = DateTime.now();
      print('📱 앱이 백그라운드로 진입: $_pausedTime');
    } else if (state == AppLifecycleState.resumed) {
      // 화면 보호 재적용
      ScreenProtector.preventScreenshotOn();
      ScreenProtector.protectDataLeakageOn();

      // ServerMonitor에 앱 복귀 알림 (에러 팝업 방지)
      ServerMonitor().notifyAppResumed();

      // 백그라운드에서 돌아왔을 때 시간 체크
      if (_pausedTime != null) {
        final elapsed = DateTime.now().difference(_pausedTime!);
        print('📱 앱이 포그라운드로 복귀: 경과 시간 ${elapsed.inSeconds}초');

        // 일정 시간 이상 백그라운드에 있었다면 자동 재시작
        if (elapsed > _autoReloadThreshold) {
          print('⚠️ 백그라운드 ${elapsed.inMinutes}분 경과 - 자동 재시작');
          await _autoReloadApp();
        } else {
          print('✅ 백그라운드 시간이 짧아 정상 복귀');
        }

        _pausedTime = null;
      }
    }
  }

  Future<void> _autoReloadApp() async {
    try {
      // 서버 연결 확인
      final response = await http
          .get(
            Uri.parse('https://api.itlab.io.kr/ping'),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        // 서버 정상 - AppEntryScreen으로 이동
        if (!mounted) return;

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const AppEntryScreen(showAdOnEnter: false),
          ),
          (route) => false,
        );
        print('✅ 자동 재시작 완료 - AppEntryScreen으로 이동');
      } else {
        print('⚠️ 서버 응답 오류: ${response.statusCode} - 재시작 취소');
      }
    } catch (e) {
      print('⚠️ 서버 연결 확인 실패: $e - 재시작 취소');
      // 연결 실패 시 재시작하지 않음 (팝업도 표시하지 않음)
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
      debugShowCheckedModeBanner: false, // 디버그 배너 제거 (애플 심사 요구사항)
      navigatorKey: AppNavigator.key, // ✅ 전역 루트 네비게이터 키로 통일
      // ✅ 전역 컨텍스트 설정 (앱 버전 체크용)
      builder: (context, child) {
        AppHttpClient.setContext(context);
        return child ?? const SizedBox.shrink();
      },
      theme: ThemeData.light().copyWith(
        primaryColor: const Color.fromARGB(255, 234, 179, 73), // 앱 대표 색상
        colorScheme: ColorScheme.light(
          primary: const Color.fromARGB(255, 234, 179, 73),
          secondary: const Color.fromARGB(255, 234, 179, 73),
        ),
        textTheme: ThemeData.light().textTheme.apply(
              fontFamily: 'NotoSansKR', // 전역 기본 폰트 설정
            ),
        progressIndicatorTheme:
            const ProgressIndicatorThemeData(color: Colors.black),
        scaffoldBackgroundColor: const Color.fromARGB(255, 18, 32, 47),
        // 입력 필드 테마 지정
        inputDecorationTheme: InputDecorationTheme(
          // 🔹 포커스가 없는 기본 상태
          labelStyle: TextStyle(
            color: Colors.grey.shade400,
            fontWeight: FontWeight.w500,
            fontFamily: 'NotoSansKR',
          ),

          // 🔹 포커스 받으면 위로 올라가는 라벨
          floatingLabelStyle: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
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
      ),
      navigatorObservers: [routeObserver],
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => SplashStoryPage(), // ← run_app.dart의 초기 애니메이션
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
        '/account_corp_noncomplete': (context) =>
            AccountCorpNonComplete(), // ✅ 미인증 기업 완료 페이지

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
        '/career_corp_input_2': (context) =>
            const CorpCareerInputData(corpId: ''),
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
                  as Map<String, dynamic>? ??
              {};
          return UserProfile(
            userId: args['userId']?.toString() ?? '',
            currentUserType: args['currentUserType']?.toString() ?? 'user',
          );
        },
        '/profile_corp': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
                  as Map<String, dynamic>? ??
              {};
          return CorpProfile(corpId: args['corpId']?.toString() ?? '');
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

        // ✅ SNS 회원가입
        '/account_sns': (context) => AccountSnsForm(),
        '/account_sns_apple': (context) => AccountSnsFormApple(),
        '/account_sns_kakao': (context) => AccountSnsFormKakao(),
        '/account_sns_unified': (context) => AccountSnsUnified(),
        '/account_sns_corp_unified': (context) => AccountSnsCorpUnified(),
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

        // ✅ 게시글/매칭 신규 구조
        '/job_post_list': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
                  as Map<String, dynamic>? ??
              {};
          return JobPostListPage(
            currentUserType: args['currentUserType']?.toString() ?? 'user',
          );
        },
        '/job_post_detail': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return JobPostDetailPage(
            postId: args['postId']?.toString() ?? '',
            currentUserType: args['currentUserType']?.toString() ?? 'user',
          );
        },
        '/job_post_create': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
                  as Map<String, dynamic>? ??
              {};
          return JobPostCreatePage(
            currentUserType: args['currentUserType']?.toString() ?? 'user',
            postMode: args['postMode']?.toString() ?? '구해요',
            postId: args['postId']?.toString(),
          );
        },
        // '/job_apply_form': (context) { // 사용하지 않는 페이지
        //   final args = ModalRoute.of(context)!.settings.arguments
        //       as Map<String, dynamic>;
        //   return JobApplyFormPage(
        //     postId: args['postId']?.toString() ?? '',
        //     currentUserType: args['currentUserType']?.toString() ?? 'user',
        //   );
        // },
        // '/job_match_detail': (context) { // 사용하지 않는 페이지
        //   final args = ModalRoute.of(context)!.settings.arguments
        //       as Map<String, dynamic>;
        //   return JobMatchDetailPage(
        //     matchId: args['matchId'] as int,
        //     matchData: args['matchData'] as Map<String, dynamic>,
        //     currentUserType: args['currentUserType']?.toString() ?? 'user',
        //   );
        // },
        '/job_review_form': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
              as Map<String, dynamic>;
          return JobReviewFormPage(
            matchId: args['matchId'] as int,
            currentUserType: args['currentUserType']?.toString() ?? 'user',
            targetUsername: args['targetUsername']?.toString() ?? '',
          );
        },
        '/proposal_history': (context) {
          final args = ModalRoute.of(context)!.settings.arguments
                  as Map<String, dynamic>? ??
              {};
          return ProposalHistoryPage(
            currentUserType: args['currentUserType']?.toString() ?? 'user',
          );
        },
      },
    );
  }
}

// 보안 함수들 - device_info_plus 없이 안전한 디바이스 ID 생성
Future<String> _generateSecureDeviceId(String targetId) async {
  try {
    // 플랫폼 정보와 랜덤 값으로 고유 ID 생성
    final platformInfo = defaultTargetPlatform.toString();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomValue = Random.secure().nextInt(999999);

    // 추가 엔트로피를 위한 해시 체인
    final baseData = '${platformInfo}_${targetId}_${timestamp}_${randomValue}';
    final firstHash = sha256.convert(utf8.encode(baseData)).toString();
    final secondHash =
        sha256.convert(utf8.encode('${firstHash}_trustjob_secure')).toString();

    return 'td_${secondHash.substring(0, 16)}';
  } catch (e) {
    // 완전한 fallback - 타임스탬프와 랜덤값만 사용
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomValue = Random().nextInt(999999);
    final fallbackData = 'fallback_${targetId}_${timestamp}_${randomValue}';
    final bytes = utf8.encode(fallbackData);
    final digest = sha256.convert(bytes);
    return 'td_${digest.toString().substring(0, 16)}';
  }
}

String _maskId(String id) {
  if (id.length <= 4) return '***';
  return '${id.substring(0, 2)}***${id.substring(id.length - 2)}';
}

String _maskToken(String token) {
  if (token.length <= 20) return '***';
  return '${token.substring(0, 10)}...${token.substring(token.length - 10)}';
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

@override
Widget build(BuildContext context) {
  return Scaffold(
    // 테마색이 비치지 않도록 배경 투명 X, 이미지를 덮어 씌움
    body: Stack(
      fit: StackFit.expand,
      children: [
        // ① 앱 스플래시 이미지를 전체 배경으로
        Positioned.fill(
          child: Image.asset(
            'assets/app_splash.png',
            fit: BoxFit.cover,
          ),
        ),
        // ② 추가 UI가 있다면 여기에 쌓이도록 (현재는 비워둠)
      ],
    ),
  );
}
