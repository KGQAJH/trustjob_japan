import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'dart:io';

/// ✅ 앱 버전 정보를 포함한 HTTP 클라이언트 유틸리티
class AppHttpClient {
  static String? _appVersion;
  static bool _initialized = false;
  static BuildContext? _context;

  /// 앱 버전 정보를 초기화 (앱 시작 시 한 번만 호출)
  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _appVersion = '${packageInfo.version}+${packageInfo.buildNumber}';
      _initialized = true;
      print('✅ [HTTP Client] 앱 버전 초기화: $_appVersion');
    } catch (e) {
      print('🟥 [HTTP Client] 앱 버전 초기화 실패: $e');
      _appVersion = '1.5.2+8'; // 폴백 버전
    }
  }

  /// 전역 컨텍스트 설정 (다이얼로그 표시용)
  static void setContext(BuildContext context) {
    _context = context;
  }

  /// 426 응답 처리 (업데이트 필요)
  static Future<void> _handleUpdateRequired(http.Response response) async {
    try {
      final body = jsonDecode(response.body);
      final message = body['message'] ?? '앱 업데이트가 필요합니다.';

      // 다이얼로그 표시 (컨텍스트가 있고 mounted 상태이며 Navigator가 준비된 경우만)
      if (_context != null && _context!.mounted) {
        try {
          // Navigator가 있는지 확인
          final navigator = Navigator.maybeOf(_context!);
          if (navigator != null) {
            await showDialog(
              context: _context!,
              barrierDismissible: false,
              builder: (context) => PopScope(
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
                    message,
                    style: const TextStyle(fontFamily: 'NotoSansKR'),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () async {
                        // 스토어로 이동
                        final storeUrl = Platform.isIOS
                            ? 'https://apps.apple.com/kr/app/%EC%82%AC%EC%9E%87/id6751824018'
                            : 'https://play.google.com/store/apps/details?id=com.itlab.saet';
                        final uri = Uri.parse(storeUrl);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        }
                      },
                      child: const Text(
                        '업데이트',
                        style: TextStyle(
                          fontFamily: 'NotoSansKR',
                          color: Color(0xFFEAB349),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          } else {
            // Navigator가 없으면 플래그만 설정
            print('⚠️  [HTTP Client] 업데이트 필요 감지 - Navigator 없음');
            // main.dart에서 import 필요
            // main_file.updateRequired = true; // 이건 직접 접근이 안 되므로 다른 방법 필요
          }
        } catch (e) {
          print('⚠️  [HTTP Client] 업데이트 다이얼로그 표시 실패 (Navigator 준비 안됨): $e');
          // Navigator 에러 시 플래그만 설정하고 계속 진행
        }
      } else {
        // ⚠️ 컨텍스트가 없으면 다이얼로그를 표시하지 않고 로그만 출력
        // main() 함수에서 호출된 경우 updateRequired 플래그로 처리됨
        print('⚠️  [HTTP Client] 업데이트 필요 감지 - 컨텍스트 없음 (스플래시 화면에서 처리됨)');
      }
    } catch (e) {
      print('🟥 [HTTP Client] 업데이트 필요 처리 실패: $e');
      // 에러 발생해도 앱을 종료하지 않음 (스플래시 화면에서 처리)
    }
  }

  /// 기본 헤더 (앱 버전 포함)
  static Map<String, String> get defaultHeaders {
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'app-version': _appVersion ?? '1.5.2+8',
    };
  }

  /// GET 요청 (앱 버전 헤더 자동 포함)
  static Future<http.Response> get(
    Uri url, {
    Map<String, String>? headers,
  }) async {
    final mergedHeaders = {...defaultHeaders, ...?headers};
    final response = await http.get(url, headers: mergedHeaders);

    // 426 응답 체크
    if (response.statusCode == 426) {
      await _handleUpdateRequired(response);
    }

    return response;
  }

  /// POST 요청 (앱 버전 헤더 자동 포함)
  static Future<http.Response> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final mergedHeaders = {...defaultHeaders, ...?headers};
    final response = await http.post(url, headers: mergedHeaders, body: body);

    // 426 응답 체크
    if (response.statusCode == 426) {
      await _handleUpdateRequired(response);
    }

    return response;
  }

  /// PUT 요청 (앱 버전 헤더 자동 포함)
  static Future<http.Response> put(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final mergedHeaders = {...defaultHeaders, ...?headers};
    final response = await http.put(url, headers: mergedHeaders, body: body);

    // 426 응답 체크
    if (response.statusCode == 426) {
      await _handleUpdateRequired(response);
    }

    return response;
  }

  /// DELETE 요청 (앱 버전 헤더 자동 포함)
  static Future<http.Response> delete(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final mergedHeaders = {...defaultHeaders, ...?headers};
    final response = await http.delete(url, headers: mergedHeaders, body: body);

    // 426 응답 체크
    if (response.statusCode == 426) {
      await _handleUpdateRequired(response);
    }

    return response;
  }

  /// PATCH 요청 (앱 버전 헤더 자동 포함)
  static Future<http.Response> patch(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final mergedHeaders = {...defaultHeaders, ...?headers};
    final response = await http.patch(url, headers: mergedHeaders, body: body);

    // 426 응답 체크
    if (response.statusCode == 426) {
      await _handleUpdateRequired(response);
    }

    return response;
  }
}
