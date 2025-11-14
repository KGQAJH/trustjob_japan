import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/function/back_act_btn.dart';
import 'package:trustjob/info_page_user.dart';
import 'package:trustjob/info_page_corp.dart';
import 'package:trustjob/match_card_corp.dart';
import 'package:trustjob/match_card_user.dart';
import 'package:trustjob/profile_user.dart';
import 'package:trustjob/profile_corp.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:async'; // 상단에 추가

class TopNavigationBarNomalFormInfo extends StatefulWidget {
  final String title;
  final String currentUserType; // 'user' or 'corp'
  final bool isScrolled; // Scroll state for gradient effect
  final VoidCallback? onBack;

  const TopNavigationBarNomalFormInfo({
    Key? key,
    required this.title,
    required this.currentUserType,
    this.isScrolled = false,
    this.onBack,
  }) : super(key: key);

  @override
  State<TopNavigationBarNomalFormInfo> createState() =>
      _TopNavigationBarNomalFormState();
}

class _TopNavigationBarNomalFormState
    extends State<TopNavigationBarNomalFormInfo> {
  String? _userId;
  String? _corpId;
  bool _hasNewAlarm = false;
  Timer? _alarmCheckTimer;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();

    _alarmCheckTimer = Timer.periodic(Duration(seconds: 15), (timer) {
      _checkAlarm();
    });
  }

  @override
  void dispose() {
    _alarmCheckTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userId = prefs.getString('userId') ?? '';
      _corpId = prefs.getString('corpId') ?? '';
    });

    // 기존 개별 함수 대신 통합 함수 호출
    await _checkAlarm();
  }

  Future<void> _checkAlarm() async {
    if (widget.currentUserType == 'corp' && _corpId!.isNotEmpty) {
      await _checkIntegratedAlarm('corp', _corpId!);
    } else if (widget.currentUserType == 'user' && _userId!.isNotEmpty) {
      await _checkIntegratedAlarm('user', _userId!);
    }
  }

  Future<void> _checkIntegratedAlarm(String userType, String userId) async {
    try {
      // 1. 알람 설정 확인
      final settingsParam =
          userType == 'user' ? 'user_id=$userId' : 'corp_id=$userId';
      final settingsUrl =
          Uri.parse("https://api.itlab.io.kr/alarm_settings?$settingsParam");
      final settingsResponse = await http.get(settingsUrl);

      bool notificationEnabled = true;
      bool chatEnabled = true;
      if (settingsResponse.statusCode == 200) {
        final settingsData = jsonDecode(settingsResponse.body);
        if (settingsData['success'] && settingsData['settings'] != null) {
          // ✅ 타입 안전하게 변환
          final notifSetting =
              settingsData['settings']['notification_alarm_enabled'];
          final chatSetting = settingsData['settings']['chat_alarm_enabled'];

          notificationEnabled = notifSetting is bool
              ? notifSetting
              : (notifSetting == 1 || notifSetting == true);
          chatEnabled = chatSetting is bool
              ? chatSetting
              : (chatSetting == 1 || chatSetting == true);
        }
      }

      // 2. 모든 알람이 꺼져있으면 빨간점 숨김
      if (!notificationEnabled && !chatEnabled) {
        setState(() {
          _hasNewAlarm = false;
        });
        return;
      }

      bool hasUnreadNotifications = false;
      bool hasUnreadChats = false;

      // 3. 읽지 않은 알림 수 체크 (알림이 켜져있을 때만)
      if (notificationEnabled) {
        final notifParam =
            userType == 'user' ? 'user_id=$userId' : 'corp_id=$userId';
        final notifUrl =
            Uri.parse("https://api.itlab.io.kr/notifications?$notifParam");
        final notifResponse = await http.get(notifUrl);

        if (notifResponse.statusCode == 200) {
          final notifData = jsonDecode(notifResponse.body);
          if (notifData['success']) {
            final notifications = notifData['notifications'] as List;
            // ✅ is_read 값을 안전하게 비교
            final unreadCount = notifications.where((n) {
              final isRead = n['is_read'];
              return isRead == 0 || isRead == false;
            }).length;

            hasUnreadNotifications = unreadCount > 0;
          }
        }
      }

      // 4. 읽지 않은 채팅 수 체크 (채팅 알람이 켜져있을 때만)
      if (chatEnabled) {
        final chatUrl = userType == 'user'
            ? Uri.parse(
                'https://api.itlab.io.kr/chat_rooms/user?userId=$userId')
            : Uri.parse('https://api.itlab.io.kr/chat_rooms?corpId=$userId');

        final chatResponse = await http.get(chatUrl);
        if (chatResponse.statusCode == 200) {
          final chatData = jsonDecode(chatResponse.body);
          if (chatData['success']) {
            final chatRooms = chatData['chatRooms'] as List;
            final totalUnreadChats =
                chatRooms.fold<int>(0, (int sum, dynamic room) {
              final unreadCount = room['unread_count'];
              // ✅ null 체크와 타입 안전성 보장
              return sum + (unreadCount is int ? unreadCount : 0);
            });
            hasUnreadChats = totalUnreadChats > 0;
          }
        }
      }

      // 5. 알림 또는 채팅에 읽지 않은 것이 있으면 빨간점 표시
      setState(() {
        _hasNewAlarm = hasUnreadNotifications || hasUnreadChats;
      });
    } catch (e) {
      print("[통합 알람 체크] error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Color.fromARGB(77, 234, 179, 73),
            width: 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Color.fromARGB(77, 234, 179, 73),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.only(
                left: 10.w, top: dynamicTopPadding, right: 10.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    if (widget.onBack != null)
                      SizedBox(
                        width: 40.w,
                        child: BackActButton(onPressed: widget.onBack),
                      )
                    else
                      SizedBox(width: 8.w),
                    SizedBox(width: 8.w),
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontFamily: 'NotoSansKR',
                        fontSize: 20.sp,
                        fontWeight: FontWeight.bold,
                        color: Color.fromARGB(255, 234, 179, 73),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: Stack(
                        children: [
                          Icon(Icons.notifications,
                              color: Color(0xFFEAB349)),
                          if (_hasNewAlarm)
                            const Positioned(
                              right: 1,
                              top: 0,
                              child: CircleAvatar(
                                backgroundColor: Colors.red,
                                radius: 3,
                              ),
                            )
                        ],
                      ),
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          '/communication_main',
                          arguments: {
                            'userId': _userId ?? '',
                            'corpId': _corpId ?? '',
                            'currentUserType': widget.currentUserType,
                          },
                        );
                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.store,
                          color: Color(0xFFEAB349)), // 🛍 상점 아이콘
                      onPressed: () {
                        // 기업 vs 유저 두 경로로 라우팅 분기
                        final isCorp =
                            widget.currentUserType == 'corp'; // ← 조건 문자열 확인

                        Navigator.pushNamed(
                          context,
                          isCorp
                              ? '/SubscriptionPage'
                              : '/SubscriptionPageUser',
                          arguments: {
                            'userId': _userId,
                            'corpId': _corpId,
                            'currentUserType': widget.currentUserType,
                          },
                        );
                      },
                    ),
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}
