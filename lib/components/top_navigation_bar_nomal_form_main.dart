import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/function/back_act_btn.dart';
import 'package:trustjob/maching_card/user/match_card_corp.dart';
import 'package:trustjob/maching_card/corp/match_card_user.dart';
import 'package:trustjob/my_profile/user/profile_user.dart';
import 'package:trustjob/my_profile/corp/profile_corp.dart';
import 'package:trustjob/input_data/user/0_upload_shape.dart'; // ✅ 경력 입력 첫 페이지 (user) - 이미지 등록
import 'package:trustjob/input_data/corp/0_upload_shape.dart'; // ✅ 경력 입력 첫 페이지 (corp) - 이미지 등록
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:async'; // 타이머 추가

class TopNavigationBarNomalFormMain extends StatefulWidget {
  final String title;
  final String currentUserType; // 'user' or 'corp'
  final Function(bool)? onReportModeChanged; // ✅ 신고 모드 콜백 추가
  final VoidCallback? onSettings; // ✅ 설정 버튼 콜백 추가
  final List<Tab>? tabs; // Optional tab list
  final TabController? tabController; // Optional tab controller
  final bool isScrolled; // Scroll state for gradient effect
  final VoidCallback? onBack;

  const TopNavigationBarNomalFormMain({
    Key? key,
    required this.title,
    required this.currentUserType,
    this.onReportModeChanged, // ✅ 신고 모드 콜백
    this.onSettings, // ✅ 설정 버튼 콜백
    this.tabs,
    this.tabController,
    this.isScrolled = false,
    this.onBack,
  }) : super(key: key);

  @override
  State<TopNavigationBarNomalFormMain> createState() =>
      _TopNavigationBarNomalFormState();
}

class _TopNavigationBarNomalFormState
    extends State<TopNavigationBarNomalFormMain> {
  String? _userId;
  String? _corpId;
  bool _hasNewAlarm = false;
  Timer? _alarmCheckTimer; // 주기적 알람 체크

  @override
  void initState() {
    super.initState();
    _loadUserInfo();

    // 주기적으로 알람 체크 (1초마다)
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
    final loadedUserId = prefs.getString('userId') ?? '';
    final loadedCorpId = prefs.getString('corpId') ?? '';
    
    debugPrint('📥 [Main TopNav] _loadUserInfo 호출됨');
    debugPrint('📥 [Main TopNav] loaded userId: $loadedUserId');
    debugPrint('📥 [Main TopNav] loaded corpId: $loadedCorpId');
    debugPrint('📥 [Main TopNav] currentUserType: ${widget.currentUserType}');
    
    if (mounted) {
      setState(() {
        _userId = loadedUserId;
        _corpId = loadedCorpId;
      });
      debugPrint('📥 [Main TopNav] setState 완료 - _userId: $_userId, _corpId: $_corpId');
    }

    // 초기 알람 체크
    await _checkAlarm();
  }

  Future<void> _checkAlarm() async {
    if (widget.currentUserType == 'corp' && _corpId != null && _corpId!.isNotEmpty) {
      await _checkIntegratedAlarm('corp', _corpId!);
    } else if (widget.currentUserType == 'user' && _userId != null && _userId!.isNotEmpty) {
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
        if (mounted) {
          setState(() {
            _hasNewAlarm = false;
          });
        }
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
              return sum + (unreadCount is int ? unreadCount : 0);
            });
            hasUnreadChats = totalUnreadChats > 0;
          }
        }
      }

      // 5. 알림 또는 채팅에 읽지 않은 것이 있으면 빨간점 표시
      if (mounted) {
        setState(() {
          _hasNewAlarm = hasUnreadNotifications || hasUnreadChats;
        });
      }
    } catch (e) {
      print("[Main 통합 알람 체크] error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;

    debugPrint('🏗️ [Main TopNav] build 호출됨 - currentUserType: ${widget.currentUserType}, _userId: $_userId, _corpId: $_corpId');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.only(
                left: 10.w, top: dynamicTopPadding, right: 10.w, bottom: 0),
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
                        fontSize: 23.sp,
                        fontWeight: FontWeight.bold,
                        color: Color.fromARGB(255, 234, 179, 73),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    // ✅ 임시 버튼 추가 (알림 아이콘 왼쪽)
                    TextButton(
                      onPressed: () {
                        debugPrint('🔵 [Main 임시 버튼] 클릭됨!');
                        debugPrint('🔵 [Main 임시 버튼] currentUserType: ${widget.currentUserType}');
                        debugPrint('🔵 [Main 임시 버튼] _userId: $_userId');
                        debugPrint('🔵 [Main 임시 버튼] _corpId: $_corpId');
                        
                        // user면 user 경력 입력 첫 페이지(0번)로, corp면 corp 경력 입력 첫 페이지(0번)로 이동
                        if (widget.currentUserType == 'user' && _userId != null && _userId!.isNotEmpty) {
                          debugPrint('🔵 [Main 임시 버튼] UserCareerImage로 이동: userId=$_userId');
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => UserCareerImage(userId: _userId!),
                            ),
                          );
                        } else if (widget.currentUserType == 'corp' && _corpId != null && _corpId!.isNotEmpty) {
                          debugPrint('🔵 [Main 임시 버튼] CorpCareerImage로 이동: corpId=$_corpId');
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CorpCareerImage(corpId: _corpId!),
                            ),
                          );
                        } else {
                          debugPrint('⚠️ [Main 임시 버튼] 조건 불만족 - currentUserType: ${widget.currentUserType}, userId: $_userId, corpId: $_corpId');
                        }
                      },
                      child: Text(
                        '임시',
                        style: TextStyle(
                          fontFamily: 'NotoSansKR',
                          fontSize: 14.sp,
                          color: Color(0xFFEAB349),
                        ),
                      ),
                    ),
                    SizedBox(width: 4.w),
                    IconButton(
                      icon: Stack(
                        children: [
                          Icon(Icons.notifications,
                              color: Color(0xFFEAB349)),
                          if (_hasNewAlarm)
                            Positioned(
                              right: 1.w,
                              top: 0.h,
                              child: CircleAvatar(
                                backgroundColor: Colors.red,
                                radius: 3.r,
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
                    if (widget.onReportModeChanged != null)
                      IconButton(
                        icon: const Icon(Icons.report_outlined,
                            color: Colors.red),
                        onPressed: () {
                          // 신고 모드 활성화
                          widget.onReportModeChanged?.call(true);
                        },
                      ),
                    if (widget.onSettings != null)
                      IconButton(
                        icon: Icon(Icons.settings,
                            color: Color(0xFFEAB349)),
                        onPressed: widget.onSettings,
                      ),
                  ],
                )
              ],
            ),
          ),
          if (widget.tabs != null && widget.tabController != null)
            Container(
              height: 30.h,
              color: Colors.white,
              margin: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              child: TabBar(
                controller: widget.tabController,
                labelColor: Color.fromARGB(255, 234, 179, 73),
                unselectedLabelColor: Colors.grey,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  fontSize: 15.sp,
                  height: 1.0,
                ),
                unselectedLabelStyle: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  fontSize: 15.sp,
                  height: 1.0,
                ),
                indicator: const BoxDecoration(),
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.label,
                padding: EdgeInsets.zero,
                labelPadding:
                    EdgeInsets.symmetric(horizontal: 16.w, vertical: 0),
                tabs: widget.tabs!,
              ),
            ),
        ],
      ),
    );
  }
}
