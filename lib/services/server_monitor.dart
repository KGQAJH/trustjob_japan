import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // SystemNavigator 추가
import 'package:shared_preferences/shared_preferences.dart'; // 이벤트/광고 플래그 확인
import 'package:http/http.dart' as http; // http.Response 사용
import 'network_service.dart';
import 'app_navigator.dart'; // 전역 루트 navigatorKey (AppNavigator.key)
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class ServerMonitor {
  static final ServerMonitor _instance = ServerMonitor._internal();
  factory ServerMonitor() => _instance;
  ServerMonitor._internal();

  Timer? _timer;
  bool _isShowingMaintenancePopup = false;
  DateTime? _lastResumedTime;
  DateTime? _lastPausedTime; // 백그라운드로 전환된 시간

  BuildContext? _safeDialogContext() {
    // 항상 루트 네비게이터 기준으로 overlay → context를 우선 사용
    final nav = AppNavigator.key.currentState;
    return nav?.overlay?.context ?? nav?.context ?? AppNavigator.context;
  }

  bool _isOverlayDialogActive() {
    final nav = AppNavigator.key.currentState;
    final overlayCtx = nav?.overlay?.context;
    if (overlayCtx == null) return false;

    final route = ModalRoute.of(overlayCtx);
    return route?.barrierLabel == 'overlay_ads';
  }

  /// 앱이 백그라운드로 전환됨을 알림
  void notifyAppPaused() {
    _lastPausedTime = DateTime.now();
  }

  /// 앱이 백그라운드에서 복귀했음을 알림
  void notifyAppResumed() {
    _lastResumedTime = DateTime.now();
  }

  /// 최근에 앱이 복귀했는지 확인 (2분 이내)
  bool _isRecentlyResumed() {
    if (_lastResumedTime == null) return false;
    final elapsed = DateTime.now().difference(_lastResumedTime!);
    return elapsed < const Duration(minutes: 2);
  }

  /// 백그라운드에서 오래 있다가 복귀했는지 확인 (5분 이상)
  bool wasInBackgroundLong() {
    if (_lastPausedTime == null || _lastResumedTime == null) return false;
    final backgroundDuration = _lastResumedTime!.difference(_lastPausedTime!);
    return backgroundDuration > const Duration(minutes: 5);
  }

  /// 서버 상태를 주기적으로 확인하고, 실패 시 점검 팝업을 띄운다.
  void startMonitoring({
    BuildContext? context, // ✅ 받아도 무시(하위 호환용)
    Duration interval = const Duration(seconds: 30),
  }) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (timer) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final isEventPopupActive = prefs.getBool('event_popup_active') ?? false;
        if (isEventPopupActive) return;
        if (_isOverlayDialogActive()) return;

        // 백그라운드 복귀 직후에는 에러 팝업 띄우지 않음
        if (_isRecentlyResumed()) {
          return;
        }

        // ✅ 안전 컨텍스트 확보(네트워크 서비스에서 토스트/팝업 등에 쓰일 수 있음)
        final safeCtx = _safeDialogContext();

        // 네트워크 연결 상태 확인 (팝업 표시 안 함)
        bool isNetworkError = false;
        http.Response? response;
        
        try {
          response = await NetworkService().getRequest(
            url: "${AppConfig.apiBaseUrl}/ping",
            context: safeCtx,
            timeout: const Duration(seconds: 5),
            showErrorPopup: false, // 팝업 표시 안 함
          );
        } on SocketException catch (_) {
          // 네트워크 연결 오류
          isNetworkError = true;
        } on TimeoutException catch (_) {
          // 타임아웃 오류
          isNetworkError = true;
        } catch (_) {
          // 기타 오류
        }

        // 네트워크 연결 오류인 경우 네트워크 팝업 표시
        if (isNetworkError && !_isShowingMaintenancePopup) {
          final ctx = _safeDialogContext();
          if (ctx != null) {
            _isShowingMaintenancePopup = true;
            await _showNetworkErrorPopup(ctx);
            _isShowingMaintenancePopup = false;
          }
          return;
        }

        // 네트워크는 연결되었지만 서버 응답이 없는 경우 (재시도)
        if (response == null && !_isShowingMaintenancePopup) {
          try {
            final retry = await NetworkService().getRequest(
              url: "${AppConfig.apiBaseUrl}/ping",
              context: safeCtx,
              timeout: const Duration(seconds: 5),
              showErrorPopup: false, // 팝업 표시 안 함
            );

            if (retry == null) {
              final ctx = _safeDialogContext();
              if (ctx != null) {
                _isShowingMaintenancePopup = true;
                await _showMaintenancePopup(ctx);
                _isShowingMaintenancePopup = false;
              }
            }
          } on SocketException catch (_) {
            // 재시도에서도 네트워크 오류 발생
            final ctx = _safeDialogContext();
            if (ctx != null) {
              _isShowingMaintenancePopup = true;
              await _showNetworkErrorPopup(ctx);
              _isShowingMaintenancePopup = false;
            }
          } catch (_) {
            // 기타 오류는 무시
          }
        }
      } catch (_) {
        // 무시하고 다음 주기 재시도
      }
    });
  }

  void stopMonitoring() {
    _timer?.cancel();
    _timer = null;
  }

  /// 네트워크 연결 오류 팝업 표시
  Future<void> _showNetworkErrorPopup(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final isEventPopupActive = prefs.getBool('event_popup_active') ?? false;
    if (isEventPopupActive) return;
    if (_isOverlayDialogActive()) return;

    // 다음 프레임에서 루트 네비게이터로 안전하게 표출
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;

      showGeneralDialog(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        barrierColor: Colors.black45,
        pageBuilder: (dialogCtx, anim, secondaryAnim) {
          return Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: MediaQuery.of(dialogCtx).size.width * 0.8,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "연결 실패",
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "서버에 연결할 수 없습니다.\n인터넷 연결을 확인해 주세요.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 16,
                          color: Colors.black),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(context, rootNavigator: true).pop();
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEAB349)),
                      child: const Text("확인",
                          style: TextStyle(
                              fontSize: 16,
                              color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 160),
        transitionBuilder: (ctx, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      );
    });
  }

  Future<void> _showMaintenancePopup(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final isEventPopupActive = prefs.getBool('event_popup_active') ?? false;
    if (isEventPopupActive) return;
    if (_isOverlayDialogActive()) return;

    // 다음 프레임에서 루트 네비게이터로 안전하게 표출
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;

      // ⭐ showGeneralDialog + useRootNavigator: true
      showGeneralDialog(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        barrierColor: Colors.black45,
        pageBuilder: (dialogCtx, anim, secondaryAnim) {
          return Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: MediaQuery.of(dialogCtx).size.width * 0.8,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "서버 점검중",
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "현재 서버가 점검 중입니다.\n잠시 후 다시 시도해 주세요.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 16,
                          color: Colors.black),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () async {
                        // 앱 완전 종료 (다음 실행 시 초기화면부터 시작)
                        // SharedPreferences 초기화 플래그 설정
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setBool('force_restart', true);

                        if (Platform.isAndroid) {
                          // Android: 프로세스 완전 종료
                          SystemNavigator.pop();
                          // SystemNavigator.pop이 백그라운드로만 보내는 경우를 대비
                          Future.delayed(const Duration(milliseconds: 300), () {
                            exit(0);
                          });
                        } else {
                          // iOS: 앱 종료
                          exit(0);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEAB349)),
                      child: const Text("확인",
                          style: TextStyle(
                              fontSize: 16,
                              color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 160),
        transitionBuilder: (ctx, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      );
    });
  }
}
