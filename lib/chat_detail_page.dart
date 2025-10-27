import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '/components/top_navigation_bar_nomal_form.dart';
import 'noti_page.dart';
import 'letterbox_main_page.dart';
import 'package:http/http.dart' as http;
import 'popup/msgbox.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'communication_tab_page.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가 필요
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatDetailPage extends StatefulWidget {
  final String userId;
  final String corpId;
  final String currentUserType; // 'user' or 'corp'

  const ChatDetailPage({
    Key? key,
    required this.userId,
    required this.corpId,
    required this.currentUserType,
  }) : super(key: key);

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  int? roomId;
  List<dynamic> messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  IO.Socket? socket;
  bool isUserExited = false;
  bool isCorpExited = false;
  bool get isUser => widget.userId.isNotEmpty;
  bool _isActionBarVisible = false;
  List<ChatNotice> _notices = [];
  bool hasExited = false;
  String userName = '';
  String corpName = '';
  bool _isInBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeChatRoom();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FocusScope.of(context).requestFocus(_focusNode);
      SystemChannels.textInput.invokeMethod('TextInput.show');
    });
  }

  // 채팅방 초기화 (재시도 로직 포함)
  Future<void> _initializeChatRoom() async {
    await fetchRoomIdAndMessages();
    
    // 채팅방을 찾지 못한 경우 재시도
    if (roomId == null) {
      debugPrint('🔄 [채팅방 초기화] 채팅방을 찾지 못해 재시도...');
      await Future.delayed(const Duration(seconds: 2));
      await fetchRoomIdAndMessages();
      
      // 여전히 찾지 못한 경우 한 번 더 재시도
      if (roomId == null) {
        debugPrint('🔄 [채팅방 초기화] 두 번째 재시도...');
        await Future.delayed(const Duration(seconds: 2));
        await fetchRoomIdAndMessages();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.resumed:
        debugPrint('🟢 [ChatDetail] 앱이 포그라운드로 전환됨');
        _isInBackground = false;
        // 소켓 연결 상태 확인 및 복구
        if (socket != null && !socket!.connected && roomId != null) {
          debugPrint('🔄 [ChatDetail] 연결이 끊어져 있어 재연결 시도');
          connectSocket();
          // 메시지 동기화
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              fetchMessages();
              markMessagesAsRead();
            }
          });
        }
        break;
      case AppLifecycleState.paused:
        debugPrint('🟡 [ChatDetail] 앱이 백그라운드로 전환됨 (연결 유지)');
        _isInBackground = true;
        // 백그라운드 상태에서도 연결을 유지하기 위해 소켓을 끊지 않음
        break;
      case AppLifecycleState.inactive:
        debugPrint('🟡 [ChatDetail] 앱이 비활성 상태 (화면 잠금 등)');
        // 비활성 상태에서도 연결 유지
        break;
      case AppLifecycleState.detached:
        debugPrint('🔴 [ChatDetail] 앱이 종료되는 중');
        break;
      case AppLifecycleState.hidden:
        debugPrint('🟡 [ChatDetail] 앱이 숨김 상태');
        break;
    }
  }

  Future<void> fetchRoomIdAndMessages() async {
    debugPrint('🔍 [채팅방 조회] corpId: ${widget.corpId}, userId: ${widget.userId}');
    
    // userId가 비어있으면 처리
    String targetUserId = widget.userId;
    if (targetUserId.isEmpty) {
      debugPrint('🔄 [채팅방 조회] userId가 비어있음 - 처리 시작');
      
      if (widget.currentUserType == 'corp') {
        // 기업 사용자의 경우: 채팅방 목록에서 userId 조회
        debugPrint('🔄 [채팅방 조회] 기업 사용자 - 채팅방 목록에서 userId 조회');
        final response = await http.get(Uri.parse(
            'https://api.itlab.io.kr/chat_rooms?corpId=${widget.corpId}'));
        
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final rooms = data['chatRooms'];
          
          if (rooms.isNotEmpty) {
            // 게시물 채팅방 우선 선택 (job_post_id가 있는 채팅방)
            var selectedRoom = rooms.firstWhere(
              (room) => room['job_post_id'] != null,
              orElse: () => rooms[0], // 게시물 채팅방이 없으면 첫 번째 채팅방
            );
            
            targetUserId = selectedRoom['user_id'].toString();
            debugPrint('🔄 [채팅방 조회] 선택된 채팅방: userId=$targetUserId, job_post_id=${selectedRoom['job_post_id']}');
          } else {
            debugPrint('❌ [채팅방 조회] 채팅방이 없음');
            return;
          }
        } else {
          debugPrint('❌ [채팅방 조회] 채팅방 목록 조회 실패');
          return;
        }
      } else {
        // 일반 사용자의 경우: SharedPreferences에서 조회
        debugPrint('🔄 [채팅방 조회] 일반 사용자 - SharedPreferences에서 조회');
        final prefs = await SharedPreferences.getInstance();
        targetUserId = prefs.getString('userId') ?? '';
        
        if (targetUserId.isEmpty) {
          debugPrint('❌ [채팅방 조회] SharedPreferences에서도 userId를 찾을 수 없음');
          return;
        }
        debugPrint('🔄 [채팅방 조회] SharedPreferences에서 userId 조회: $targetUserId');
      }
    }
    
    final response = await http.get(Uri.parse(
        'https://api.itlab.io.kr/chat_rooms?corpId=${widget.corpId}'));

    debugPrint('🔍 [채팅방 조회] 응답 상태: ${response.statusCode}');
    debugPrint('🔍 [채팅방 조회] 응답 본문: ${response.body}');

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final rooms = data['chatRooms'];
      
      debugPrint('🔍 [채팅방 조회] 조회된 채팅방 수: ${rooms.length}');
      
      final targetRoom = rooms.firstWhere(
        (room) => room['user_id'].toString() == targetUserId,
        orElse: () => null,
      );

      if (targetRoom != null) {
        debugPrint('🔍 [채팅방 조회] 대상 채팅방 발견: ${targetRoom['id']}');
        
        setState(() {
          roomId = targetRoom['id'];

          // ✅ 퇴장 상태 체크 - chat_room_status 테이블 확인
          _checkExitStatus();

          userName = targetRoom['user_name'] ?? '유저';
          corpName = targetRoom['corp_name'] ?? '기업';
        });

        await fetchNotices();
        await fetchMessages();
        await markMessagesAsRead();
        connectSocket();

        debugPrint('🔍 [채팅방 조회] roomId: $roomId');
        debugPrint('🔍 [채팅방 조회] targetType: ${widget.currentUserType}');
      } else {
        debugPrint('⚠️ [채팅방 조회] 대상 채팅방을 찾을 수 없음');
        debugPrint('⚠️ [채팅방 조회] targetUserId: $targetUserId, rooms: $rooms');
      }
    } else {
      debugPrint('❌ [채팅방 조회] API 호출 실패: ${response.statusCode}');
    }
  }

  // ✅ 퇴장 상태 확인 함수 추가
  Future<void> _checkExitStatus() async {
    if (roomId == null) return;

    try {
      final response = await http.get(Uri.parse(
          'https://api.itlab.io.kr/chat_rooms/status?roomId=$roomId'));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          isUserExited = data['userExited'] ?? false;
          isCorpExited = data['corpExited'] ?? false;
        });
      }
    } catch (e) {
      debugPrint('퇴장 상태 확인 오류: $e');
    }
  }

  Future<void> fetchNotices() async {
    if (roomId == null) {
      debugPrint('⚠️ [공지사항 조회] roomId 없음 - 공지 조회 생략');
      return;
    }

    debugPrint('🔍 [공지사항 조회] roomId: $roomId, targetType: ${widget.currentUserType}');
    
    final response = await http.get(Uri.parse(
      'https://api.itlab.io.kr/chat_notices/list?roomId=$roomId&targetType=${widget.currentUserType}',
    ));

    debugPrint('🔍 [공지사항 조회] 응답 상태: ${response.statusCode}');
    debugPrint('🔍 [공지사항 조회] 응답 본문: ${response.body}');

    if (response.statusCode == 200) {
      final body = json.decode(response.body);
      final raw = body['data'];

      debugPrint('🔍 [공지사항 조회] raw 데이터: $raw');

      final List list = raw is List ? raw : raw.values.toList();

      debugPrint('🔍 [공지사항 조회] 변환된 리스트: $list');

      setState(() {
        _notices = list.map((e) => ChatNotice.fromJson(e)).toList()
          ..sort((a, b) => a.priority.compareTo(b.priority));
      });
      
      debugPrint('🔍 [공지사항 조회] 최종 공지사항 수: ${_notices.length}');
    } else {
      debugPrint('❌ [공지사항 조회] API 호출 실패: ${response.statusCode}');
    }
  }

  Future<void> markMessagesAsRead() async {
    if (roomId == null) return;

    final response = await http.patch(
      Uri.parse('https://api.itlab.io.kr/chat/chat_messages/mark_read'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'roomId': roomId,
        'readerType': widget.currentUserType, // 'user' or 'corp'
      }),
    );

    if (response.statusCode == 200) {
      debugPrint('✅ 메시지 읽음 처리 완료');
      // ✅ 읽음 처리 후 메시지 목록 갱신
      await fetchMessages();
    } else {
      debugPrint('⚠ 메시지 읽음 처리 실패: ${response.body}');
    }
  }

  Future<void> fetchMessages() async {
    if (roomId == null) return;

    final response = await http.get(Uri.parse(
        'https://api.itlab.io.kr/chat/chat_messages?roomId=$roomId'));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        messages = data;
      });
      _scrollToBottom();
    }
  }

  Future<void> handleExit() async {
    await msgbox(
      context,
      '채팅 퇴장',
      '채팅방에서 퇴장하시겠습니까?',
      false,
      () async {
        final res = await http.post(
          Uri.parse('https://api.itlab.io.kr/chat_rooms/leave'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'roomId': roomId,
            'userType': widget.currentUserType,
            'userId': widget.userId,
            'corpId': widget.corpId,
          }),
        );

        if (res.statusCode == 200) {
          // ✅ 퇴장 상태 즉시 업데이트
          setState(() {
            if (widget.currentUserType == 'user') {
              isUserExited = true;
            } else {
              isCorpExited = true;
            }
          });

          await msgbox(
            context,
            '알림',
            '채팅에서 퇴장하였습니다.',
            true,
            () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => CommunicationHubPage(
                    userId: widget.userId,
                    corpId: widget.corpId,
                    currentUserType: widget.currentUserType,
                    fromChatExit: true,
                  ),
                ),
                (route) => false,
              );
            },
          );
        } else {
          await msgbox(
            context,
            '오류',
            '퇴장 처리 중 오류가 발생했습니다.',
            true,
            () {},
          );
        }
      },
      onNoPressed: () {},
    );
  }

  void connectSocket() {
    debugPrint('🔌 [ChatDetail] WebSocket 연결 시작');
    debugPrint('🔌 [ChatDetail] roomId: $roomId');
    debugPrint('🔌 [ChatDetail] currentUserType: ${widget.currentUserType}');
    
    // 기존 소켓이 있으면 정리
    if (socket != null) {
      debugPrint('🔌 [ChatDetail] 기존 소켓 정리');
      socket?.dispose();
      socket = null;
    }

    debugPrint('🔌 [ChatDetail] 새 소켓 생성 중...');
    socket = IO.io('https://api.itlab.io.kr', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
      // ✅ 재연결 설정 추가
      'reconnection': true,
      'reconnectionAttempts': 10, // 최대 10번 재시도
      'reconnectionDelay': 1000, // 첫 재연결 대기 시간 (1초)
      'reconnectionDelayMax': 5000, // 최대 재연결 대기 시간 (5초)
      'timeout': 20000, // 연결 타임아웃 (20초)
      // ✅ 백그라운드에서도 연결 유지
      'forceNew': false,
      'multiplex': true,
    });
    debugPrint('🔌 [ChatDetail] 소켓 생성 완료');

    socket?.onConnect((_) {
      debugPrint('🟢 [ChatDetail] WebSocket 연결됨');
      debugPrint('🟢 [ChatDetail] roomId: $roomId');
      debugPrint('🟢 [ChatDetail] userType: ${widget.currentUserType}');
      debugPrint('🟢 [ChatDetail] userId: ${widget.currentUserType == 'user' ? widget.userId : widget.corpId}');
      
      socket?.emit('joinRoom', {
        'roomId': roomId,
        'userType': widget.currentUserType,
        'userId':
            widget.currentUserType == 'user' ? widget.userId : widget.corpId,
      });
      debugPrint('🟢 [ChatDetail] joinRoom emit 완료');
    });

    // ✅ 상대방이 보낸 메시지 수신
    socket?.on('receiveMessage', (data) {
      debugPrint('📥 [ChatDetail] 수신된 메시지: $data');
      if (mounted) {
        setState(() {
          // ✅ 중복 방지: 동일 ID의 메시지가 없을 때만 추가
          final messageId = data['id'];
          final exists = messages.any((msg) => msg['id'] == messageId);
          if (!exists) {
            messages.add(data);
          }
        });
        _scrollToBottom();

        // ✅ 새 메시지 수신 시 자동 읽음 처리 (포그라운드일 때만)
        if (!_isInBackground) {
          markMessagesAsRead();
        }
      }
    });

    // ✅ 내가 보낸 메시지 전송 성공 확인
    socket?.on('messageSent', (data) {
      debugPrint('✅ [ChatDetail] 메시지 전송 성공: $data');
      if (mounted) {
        setState(() {
          // ✅ 임시 메시지 제거 후 실제 메시지로 교체
          messages.removeWhere((msg) => msg['id'] == 'temp');
          messages.add(data);
        });
        _scrollToBottom();
      }
    });

    // ✅ 상대방 퇴장 알림 처리
    socket?.on('userExited', (data) {
      if (mounted) {
        setState(() {
          if (data['userType'] == 'user') {
            isUserExited = true;
          } else {
            isCorpExited = true;
          }
        });
      }
    });

    socket?.onDisconnect((reason) {
      debugPrint('🔴 [ChatDetail] WebSocket 연결 해제됨: $reason');
      // 서버 측 연결 해제가 아닌 경우 자동 재연결 시도
      if (reason != 'io server disconnect' && !_isInBackground) {
        debugPrint('🔄 [ChatDetail] 자동 재연결 대기 중...');
      }
    });

    socket?.onReconnect((attemptNumber) {
      debugPrint('✅ [ChatDetail] 재연결 성공 (시도 횟수: $attemptNumber)');
      // 재연결 후 메시지 동기화
      if (mounted && roomId != null) {
        fetchMessages();
      }
    });

    socket?.onReconnectAttempt((attemptNumber) {
      debugPrint('🔄 [ChatDetail] 재연결 시도 중... ($attemptNumber번째)');
    });

    socket?.onReconnectError((error) {
      debugPrint('❌ [ChatDetail] 재연결 오류: $error');
    });

    socket?.onReconnectFailed((_) {
      debugPrint('❌ [ChatDetail] 재연결 실패 (최대 시도 횟수 초과)');
    });

    socket?.onError((error) {
      debugPrint('❌ [ChatDetail] WebSocket 오류: $error');
    });

    socket?.onConnectError((error) {
      debugPrint('❌ [ChatDetail] WebSocket 연결 오류: $error');
    });

    socket?.onDisconnect((reason) {
      debugPrint('🔴 [ChatDetail] WebSocket 연결 해제됨: $reason');
    });
  }

  void sendMessage() async {
    final isUser = widget.currentUserType == 'user';
    final hasExited = (isUser && isUserExited) || (!isUser && isCorpExited);

    // ✅ 상대방이 퇴장했거나 내가 퇴장한 경우 메시지 전송 불가
    final otherExited = (isUser && isCorpExited) || (!isUser && isUserExited);

    if (hasExited || otherExited) {
      debugPrint('⚠ 채팅이 종료된 상태로 메시지 전송 불가');
      return;
    }

    if (roomId == null) {
      debugPrint('⚠ roomId가 null입니다.');
      return;
    }

    String msg = _controller.text.trim();
    if (msg.isEmpty) {
      debugPrint('⚠ message가 비어있습니다.');
      return;
    }

    debugPrint('📤 [ChatDetail] 메시지 전송 시작: $msg');
    debugPrint('📤 [ChatDetail] roomId: $roomId');
    debugPrint('📤 [ChatDetail] sender_type: ${widget.currentUserType}');
    debugPrint('📤 [ChatDetail] socket 상태: ${socket?.connected}');

    // ✅ WebSocket 연결 상태 확인 및 재연결
    if (socket == null || !socket!.connected) {
      debugPrint('🔄 [ChatDetail] WebSocket 연결되지 않음 - 재연결 시도');
      connectSocket();
      
      // 재연결 대기 (최대 5초)
      for (int i = 0; i < 10; i++) {
        await Future.delayed(const Duration(milliseconds: 500));
        debugPrint('🔄 [ChatDetail] 연결 대기 중... (${i + 1}/10) - socket: ${socket?.connected}');
        
        if (socket != null && socket!.connected) {
          debugPrint('✅ [ChatDetail] WebSocket 재연결 성공');
          break;
        }
      }
      
      if (socket == null || !socket!.connected) {
        debugPrint('❌ [ChatDetail] WebSocket 재연결 실패 - 메시지 전송 불가');
        return;
      }
    }

    // ✅ 낙관적 업데이트: 메시지를 즉시 UI에 표시
    final tempMessage = {
      'id': 'temp', // 임시 ID
      'room_id': roomId,
      'sender_type': widget.currentUserType,
      'message': msg,
      'read': 0,
      'created_at': DateTime.now().toIso8601String(), // 로컬 시간 사용
    };

    setState(() {
      messages.add(tempMessage);
    });
    _controller.clear();
    _scrollToBottom();

    // ✅ 서버로 메시지 전송
    final data = {
      'roomId': roomId,
      'sender_type': widget.currentUserType,
      'message': msg,
    };

    debugPrint('📤 [ChatDetail] WebSocket emit 시작: $data');
    socket?.emit('sendMessage', data);
    debugPrint('📤 [ChatDetail] WebSocket emit 완료');

    // ✅ 전송 실패 시 임시 메시지 제거 (30초 후)
    Future.delayed(const Duration(seconds: 30), () {
      if (mounted) {
        setState(() {
          messages.removeWhere((m) => m['id'] == 'temp');
        });
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildMessageView() {
    // 입력창 기본 높이 계산 (+ 버튼 + 입력창 + 보내기 버튼 + 패딩)
    final inputAreaHeight = 62.h; // 약 62h (12 + 38 + 12)
    final actionBarHeight = _isActionBarVisible ? 80.h : 0.h; // 액션바 높이
    final totalBottomPadding = inputAreaHeight + actionBarHeight + 20.h; // 여유 공간 추가

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.only(
        left: 16.w,
        right: 16.w,
        top: 12.h,
        bottom: totalBottomPadding,
      ),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        final isMine = message['sender_type'] == widget.currentUserType;

        // 시간 파싱 (UTC를 KST로 변환)
        DateTime kstTime;
        try {
          final rawTime = message['created_at'] ?? '';
          if (rawTime.isEmpty) {
            kstTime = DateTime.now();
          } else {
            // UTC 시간을 파싱하고 KST로 변환
            final utcTime = DateTime.parse(rawTime);
            // UTC를 KST로 변환 (UTC + 9시간)
            kstTime = utcTime.add(const Duration(hours: 9));
          }
        } catch (e) {
          debugPrint('🕐 [시간 파싱 오류] $e');
          kstTime = DateTime.now();
        }

        // 현재 시간과 비교 (로컬 시간 사용)
        final now = DateTime.now();
        final isToday = now.year == kstTime.year &&
            now.month == kstTime.month &&
            now.day == kstTime.day;

        String formattedTime;
        if (isToday) {
          final period = kstTime.hour >= 12 ? '오후' : '오전';
          final hour12 = kstTime.hour % 12 == 0 ? 12 : kstTime.hour % 12;
          final hourStr = hour12.toString().padLeft(2, '0');
          final minuteStr = kstTime.minute.toString().padLeft(2, '0');
          formattedTime = '$period $hourStr:$minuteStr';
        } else {
          final monthStr = kstTime.month.toString().padLeft(2, '0');
          final dayStr = kstTime.day.toString().padLeft(2, '0');
          formattedTime = '$monthStr월 $dayStr일';
        }
        final readStatus = message['read'] == 1 ? '읽음' : '안 읽음';


        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment:
                isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (isMine)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      readStatus,
                      style: TextStyle(
                        color: Color(0xFF9D9D9D),
                        fontSize: 10.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      formattedTime,
                      style: TextStyle(
                        color: Color(0xFF9D9D9D),
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              SizedBox(width: 6.w),
              Container(
                padding: EdgeInsets.all(12.r),
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.7.w),
                decoration: BoxDecoration(
                  color: isMine
                      ? Color.fromARGB(255, 0, 0, 0)
                      : const Color(0xFFF2F2F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  message['message'],
                  style: TextStyle(
                    color: isMine ? Colors.white : Colors.black87,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!isMine) SizedBox(width: 6.w),
              if (!isMine)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const SizedBox(height: 12),
                    Text(
                      formattedTime,
                      style: TextStyle(
                        color: Color(0xFF9D9D9D),
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionIcon(
      {required IconData icon,
      required String label,
      required VoidCallback onTap}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: 4.h),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.all(10.r),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: Icon(icon, color: Color.fromARGB(255, 0, 0, 0), size: 16.sp),
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          label,
          style: TextStyle(
              color: Colors.white, fontSize: 14.sp, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildInputArea() {
    final isUser = widget.currentUserType == 'user';
    final hasExited = (isUser && isUserExited) || (!isUser && isCorpExited);
    final otherExited = (isUser && isCorpExited) || (!isUser && isUserExited);

    // ✅ 내가 퇴장했거나 상대방이 퇴장한 경우 입력 불가
    if (hasExited || otherExited) {
      String message = hasExited
          ? '채팅에서 퇴장하였습니다.\n메시지를 입력할 수 없습니다.'
          : '상대방이 채팅에서 퇴장하였습니다.\n메시지를 입력할 수 없습니다.';

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13.sp),
          ),
        ),
      );
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeInOut,
      alignment: Alignment.bottomCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isActionBarVisible)
            Container(
              color: const Color.fromARGB(234, 47, 32, 67),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  _buildActionIcon(
                    icon: Icons.exit_to_app,
                    label: '퇴장',
                    onTap: handleExit,
                  ),
                  SizedBox(width: 20.w),
                  _buildActionIcon(
                    icon: Icons.save_alt,
                    label: '대화 저장',
                    onTap: _exportChatToTextFile,
                  ),
                ],
              ),
            ),
          GestureDetector(
            onTap: () {
              FocusScope.of(context).requestFocus(_focusNode);
              SystemChannels.textInput.invokeMethod('TextInput.show');
            },
          child: Container(
            color: const Color.fromARGB(255, 0, 0, 0),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isActionBarVisible = !_isActionBarVisible;
                    });
                  },
                  child: Icon(
                    _isActionBarVisible ? Icons.remove : Icons.add,
                    color: Colors.white,
                    size: 28.sp,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Container(
                    height: 38.h,
                    padding: EdgeInsets.symmetric(horizontal: 8.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: TextField(
                      focusNode: _focusNode,
                      controller: _controller,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: const InputDecoration(
                        isCollapsed: false,
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                      ),
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => sendMessage(),
                    )
                  ),
                ),
                SizedBox(width: 10.w),
                TextButton(
                  onPressed: sendMessage,
                  style: TextButton.styleFrom(minimumSize: Size(48.w, 36.h)),
                  child: Text(
                    '보내기',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          )
        ],
      ),
    );
  }

  Future<void> _exportChatToTextFile() async {
    if (messages.isEmpty) return;

    final dir = await getExternalStorageDirectory();
    final now = DateTime.now();
    final formattedDate =
        "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";
    final filePath = '${dir?.path}/chat_$formattedDate.txt';
    final file = File(filePath);

    String finalUserName = userName;
    String finalCorpName = corpName;

    try {
      if (finalUserName.isEmpty) {
        final userRes = await http.get(
            Uri.parse('https://api.itlab.io.kr/users/${widget.userId}'));
        if (userRes.statusCode == 200) {
          final data = json.decode(userRes.body);
          finalUserName = data['name'] ?? '유저';
        }
      }
      if (finalCorpName.isEmpty) {
        final corpRes = await http.get(
            Uri.parse('https://api.itlab.io.kr/company/${widget.corpId}'));
        if (corpRes.statusCode == 200) {
          final data = json.decode(corpRes.body);
          finalCorpName = data['corp_name'] ?? '기업';
        }
      }
    } catch (e) {
      debugPrint('⚠ 이름 조회 중 오류: $e');
    }

    final buffer = StringBuffer();
    for (final msg in messages) {
      final isUserMsg = msg['sender_type'] == 'user';
      final sender =
          isUserMsg ? '[유저명] : $finalUserName' : '[업체명] : $finalCorpName';
      final content = msg['message'];
      final raw = msg['created_at'] ?? '';
      final parsedDate = DateTime.tryParse(raw);
      final createdAt = parsedDate != null
          ? '${parsedDate.year}.${parsedDate.month.toString().padLeft(2, '0')}.${parsedDate.day.toString().padLeft(2, '0')} ${parsedDate.hour.toString().padLeft(2, '0')}:${parsedDate.minute.toString().padLeft(2, '0')}'
          : '';
      buffer.writeln('[$createdAt] $sender\n$content\n');
    }

    await file.writeAsString(buffer.toString());

    if (!mounted) return;
    msgbox(
      context,
      '대화 내용 내보내기',
      '대화 내용이 텍스트 파일로 저장되었습니다!\n\n$filePath',
      true,
      () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Column(
            children: [
              TopNavigationBarNomalForm(
                title: '채팅',
                onBack: () => Navigator.pop(context),
              ),
              if (_notices.isNotEmpty) ...[
                ChatNoticeBanner(
                  notices: List.from(_notices)
                    ..sort((a, b) => a.priority.compareTo(b.priority)),
                ),
              ] else ...[
                // 디버깅용: 공지사항이 없을 때 표시
                Container(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    '🔍 [디버깅] 공지사항 수: ${_notices.length}, roomId: $roomId',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
              Expanded(child: _buildMessageView()),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.of(context).viewInsets.bottom,
            child: _buildInputArea(),
          ),
        ],
      ),
    );
  }


  @override
  void dispose() {
    // ✅ 리소스 정리
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    socket?.dispose();
    super.dispose();
  }
}

class ChatNotice {
  final int id;
  final String message;
  final String backgroundColor;
  final String textColor;
  final int priority;

  ChatNotice({
    required this.id,
    required this.message,
    required this.textColor,
    required this.backgroundColor,
    required this.priority,
  });

  factory ChatNotice.fromJson(Map<String, dynamic> json) {
    return ChatNotice(
      id: json['id'],
      message: json['message'] ?? '',
      backgroundColor: json['background_color'] ?? '#7851A9',
      textColor: json['text_color'] ?? '#FFFFFF',
      priority: json['priority'] ?? 100,
    );
  }
}

class ChatNoticeBanner extends StatefulWidget {
  final List<ChatNotice> notices;
  const ChatNoticeBanner({super.key, required this.notices});

  @override
  State<ChatNoticeBanner> createState() => _ChatNoticeBannerState();
}

class _ChatNoticeBannerState extends State<ChatNoticeBanner> {
  int _index = 0;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    if (widget.notices.isNotEmpty) {
      widget.notices.sort((a, b) => a.priority.compareTo(b.priority));
      _index = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.notices.isEmpty) return const SizedBox.shrink();
    final notice = widget.notices[_index];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: Container(
            constraints: BoxConstraints(
              minHeight: _expanded ? 40 : 28,
            ),
            color: _hexToColor(notice.backgroundColor),
            padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 4.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    notice.message,
                    maxLines: _expanded ? 10 : 1,
                    overflow: _expanded
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _hexToColor(notice.textColor),
                      fontSize: 13.sp,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: _hexToColor(notice.textColor),
                    size: 20.sp,
                  ),
                  padding: const EdgeInsets.all(0),
                  constraints: const BoxConstraints(),
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
              ],
            ),
          ),
        ),
        if (widget.notices.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 0),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 8.w),
              decoration: BoxDecoration(
                color: const Color.fromARGB(55, 0, 0, 0),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                    widget.notices.length,
                    (i) => Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2.w),
                          child: GestureDetector(
                            onTap: () => setState(() => _index = i),
                            child: Text(
                              i == _index ? '●' : '○',
                              style: TextStyle(
                                fontSize: 15.sp,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        )),
              ),
            ),
          ),
      ],
    );
  }

  Color _hexToColor(String hex) {
    if (!hex.startsWith('#')) hex = '#$hex';
    return Color(int.parse(hex.replaceAll('#', '0xFF')));
  }
}
