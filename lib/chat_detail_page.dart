import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '/components/top_navigation_bar_nomal_form.dart';
import 'noti_page.dart' hide FixedBar;
import 'letterbox_main_page.dart';
import 'package:http/http.dart' as http;
import 'popup/msgbox.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'communication_tab_page.dart';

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
    with TickerProviderStateMixin {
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
  bool hasExited = false; // 상태 변수 추가
  String userName = '';
  String corpName = '';

  @override
  void initState() {
    super.initState();
    fetchRoomIdAndMessages();
  }

  Future<void> fetchRoomIdAndMessages() async {
    final response = await http.get(Uri.parse(
        'http://15.165.253.125:3000/chat_rooms?corpId=${widget.corpId}'));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final rooms = data['chatRooms'];
      final targetRoom = rooms.firstWhere(
        (room) => room['user_id'].toString() == widget.userId,
        orElse: () => null,
      );

      if (targetRoom != null) {
        setState(() {
          roomId = targetRoom['id'];
          final exitType = targetRoom['first_exit_type'];
          isUserExited = exitType == 'user';
          isCorpExited = exitType == 'corp';

          userName = targetRoom['user_name'] ?? '유저';
          corpName = targetRoom['corp_name'] ?? '기업';
        });

        await fetchNotices();
        await fetchMessages();
        await markMessagesAsRead();
        connectSocket();

        debugPrint('roomId: $roomId');
        debugPrint('targetType: ${widget.currentUserType}');
      }
    }
  }

  Future<void> fetchNotices() async {
    if (roomId == null) {
      debugPrint('❌ roomId 없음 - 공지 조회 생략');
      return;
    }

    final response = await http.get(Uri.parse(
      'http://15.165.253.125:3000/chat_notices/list?roomId=$roomId&targetType=${widget.currentUserType}',
    ));

    if (response.statusCode == 200) {
      final body = json.decode(response.body);
      final raw = body['data'];

      // ✅ Map<String, dynamic>일 경우 대비해서 List로 변환
      final List list = raw is List ? raw : raw.values.toList();

      debugPrint('✅ 공지 개수: ${list.length}');
      for (final item in list) {
        debugPrint('📢 공지 내용 확인: ${item['message']} / 색상: ${item['color']}');
      }

      // ✅ 정렬 포함해서 상태 갱신
      setState(() {
        _notices = list.map((e) => ChatNotice.fromJson(e)).toList()
          ..sort((a, b) => a.priority.compareTo(b.priority));
      });
    } else {
      debugPrint('❌ 공지 조회 실패');
    }
  }

  Future<void> markMessagesAsRead() async {
    if (roomId == null) return;

    final response = await http.patch(
      Uri.parse('http://15.165.253.125:3000/chat/chat_messages/mark_read'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'roomId': roomId,
        'readerType': widget.currentUserType, // 'user' or 'corp'
      }),
    );

    if (response.statusCode == 200) {
      debugPrint('✅ 메시지 읽음 처리 완료');
    } else {
      debugPrint('❌ 메시지 읽음 처리 실패: ${response.body}');
    }
  }

  Future<void> fetchMessages() async {
    if (roomId == null) return;

    final response = await http.get(Uri.parse(
        'http://15.165.253.125:3000/chat/chat_messages?roomId=$roomId'));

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
          Uri.parse('http://15.165.253.125:3000/chat_rooms/leave'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'roomId': roomId,
            'userType': widget.currentUserType,
            'userId': widget.userId,
            'corpId': widget.corpId,
          }),
        );

        if (res.statusCode == 200) {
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
                    fromChatExit: true, // ✅ 이 플래그가 핵심
                  ),
                ),
                (route) => false, // 이전 스택 제거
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
      onNoPressed: () {
        // 사용자가 아니오 선택 시 아무 작업 안함
      },
    );
  }

  void connectSocket() {
    socket = IO.io('http://15.165.253.125:3000', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
    });

    socket?.connect();

    socket?.onConnect((_) {
      debugPrint('🟢 WebSocket 연결됨');
      socket?.emit('joinRoom', {
        'roomId': roomId,
        'userType': widget.currentUserType,
        'userId':
            widget.currentUserType == 'user' ? widget.userId : widget.corpId,
      });
    });

    socket?.on('receiveMessage', (data) {
      debugPrint('📥 수신된 메시지: $data');
      setState(() {
        messages.add(data);
      });
      _scrollToBottom();
    });

    socket?.onDisconnect((_) => debugPrint('🔴 WebSocket 연결 해제됨'));
  }

  void sendMessage() {
    final isUser = widget.currentUserType == 'user';
    final hasExited = (isUser && isUserExited) || (!isUser && isCorpExited);

    if (hasExited) {
      debugPrint('❌ 퇴장한 유저는 메시지 전송 불가');
      return;
    }

    debugPrint('📨 sendMessage() 실행됨');
    if (roomId == null) {
      debugPrint('❌ roomId가 null입니다.');
      return;
    }

    String msg = _controller.text.trim();
    if (msg.isEmpty) {
      debugPrint('❌ message가 비어있습니다.');
      return;
    }

    final data = {
      'roomId': roomId,
      'sender_type': widget.currentUserType, // 정확하게 현재 로그인한 사용자 타입으로 고정
      'message': msg,
    };

    socket?.emit('sendMessage', data);
    setState(() {});

    _controller.clear();
    _scrollToBottom();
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
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        final isMine = message['sender_type'] == widget.currentUserType;

        // ✅ created_at → KST 보정
        DateTime utcTime = DateTime.tryParse(message['created_at'] ?? '') ??
            DateTime.now().toUtc();
        DateTime kstTime = utcTime.add(const Duration(hours: 9));

        final now = DateTime.now();
        final isToday = now.year == kstTime.year &&
            now.month == kstTime.month &&
            now.day == kstTime.day;

        String formattedTime;
        if (isToday) {
          final hour = kstTime.hour > 12
              ? '오후 ${kstTime.hour - 12}'
              : '오전 ${kstTime.hour}';
          formattedTime =
              '${hour}:${kstTime.minute.toString().padLeft(2, '0')}';
        } else {
          final hour = kstTime.hour > 12
              ? '오후 ${kstTime.hour - 12}'
              : '오전 ${kstTime.hour}';
          formattedTime =
              '${kstTime.month}월 ${kstTime.day}일 ${hour}:${kstTime.minute.toString().padLeft(2, '0')}';
        }

        final readStatus = message['read'] == 1 ? '읽음' : '안읽음';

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
                      style: const TextStyle(
                        color: Color(0xFF9D9D9D),
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formattedTime,
                      style: const TextStyle(
                        color: Color(0xFF9D9D9D),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.all(12),
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.7),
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
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!isMine) const SizedBox(width: 6),
              if (!isMine)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const SizedBox(height: 12), // 상대방은 읽음 없음
                    Text(
                      formattedTime,
                      style: const TextStyle(
                        color: Color(0xFF9D9D9D),
                        fontSize: 11,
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
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: Icon(icon, color: Color.fromARGB(255, 0, 0, 0), size: 16),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
              color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildInputArea() {
    final isUser = widget.currentUserType == 'user';
    final hasExited = (isUser && isUserExited) || (!isUser && isCorpExited);

    if (hasExited) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            '채팅이 종료된 방입니다.\n메시지를 입력할 수 없습니다.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ),
      );
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: Alignment.bottomCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Action bar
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
                  const SizedBox(width: 20),
                  _buildActionIcon(
                    icon: Icons.save_alt,
                    label: '대화 저장',
                    onTap: _exportChatToTextFile,
                  ),
                ],
              ),
            ),

          // Input bar
          Container(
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
                    size: 28,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TextField(
                      focusNode: _focusNode,
                      controller: _controller,
                      decoration: const InputDecoration(
                        isCollapsed: false,
                        contentPadding:
                            EdgeInsets.symmetric(vertical: 14), // ✅ 세로 중앙 패딩
                        border: InputBorder.none,
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.black, // ✅ 글자색 검정으로 지정
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => sendMessage(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: sendMessage,
                  style: TextButton.styleFrom(minimumSize: const Size(48, 36)),
                  child: const Text(
                    '보내기',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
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

    // ✅ 백업으로 다시 API 조회
    String finalUserName = userName;
    String finalCorpName = corpName;

    try {
      if (finalUserName.isEmpty) {
        final userRes = await http.get(
            Uri.parse('http://15.165.253.125:3000/users/${widget.userId}'));
        if (userRes.statusCode == 200) {
          final data = json.decode(userRes.body);
          finalUserName = data['name'] ?? '유저';
        }
      }
      if (finalCorpName.isEmpty) {
        final corpRes = await http.get(
            Uri.parse('http://15.165.253.125:3000/company/${widget.corpId}'));
        if (corpRes.statusCode == 200) {
          final data = json.decode(corpRes.body);
          finalCorpName = data['corp_name'] ?? '기업';
        }
      }
    } catch (e) {
      debugPrint('❌ 이름 조회 중 오류: $e');
    }

    final buffer = StringBuffer();
    for (final msg in messages) {
      final isUserMsg = msg['sender_type'] == 'user';
      final sender =
          isUserMsg ? '[유저명] : $finalUserName' : '[업체명] : $finalCorpName';
      final content = msg['message'];
      final raw = msg['created_at'] ?? '';
      final parsedDate = DateTime.tryParse(raw)?.add(const Duration(hours: 9));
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
    const double fixedBarHeight = 58;
    const double topBarHeight = kToolbarHeight; // 56
    const double bannerTopOffset = fixedBarHeight + topBarHeight; // 86

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Column(
            children: [
              const FixedBar(),
              TopNavigationBarNomalForm(
                title: '잡 챗',
                onBack: () => Navigator.pop(context),
              ),
              const SizedBox(height: 50),
              Expanded(child: _buildMessageView()),
              Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: _buildInputArea(),
              ),
            ],
          ),

          // ✅ 공지 배너를 정확히 NavigationBar 아래로 띄우고 투명도 유지
          if (_notices.isNotEmpty)
            Positioned(
              top: bannerTopOffset,
              left: 0,
              right: 0,
              child: ChatNoticeBanner(
                notices: List.from(_notices)
                  ..sort((a, b) => a.priority.compareTo(b.priority)),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    socket?.dispose(); // null 여부 체크 후 해제
    super.dispose();
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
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
    debugPrint('📢 fromJson: ${json['message']}');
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
      // 우선순위 오름차순 정렬 기준: 가장 낮은 숫자가 가장 높은 우선순위
      widget.notices.sort((a, b) => a.priority.compareTo(b.priority));
      _index = 0; // 가장 높은 우선순위가 맨 앞에 오도록 설정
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
              minHeight: _expanded ? 40 : 28, // 접힌 상태일 때 높이 최소화
            ),
            color: _hexToColor(notice.backgroundColor),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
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
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: _hexToColor(notice.textColor),
                    size: 20,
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
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              decoration: BoxDecoration(
                color: const Color.fromARGB(55, 0, 0, 0), // ✅ 40% 투명한 검정 배경
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                    widget.notices.length,
                    (i) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: GestureDetector(
                            onTap: () => setState(() => _index = i),
                            child: Text(
                              i == _index ? '●' : '○',
                              style: const TextStyle(
                                fontSize: 15,
                                color: Colors.black, // ✅ 글자색은 불투명 유지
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
