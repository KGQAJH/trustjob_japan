import 'dart:async';
import 'package:flutter/material.dart';
import 'network_service.dart';
import 'main.dart'; // navigatorKey가 정의된 파일

class ServerMonitor {
  static final ServerMonitor _instance = ServerMonitor._internal();
  factory ServerMonitor() => _instance;
  ServerMonitor._internal();

  Timer? _timer;
  bool _isShowingMaintenancePopup = false;

  void startMonitoring({
    required BuildContext context,
    Duration interval = const Duration(seconds: 30),
  }) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (timer) async {
      final response = await NetworkService().getRequest(
        url: "http://15.165.253.125:3000/ping",
        context: context,
        timeout: const Duration(seconds: 3),
      );
      if (response == null && !_isShowingMaintenancePopup) {
        print("서버 응답 없음. 점검 중으로 간주합니다.");
        _isShowingMaintenancePopup = true;
        // 여기서 global navigatorKey를 사용하여 최신 context를 전달합니다.
        await _showMaintenancePopup(navigatorKey.currentContext);
        _isShowingMaintenancePopup = false;
      }
    });
  }

  void stopMonitoring() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _showMaintenancePopup(BuildContext? context) async {
    // context가 null이 아니어야 합니다.
    if (context == null) return;

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext innerContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Center(
            child: Container(
              width: MediaQuery.of(innerContext).size.width * 0.8,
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
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "현재 서버가 점검 중입니다.\n잠시 후 다시 시도해 주세요.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.black),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(innerContext).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                    ),
                    child: const Text(
                      "확인",
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
