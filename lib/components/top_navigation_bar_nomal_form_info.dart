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
  final String currentUserType; // 'user' or 'corp'

  const TopNavigationBarNomalFormInfo({
    Key? key,
    required this.title,
    required this.currentUserType, // ✅ 생성자에 추가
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

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userId = prefs.getString('userId') ?? '';
      _corpId = prefs.getString('corpId') ?? '';
    });

    if (widget.currentUserType == 'corp' && _corpId!.isNotEmpty) {
      _checkCorpAlarm(_corpId!);
    } else if (widget.currentUserType == 'user' && _userId!.isNotEmpty) {
      _checkUserAlarm(_userId!);
    }
  }

  Future<void> _checkCorpAlarm(String corpId) async {
    final url =
        Uri.parse("http://15.165.253.125:3000/user_alarm/corp?corp_id=$corpId");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final jsonResult = jsonDecode(response.body);
        final hasAlarm = jsonResult['hasNewAlarm'] == true;
        final List<dynamic> favList = jsonResult['favorites'] ?? [];
        setState(() {
          _hasNewAlarm = hasAlarm;
        });
      }
    } catch (e) {
      print("[corp alarm] error: $e");
    }
  }

  Future<void> _checkUserAlarm(String userId) async {
    final url =
        Uri.parse("http://15.165.253.125:3000/corp_alarm/user?user_id=$userId");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final jsonResult = jsonDecode(response.body);
        final hasAlarm = jsonResult['hasNewAlarm'] == true;
        final List<dynamic> corpList = jsonResult['favorites'] ?? [];
        setState(() {
          _hasNewAlarm = hasAlarm;
        });
      }
    } catch (e) {
      print("[user alarm] error: $e");
    }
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
                        const Icon(Icons.notifications,
                            color: Color(0xFF7851A9)),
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
                    icon: const Icon(Icons.store,
                        color: Color(0xFF7851A9)), // 🛍 상점 아이콘
                    onPressed: () {
                      // 기업 vs 유저 두 경로로 라우팅 분기
                      final isCorp =
                          widget.currentUserType == 'corp'; // ← 조건 문자열 확인

                      Navigator.pushNamed(
                        context,
                        isCorp ? '/SubscriptionPage' : '/SubscriptionPageUser',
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
        const SizedBox(height: 5),
        Container(
          height: 1,
          color: const Color(0xFF7851A9),
        ),
      ],
    );
  }
}
