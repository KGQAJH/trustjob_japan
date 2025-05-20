import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '/components/top_navigation_bar_nomal_form.dart';
import 'noti_page.dart' hide FixedBar;
import 'letterbox_main_page.dart';
import 'package:http/http.dart' as http;
import 'popup/msgbox.dart';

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

class _ChatDetailPageState extends State<ChatDetailPage> {
  int? roomId;
  List<dynamic> messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  late IO.Socket socket;

  String _selectedTab = '채팅';

  bool get isUser => widget.userId.isNotEmpty;

  @override
  void initState() {
    super.initState();
    fetchRoomIdAndMessages();
  }

  Future<void> fetchRoomIdAndMessages() async {
    final response = await http.get(Uri.parse(
        'http://43.203.226.194:3000/chat_rooms?corpId=${widget.corpId}'));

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
        });

        await fetchMessages(); // ✅ 과거 메시지 먼저 불러오기
        await markMessagesAsRead(); // ✅ 읽음 처리
        connectSocket();       // ✅ 그 후 socket 연결
      }
    }
  }

  Future<void> markMessagesAsRead() async {
    if (roomId == null) return;

    final response = await http.patch(
      Uri.parse('http://43.203.226.194:3000/chat/chat_messages/mark_read'),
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
      'http://43.203.226.194:3000/chat/chat_messages?roomId=$roomId'));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        messages = data;
      });
      _scrollToBottom();
    }
  }



  void connectSocket() {
    socket = IO.io('http://43.203.226.194:3000', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
    });

    socket.connect();

    socket.onConnect((_) {
      debugPrint('🟢 WebSocket 연결됨');
      socket.emit('joinRoom', {'roomId': roomId});
    });

    socket.on('receiveMessage', (data) {
      debugPrint('📥 수신된 메시지: $data');
      setState(() {
        messages.add(data);
      });
      _scrollToBottom();
    });

    socket.onDisconnect((_) => debugPrint('🔴 WebSocket 연결 해제됨'));
  }

  void sendMessage() {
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

    socket.emit('sendMessage', data);
    setState(() {
    });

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

  Widget _buildTabItem(String label, String selectedTab, VoidCallback onTap) {
    final isSelected = selectedTab == label;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          children: [
            Center(
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF7851A9) : const Color(0xFF9D9D9D),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (isSelected)
              const Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Divider(
                  color: Color(0xFF7851A9),
                  thickness: 2,
                  height: 0,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          _buildTabItem('알림', _selectedTab, () {
            setState(() => _selectedTab = '알림');
            Navigator.of(context)
                .push(_createSlideRoute(const ChatAlarmRedirectPage()))
                .then((_) {
              if (mounted) setState(() => _selectedTab = '채팅');
            });
          }),
          _buildTabItem('채팅', _selectedTab, () {
            setState(() => _selectedTab = '채팅');
          }),
          _buildTabItem('쪽지함', _selectedTab, () {
            setState(() => _selectedTab = '쪽지함');
            msgbox(
              context,
              '개발자 밤새 일하는 중.. 😥',
              '열심히 만들고 있으니 기다려주세요! 🛠',
              true,
              () {
                setState(() => _selectedTab = '채팅'); // 닫고 채팅탭으로 복귀
              },
            );
          }),
        ],
      ),
    );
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
        DateTime utcTime = DateTime.tryParse(message['created_at'] ?? '') ?? DateTime.now().toUtc();
        DateTime kstTime = utcTime.add(const Duration(hours: 9));

        final now = DateTime.now();
        final isToday = now.year == kstTime.year && now.month == kstTime.month && now.day == kstTime.day;

        String formattedTime;
        if (isToday) {
          final hour = kstTime.hour > 12 ? '오후 ${kstTime.hour - 12}' : '오전 ${kstTime.hour}';
          formattedTime = '${hour}:${kstTime.minute.toString().padLeft(2, '0')}';
        } else {
          final hour = kstTime.hour > 12 ? '오후 ${kstTime.hour - 12}' : '오전 ${kstTime.hour}';
          formattedTime = '${kstTime.month}월 ${kstTime.day}일 ${hour}:${kstTime.minute.toString().padLeft(2, '0')}';
        }

        final readStatus = message['read'] == 1 ? '읽음' : '안읽음';

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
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
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
                decoration: BoxDecoration(
                  color: isMine ? const Color(0xFF7851A9) : const Color(0xFFF2F2F2),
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






  Widget _buildInputBar() {
    return Container(
      color: const Color(0xFF2F2043),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 36,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                focusNode: _focusNode,
                controller: _controller,
                onTap: () => debugPrint("✅ TextField tapped"),
                decoration: const InputDecoration(
                  isCollapsed: true,
                  contentPadding: EdgeInsets.only(bottom: 10),
                  border: InputBorder.none,
                ),
                style: const TextStyle(fontSize: 14),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 10),
          TextButton(
            onPressed: sendMessage,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 36),
              padding: EdgeInsets.zero,
            ),
            child: const Text(
              '보내기',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 5),
        ],
      ),
    );
  }

  Route _createSlideRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.ease;
        final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        final offsetAnimation = animation.drive(tween);
        return SlideTransition(position: offsetAnimation, child: child);
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            children: [
              const FixedBar(),
              TopNavigationBarNomalForm(
                title: '잡 챗',
                onBack: () => Navigator.pop(context),
              ),
              _buildTabBar(),
              const SizedBox(height: 10),
              Expanded(child: _buildMessageView()),
              Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: _buildInputBar(),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    socket.dispose();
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
