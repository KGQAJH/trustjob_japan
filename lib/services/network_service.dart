// network_service.dart
import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../components/popup/error_handler.dart';

class NetworkService {
  // 싱글톤 패턴(필요에 따라 사용)
  static final NetworkService _instance = NetworkService._internal();
  factory NetworkService() => _instance;
  NetworkService._internal();

  /// HTTP GET 요청 예제
  Future<http.Response?> getRequest({
    required String url,
    required dynamic context, // 에러팝업에 사용할 BuildContext
    Duration timeout = const Duration(seconds: 10),
    bool showErrorPopup = true, // 에러 팝업 표시 여부 (기본값: true)
  }) async {
    try {
      final response = await http.get(Uri.parse(url)).timeout(timeout);
      if (response.statusCode != 200) {
        if (showErrorPopup && context != null) {
          ErrorHandler.showErrorPopup(
            context,
            "Error",
            "서버 오류가 발생했습니다. 상태 코드: ${response.statusCode}",
          );
        }
        return null;
      }
      return response;
    } on TimeoutException {
      if (showErrorPopup && context != null) {
        ErrorHandler.showErrorPopup(
          context,
          "연결 타임아웃",
          "서버 연결 시간이 초과되었습니다. 다시 시도해 주세요.",
        );
      }
      return null;
    } on SocketException {
      if (showErrorPopup && context != null) {
        ErrorHandler.showErrorPopup(
          context,
          "연결 실패",
          "서버에 연결할 수 없습니다. 인터넷 연결을 확인해 주세요.",
        );
      }
      return null;
    } catch (e) {
      if (showErrorPopup && context != null) {
        ErrorHandler.showErrorPopup(
          context,
          "예외 발생",
          "예기치 못한 오류가 발생했습니다: $e",
        );
      }
      return null;
    }
  }

  /// HTTP POST 요청 예제
  Future<http.Response?> postRequest({
    required String url,
    required dynamic context,
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 10),
    bool showErrorPopup = true, // 에러 팝업 표시 여부 (기본값: true)
  }) async {
    try {
      final response =
          await http.post(Uri.parse(url), body: body).timeout(timeout);
      if (response.statusCode != 200) {
        if (showErrorPopup && context != null) {
          ErrorHandler.showErrorPopup(
            context,
            "Error",
            "서버 오류가 발생했습니다. 상태 코드: ${response.statusCode}",
          );
        }
        return null;
      }
      return response;
    } on TimeoutException {
      if (showErrorPopup && context != null) {
        ErrorHandler.showErrorPopup(
          context,
          "연결 타임아웃",
          "서버 연결 시간이 초과되었습니다. 다시 시도해 주세요.",
        );
      }
      return null;
    } on SocketException {
      if (showErrorPopup && context != null) {
        ErrorHandler.showErrorPopup(
          context,
          "연결 실패",
          "서버에 연결할 수 없습니다. 인터넷 연결을 확인해 주세요.",
        );
      }
      return null;
    } catch (e) {
      if (showErrorPopup && context != null) {
        ErrorHandler.showErrorPopup(
          context,
          "예외 발생",
          "예기치 못한 오류가 발생했습니다: $e",
        );
      }
      return null;
    }
  }
}
