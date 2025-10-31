import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:shared_preferences/shared_preferences.dart';

/// 글로벌 Socket.io 연결 관리 서비스 (Singleton)
/// 앱 전체에서 하나의 Socket.io 연결을 유지하여 동시접속자 추적
class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  IO.Socket? _socket;
  bool _isInitialized = false;

  /// Socket.io 연결 초기화 및 시작
  Future<void> initialize() async {
    if (_isInitialized) {
      print('⚠️ Socket.io already initialized');
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');

      // 로그인 상태가 아니면 연결하지 않음
      if ((userId == null || userId == '-1') && (corpId == null || corpId == '-1')) {
        print('⚠️ 로그인하지 않은 상태 - Socket.io 연결 안 함');
        return;
      }

      print('🔌 Socket.io 연결 초기화 중...');

      // Socket.io 연결 설정
      _socket = IO.io(
        'https://api.itlab.io.kr',
        IO.OptionBuilder()
            .setTransports(['websocket']) // 웹소켓만 사용
            .enableAutoConnect() // 자동 연결
            .enableReconnection() // 재연결 활성화
            .setReconnectionAttempts(5) // 최대 5번 재시도
            .setReconnectionDelay(3000) // 3초 간격
            .build(),
      );

      // 연결 성공 이벤트
      _socket?.on('connect', (_) {
        print('✅ 글로벌 Socket.io 연결 성공 (동시접속자 추적용)');
        print('   Socket ID: ${_socket?.id}');

        // 유저 타입 정보 전송 (관리자 대시보드에서 구분하기 위함)
        if (userId != null && userId != '-1') {
          _socket?.emit('user_online', {'userId': userId, 'type': 'user'});
          print('   👤 유저 온라인: $userId');
        } else if (corpId != null && corpId != '-1') {
          _socket?.emit('user_online', {'corpId': corpId, 'type': 'corp'});
          print('   🏢 기업 온라인: $corpId');
        }
      });

      // 연결 실패 이벤트
      _socket?.on('connect_error', (error) {
        print('❌ Socket.io 연결 오류: $error');
      });

      // 연결 끊김 이벤트
      _socket?.on('disconnect', (reason) {
        print('⚠️ Socket.io 연결 끊김: $reason');
      });

      // 재연결 시도 이벤트
      _socket?.on('reconnect_attempt', (attempt) {
        print('🔄 Socket.io 재연결 시도 중... ($attempt)');
      });

      // 재연결 성공 이벤트
      _socket?.on('reconnect', (attemptNumber) {
        print('✅ Socket.io 재연결 성공 (시도 횟수: $attemptNumber)');

        // 재연결 후 다시 user_online 이벤트 전송
        if (userId != null && userId != '-1') {
          _socket?.emit('user_online', {'userId': userId, 'type': 'user'});
        } else if (corpId != null && corpId != '-1') {
          _socket?.emit('user_online', {'corpId': corpId, 'type': 'corp'});
        }
      });

      // 수동 연결 시작
      _socket?.connect();
      _isInitialized = true;

      print('✅ Socket.io 서비스 초기화 완료');
    } catch (e) {
      print('❌ 글로벌 Socket.io 초기화 오류: $e');
    }
  }

  /// 연결 상태 확인
  bool get isConnected => _socket?.connected ?? false;

  /// Socket.io 인스턴스 가져오기
  IO.Socket? get socket => _socket;

  /// 연결 종료 (앱 종료 시에만 호출)
  void dispose() {
    if (_socket != null) {
      print('🔌 Socket.io 연결 종료');
      _socket?.disconnect();
      _socket?.dispose();
      _socket = null;
      _isInitialized = false;
    }
  }
}
