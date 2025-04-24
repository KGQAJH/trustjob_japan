import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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

class TopNavigationBarNomalFormInfo extends StatefulWidget {
  final String title;

  const TopNavigationBarNomalFormInfo({
    Key? key,
    required this.title,
  }) : super(key: key);

  @override
  State<TopNavigationBarNomalFormInfo> createState() =>
      _TopNavigationBarNomalFormState();
}

class _TopNavigationBarNomalFormState
    extends State<TopNavigationBarNomalFormInfo> {
  String _loginText = "로그인";
  String? _userId;
  String? _corpId;
  bool _hasNewAlarm = false;
  List<Map<String, String>> _favoriteUsers = [];
  List<Map<String, String>> _favoriteCorps = [];

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('userId');
    _corpId = prefs.getString('corpId');

    setState(() {
      _loginText = ((_userId != null && _userId!.isNotEmpty) ||
              (_corpId != null && _corpId!.isNotEmpty))
          ? "로그아웃"
          : "로그인";
    });

    if (_corpId != null && _corpId!.isNotEmpty) {
      _checkCorpAlarm(_corpId!);
    } else if (_userId != null && _userId!.isNotEmpty) {
      _checkUserAlarm(_userId!);
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');
    await prefs.remove('corpId');
    setState(() {
      _loginText = "로그인";
      _userId = null;
      _corpId = null;
      _hasNewAlarm = false;
      _favoriteUsers.clear();
      _favoriteCorps.clear();
    });
    Navigator.pushReplacementNamed(context, "/login");
  }

  Future<void> _checkCorpAlarm(String corpId) async {
    final url =
        Uri.parse("http://43.203.226.194:3000/user_alarm/corp?corp_id=$corpId");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final jsonResult = jsonDecode(response.body);
        final hasAlarm = jsonResult['hasNewAlarm'] == true;
        final List<dynamic> favList = jsonResult['favorites'] ?? [];
        setState(() {
          _hasNewAlarm = hasAlarm;
          _favoriteUsers = favList
              .map((e) => {
                    "userId": e['user_id'].toString(),
                    "name": e['name']?.toString() ?? "이름없음",
                  })
              .toList();
        });
      }
    } catch (e) {
      print("[corp alarm] error: $e");
    }
  }

  Future<void> _checkUserAlarm(String userId) async {
    final url =
        Uri.parse("http://43.203.226.194:3000/corp_alarm/user?user_id=$userId");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final jsonResult = jsonDecode(response.body);
        final hasAlarm = jsonResult['hasNewAlarm'] == true;
        final List<dynamic> corpList = jsonResult['favorites'] ?? [];
        setState(() {
          _hasNewAlarm = hasAlarm;
          _favoriteCorps = corpList
              .map((e) => {
                    "corpId": e['corp_id'].toString(),
                    "corpName": e['corpName']?.toString() ?? "기업명없음",
                  })
              .toList();
        });
      }
    } catch (e) {
      print("[user alarm] error: $e");
    }
  }

  void _showAlarmDialog() {
    if (_corpId != null && _corpId!.isNotEmpty) {
      _showCorpAlarmDialog();
    } else if (_userId != null && _userId!.isNotEmpty) {
      _showUserAlarmDialog();
    } else {
      _showNoAlarmDialog("로그인이 필요합니다.");
    }
  }

  void _showCorpAlarmDialog() {
    if (_favoriteUsers.isEmpty) {
      _showNoAlarmDialog("지원자가 없습니다.");
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("알림"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _favoriteUsers.map((user) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(user['name'] ?? '이름없음'),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MatchUserCardFromCorp(
                          userData: {
                            "userId": user['userId'],
                            "userName": user['name'],
                          },
                          matchScore: {},
                          userId: user['userId']!,
                          corpId: _corpId ?? '', // ✔ 현재 로그인 기업 ID
                          allUsers: [], // 아직 목록이 없으므로 빈 리스트
                          currentIndex: 0,
                          onLike: (bool liked) {}, // 🔹 수정: bool 매개변수 추가
                          summaryText: '',
                          item: {},
                        ),
                      ),
                    );
                  },
                  child: const Text("바로가기"),
                )
              ],
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("닫기"),
          )
        ],
      ),
    );
  }

  void _showUserAlarmDialog() {
    if (_favoriteCorps.isEmpty) {
      _showNoAlarmDialog("찜한 기업이 없습니다.");
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("알림"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _favoriteCorps.map((corp) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(corp['corpName'] ?? '기업명없음'),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MatchUserCardUnified(
                          item: {
                            "corpId": corp['corpId'],
                            "corpName": corp['corpName'],
                          },
                          userId: _userId ?? '', // ✅ 현재 로그인한 유저의 ID
                          allCorps: [],
                          currentIndex: 0,
                        ),
                      ),
                    );
                  },
                  child: const Text("바로가기"),
                )
              ],
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("닫기"),
          )
        ],
      ),
    );
  }

  void _showNoAlarmDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("알림"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("확인"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10, top: 30, right: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const BackActButton(),
                  const SizedBox(width: 4),
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontFamily: 'NotoSans',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF7851A9),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    icon: Stack(
                      children: [
                        const Icon(Icons.notifications, color: Colors.black),
                        if (_hasNewAlarm)
                          const Positioned(
                            right: 0,
                            child: CircleAvatar(
                              backgroundColor: Colors.red,
                              radius: 4,
                            ),
                          )
                      ],
                    ),
                    onPressed: _showAlarmDialog,
                  ),
                  TextButton(
                    onPressed: _loginText == "로그아웃"
                        ? _logout
                        : () {
                            Navigator.pushReplacementNamed(context, "/login");
                          },
                    child: Text(_loginText,
                        style: const TextStyle(color: Colors.black)),
                  ),
                ],
              )
            ],
          ),
        ),
        const SizedBox(height: 5),
        Container(
          height: 1,
          color: const Color(0xFF7851A9),
        ),
      ],
    );
  }
}
