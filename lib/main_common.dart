import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/server_monitor.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/firebase_options.dart';
import 'package:kakao_flutter_sdk_auth/kakao_flutter_sdk_auth.dart';
import 'package:screen_protector/screen_protector.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'services/app_navigator.dart';
import 'package:trustjob/services/app_entry_screen.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'utils/http_client.dart';
import 'config/app_config.dart';

// Create a RouteObserver instance
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

// ✅ 앱 업데이트 필요 여부 (전역 변수, run_app.dart에서 접근 가능)
bool updateRequired = false;

/// 공통 앱 초기화 함수
/// 환경별로 다른 설정은 AppConfig를 통해 자동 적용
Future<void> initializeApp() async {
  debugPrint("===== 앱 시작 [${AppConfig.environment.toUpperCase()}] =====");
  debugPrint("API URL: ${AppConfig.apiBaseUrl}");

  try {
    WidgetsFlutterBinding.ensureInitialized();

    // 네이버 지도 초기화
    await FlutterNaverMap().init(
      clientId: 'dh0dodl8y9',
      onAuthFailed: (e) => debugPrint('❌ NaverMap auth failed: $e'),
    );

    // PackageInfo
    try {
      await PackageInfo.fromPlatform();
    } catch (e) {
      debugPrint("❌ PackageInfo 실패: $e");
    }

    // HTTP 클라이언트 초기화
    try {
      await AppHttpClient.initialize();

      // 앱 시작 시 버전 체크
      try {
        final response = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/ping'),
          headers: {
            'app-version': AppHttpClient.defaultHeaders['app-version'] ?? '1.5.2+8',
          },
        ).timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            return http.Response('timeout', 408);
          },
        );

        if (response.statusCode == 426) {
          updateRequired = true;
        }
      } catch (e) {
        if (AppConfig.shouldLog) {
          debugPrint('⚠️  [Version Check] 버전 체크 실패: $e');
        }
      }
    } catch (e) {
      debugPrint("❌ HTTP Client 초기화 실패: $e");
    }

    // 날짜 초기화
    try {
      await initializeDateFormatting('ko', null);
    } catch (e) {
      debugPrint("❌ 날짜 포맷 초기화 실패: $e");
    }

    // SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      String? savedUserId = prefs.getString('userId');
      String? savedCorpId = prefs.getString('corpId');
      // 앱 시작 시 기존 로그인 상태면 FCM 토큰 등록
      if (savedUserId != null || savedCorpId != null) {
        final fcmToken = prefs.getString('fcm_token');
        if (fcmToken != null && fcmToken.isNotEmpty) {
          await _updateTokenOnServer(fcmToken);
        }
      }
    } catch (e) {
      debugPrint("❌ SharedPreferences 실패: $e");
    }

    // Firebase 초기화
    try {
      // 이미 초기화되어 있으면 스킵
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }

      // FCM 초기화
      await _initializeFCM();
    } catch (e) {
      debugPrint("❌ Firebase 초기화 실패: $e");
      // Firebase 없이도 앱이 실행되도록 처리
    }

    // Hive 초기화
    try {
      await Hive.initFlutter();
      await Hive.openBox('aiSummary');
    } catch (e) {
      debugPrint("❌ Hive 초기화 실패: $e");
    }

    // Kakao SDK 초기화
    try {
      KakaoSdk.init(
        nativeAppKey: 'c6d113462e7c862436640538f70607b2',
      );
    } catch (e) {
      debugPrint("❌ Kakao SDK 초기화 실패: $e");
    }

    // Screen Protector
    try {
      await ScreenProtector.preventScreenshotOn();
      await ScreenProtector.protectDataLeakageOn();
    } catch (e) {
      debugPrint("❌ Screen Protector 초기화 실패: $e");
    }

    debugPrint("===== 앱 실행 준비 완료 =====");
  } catch (e, stackTrace) {
    debugPrint("===== 초기화 중 오류 발생 =====");
    debugPrint("Error: $e");
    debugPrint("StackTrace: $stackTrace");
  }
}

// FCM 초기화 함수
Future<void> _initializeFCM() async {
  try {
    NotificationSettings settings =
        await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      if (Platform.isIOS) {
        try {
          final apnsToken = await FirebaseMessaging.instance.getAPNSToken();
          if (apnsToken == null) {
            return;
          }
        } catch (e) {
          debugPrint('⚠️  APNS Token 획득 실패: $e');
          return;
        }
      }

      String? token = await FirebaseMessaging.instance.getToken();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fcm_token', token ?? '');

      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        await prefs.setString('fcm_token', newToken);
        await _updateTokenOnServer(newToken);
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final messageType = message.data['type'];
        if (messageType == 'FORCE_UPDATE') {
          _handleForceUpdateMessage(message.data);
        }
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        final messageType = message.data['type'];
        if (messageType == 'FORCE_UPDATE') {
          _handleForceUpdateMessage(message.data);
        }
      });
    } else {
      debugPrint('❌ FCM 알림 권한 거부됨');
    }
  } catch (e) {
    debugPrint('❌ FCM 초기화 실패: $e');
  }
}

// 서버에 토큰 업데이트 함수
Future<void> _updateTokenOnServer(String token) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');

    if (userId != null || corpId != null) {
      final String targetType = userId != null ? 'user' : 'corp';
      final String targetId = userId ?? corpId!;
      await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/fcm_token/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'target_type': targetType,
          'target_id': targetId,
          'token': token,
          'device_id': 'flutter_app_${targetId}',
        }),
      );
    }
  } catch (e) {
    if (AppConfig.shouldLog) {
      debugPrint('❌ FCM 토큰 서버 업데이트 실패: $e');
    }
  }
}

// 강제 업데이트 메시지 처리 함수
void _handleForceUpdateMessage(Map<String, dynamic> data) async {
  final minimumVersion = data['minimum_version'] ?? '알 수 없음';
  final context = AppNavigator.key.currentContext;
  if (context == null) {
    return;
  }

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
                SystemNavigator.pop();
              } else {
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

/// 앱 라이프사이클 가드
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
      _pausedTime = DateTime.now();
      if (AppConfig.shouldLog) {
        print('📱 앱이 백그라운드로 진입: $_pausedTime');
      }
    } else if (state == AppLifecycleState.resumed) {
      ScreenProtector.preventScreenshotOn();
      ScreenProtector.protectDataLeakageOn();
      ServerMonitor().notifyAppResumed();

      if (_pausedTime != null) {
        final elapsed = DateTime.now().difference(_pausedTime!);
        if (AppConfig.shouldLog) {
          print('📱 앱이 포그라운드로 복귀: 경과 시간 ${elapsed.inSeconds}초');
        }

        if (elapsed > _autoReloadThreshold) {
          if (AppConfig.shouldLog) {
            print('⚠️ 백그라운드 ${elapsed.inMinutes}분 경과 - 자동 재시작');
          }
          await _autoReloadApp();
        }

        _pausedTime = null;
      }
    }
  }

  Future<void> _autoReloadApp() async {
    try {
      final response = await http
          .get(
            Uri.parse('${AppConfig.apiBaseUrl}/ping'),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const AppEntryScreen(showAdOnEnter: false),
          ),
          (route) => false,
        );
        if (AppConfig.shouldLog) {
          print('✅ 자동 재시작 완료');
        }
      }
    } catch (e) {
      if (AppConfig.shouldLog) {
        print('⚠️ 서버 연결 확인 실패: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

