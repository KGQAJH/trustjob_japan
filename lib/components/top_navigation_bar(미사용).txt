import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../function/login_act_btn.dart'; // LoginButton import
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/info_page_user.dart';
import 'package:trustjob/info_page_corp.dart';
import 'package:trustjob/profile_user.dart';
import 'package:trustjob/profile_corp.dart';

class TopNavigationBar extends StatefulWidget {
  // 🔹 userId와 corpId를 모두 받을 수 있도록
  final String? userId;
  final String? corpId;

  const TopNavigationBar({
    Key? key,
    this.userId,
    this.corpId,
  }) : super(key: key);

  @override
  _TopNavigationBarState createState() => _TopNavigationBarState();
}

class _TopNavigationBarState extends State<TopNavigationBar> {
  String _currentLocation = "로딩 중...";
  String _loginText = "로그인";

  String? _userId; // 일반 회원 ID
  String? _corpId; // 법인 회원 ID

  bool _hasNewAlarm = false; // 🔹 새 알람 여부 (기업용)

  List<Map<String, String>> _favoriteUsers = []; // 기업 로그인 시: 유저 목록
  List<Map<String, String>> _favoriteCorps = []; // 유저 로그인 시: 기업 목록

  @override
  void initState() {
    super.initState();
    _fetchLocation();

    // 1) 위젯 파라미터 우선 적용
    _userId = widget.userId;
    _corpId = widget.corpId;

    // 2) 로그인 상태 확인
    _checkLoginStatus();
  }

  /// 위치 정보 가져오기
  Future<void> _fetchLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _currentLocation = "위치 서비스 비활성화";
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _currentLocation = "위치 권한 거부됨";
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _currentLocation = "위치 권한 영구적으로 거부됨";
        });
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      print("위치 가져오기 성공: ${position.latitude}, ${position.longitude}");

      final response = await http.post(
        Uri.parse('http://43.203.226.194:3000/location'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "latitude": position.latitude,
          "longitude": position.longitude,
        }),
      );

      print("서버 응답 코드: ${response.statusCode}");
      print("서버 응답 본문: ${response.body}");

      if (response.statusCode == 200) {
        final location = jsonDecode(response.body)["location"];
        setState(() {
          _currentLocation = location ?? "위치 정보 없음";
        });
      } else {
        setState(() {
          _currentLocation = "위치 정보를 가져올 수 없음";
        });
      }
    } catch (e) {
      print("위치 정보 가져오기 오류: $e");
      setState(() {
        _currentLocation = "오류 발생: $e";
      });
    }
  }

  /// 로그인 상태 확인
  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final storedUserId = prefs.getString('userId');
    final storedCorpId = prefs.getString('corpId');

    // 만약 _userId가 null/빈문자열이면, SharedPreferences값 사용
    if ((_userId == null || _userId!.isEmpty) &&
        (storedUserId != null && storedUserId.isNotEmpty)) {
      _userId = storedUserId;
    }
    // 만약 _corpId가 null/빈문자열이면, SharedPreferences값 사용
    if ((_corpId == null || _corpId!.isEmpty) &&
        (storedCorpId != null && storedCorpId.isNotEmpty)) {
      _corpId = storedCorpId;
    }

    setState(() {
      // 로그인 텍스트
      _loginText = ((_userId != null && _userId!.isNotEmpty) ||
              (_corpId != null && _corpId!.isNotEmpty))
          ? "로그아웃"
          : "로그인";
    });

    // 기업 로그인 → 기업 알람 조회
    if (_corpId != null && _corpId!.isNotEmpty) {
      _checkCorpAlarm(_corpId!);
    }
    // 유저 로그인 → 유저 알람 조회
    else if (_userId != null && _userId!.isNotEmpty) {
      _checkUserAlarm(_userId!);
    }
    // 그 외: 미로그인
  }

  // 기업 > 유저 알람
  Future<void> _checkCorpAlarm(String corpId) async {
    final url =
        Uri.parse("http://43.203.226.194:3000/user_alarm/corp?corp_id=$corpId");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final jsonResult = jsonDecode(response.body);
        final bool hasAlarm = jsonResult['hasNewAlarm'] == true;
        final List<dynamic> favList = jsonResult['favorites'] ?? [];

        final List<Map<String, String>> userList = favList.map((fav) {
          return {
            "userId": fav['user_id'].toString(),
            "name": fav['name']?.toString() ?? "이름없음",
          };
        }).toList();

        setState(() {
          _hasNewAlarm = hasAlarm;
          _favoriteUsers = userList;
        });
      } else {
        print("[_checkCorpAlarm] 실패: ${response.statusCode}");
      }
    } catch (e) {
      print("[_checkCorpAlarm] 예외: $e");
    }
  }

  // 유저 > 기업 알람
  Future<void> _checkUserAlarm(String userId) async {
    final url =
        Uri.parse("http://43.203.226.194:3000/corp_alarm/user?user_id=$userId");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final bool hasAlarm = data['hasNewAlarm'] == true;
        final List<dynamic> corpList = data['favorites'] ?? [];

        final List<Map<String, String>> corpMaps = corpList.map((corp) {
          return {
            "corpId": corp['corp_id'].toString(),
            "corpName": corp['corpName']?.toString() ?? "기업명없음",
          };
        }).toList();

        setState(() {
          _hasNewAlarm = hasAlarm;
          _favoriteCorps = corpMaps;
        });
      } else {
        print("[_checkUserAlarm] 실패: ${response.statusCode}");
      }
    } catch (e) {
      print("[_checkUserAlarm] 예외: $e");
    }
  }

  /// 로그아웃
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

    Navigator.pushReplacementNamed(context, "/home_belogin");
  }

  // 글자 수 제한
  String _truncateText(String text, int maxLength) {
    if (text.length > maxLength) {
      return "${text.substring(0, maxLength)}...";
    }
    return text;
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      // 높이 105 정도, 위치 요소 배치
      flexibleSpace: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: 105,
        child: Stack(
          children: [
            // (1) 로고 (왼쪽)
            Positioned(
              left: 10,
              top: 6,
              child: SizedBox(
                width: 200,
                height: 38,
                child: SvgPicture.asset('assets/icon_img/logo.svg'),
              ),
            ),
            // (2) 알람 버튼 (로고 오른쪽)
            Positioned(
              left: 220, // 로고 width=200 + 약간의 여백
              top: 13,
              child: GestureDetector(
                onTap: () {
                  // 알람 버튼 클릭
                  if (_corpId != null && _corpId!.isNotEmpty) {
                    // 기업 로그인
                    _showAlarmDialog(context);
                  } else if (_userId != null && _userId!.isNotEmpty) {
                    // 유저 로그인
                    _showAlarmDialog(context);
                  } else {
                    // 미로그인
                    print("알람은 로그인 후 사용 가능합니다.");
                  }
                },
                child: Stack(
                  children: [
                    const Icon(Icons.notifications,
                        size: 30, color: Colors.black),
                    // 🔹 지원자가 있으면 빨간 점
                    if (_hasNewAlarm)
                      Positioned(
                        right: 0,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // (3) 로그인 버튼
            Positioned(
              right: 60,
              top: 13,
              child: TextButton(
                onPressed: _loginText == "로그아웃"
                    ? _logout
                    : () {
                        Navigator.pushReplacementNamed(context, "/login");
                      },
                child: Text(
                  _loginText,
                  style: const TextStyle(color: Colors.black, fontSize: 16),
                ),
              ),
            ),
            // (4) 메뉴 아이콘 (마이페이지)
            Positioned(
              right: 16,
              top: 13,
              child: GestureDetector(
                onTap: () {
                  if (_corpId != null && _corpId!.isNotEmpty) {
                    // 법인 회원용
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => InfoPageCorp(
                          corpId: _corpId!,
                          userId: '',
                        ),
                      ),
                    );
                  } else if (_userId != null && _userId!.isNotEmpty) {
                    // 일반 회원용
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => InfoPageUser(
                          userId: _userId!,
                          corpId: '',
                        ),
                      ),
                    );
                  } else {
                    // 미로그인
                    Navigator.pushReplacementNamed(context, "/login");
                  }
                },
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: SvgPicture.asset('assets/icon_img/btn_menu.svg'),
                ),
              ),
            ),
            // (5) 위치 표시
            Positioned(
              left: 10,
              top: 55,
              child: Container(
                constraints: const BoxConstraints(minWidth: 98),
                padding: const EdgeInsets.only(
                    top: 8, left: 23, right: 5, bottom: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _truncateText(_currentLocation, 5),
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 13,
                        fontFamily: 'NotoSansKR-Bold',
                        fontWeight: FontWeight.w400,
                        overflow: TextOverflow.ellipsis,
                      ),
                      maxLines: 1,
                    ),
                    const SizedBox(width: 5),
                    Align(
                      alignment: Alignment.center,
                      child: SizedBox(
                        width: 13,
                        height: 8,
                        child: SvgPicture.asset(
                            'assets/icon_img/btn_drop_menu.svg'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // (6) 검색창
            Positioned(
              right: 16,
              top: 55,
              child: Container(
                width: MediaQuery.of(context).size.width * 0.65,
                height: 35,
                decoration: ShapeDecoration(
                  shape: RoundedRectangleBorder(
                    side: const BorderSide(width: 1, color: Color(0xFF7851A9)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(left: 8.0),
                          child: TextField(
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: '찾고 싶은 직종 입력!',
                              hintStyle: TextStyle(
                                color: Color(0xFF9D9D9D),
                                fontSize: 12,
                                fontFamily: 'NotoSansKR-Bold',
                                fontWeight: FontWeight.w700,
                              ),
                              isCollapsed: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 5),
                            ),
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 13,
                              fontFamily: 'NotoSansKR-Regular',
                            ),
                            textAlignVertical: TextAlignVertical.center,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(right: 5.0),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child:
                            SvgPicture.asset('assets/icon_img/btn_search.svg'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // (7) 하단 경계선
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 1,
                color: const Color(0xFF7851A9),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 알람 다이얼로그
  ///  - 기업 로그인: 지원자 목록(userName) 노출
  ///  - 유저 로그인: 찜한 기업 목록(corpName) 노출
  void _showAlarmDialog(BuildContext context) {
    // 1) 기업 로그인
    if (_corpId != null && _corpId!.isNotEmpty) {
      // 기업 알람 (기존 _favoriteUsers 사용)
      if (_favoriteUsers.isEmpty) {
        _showNoAlarmDialog(context, "지원자가 없습니다.");
      } else {
        _showCorpAlarmDialog(context);
      }
    }
    // 2) 유저 로그인
    else if (_userId != null && _userId!.isNotEmpty) {
      // 유저 알람 (예: _favoriteCorps)
      if (_favoriteCorps.isEmpty) {
        _showNoAlarmDialog(context, "찜한 기업이 없습니다.");
      } else {
        _showUserAlarmDialog(context);
      }
    }
    // 3) 미로그인
    else {
      _showNoAlarmDialog(context, "로그인이 필요합니다.");
    }
  }

  /// 기업 알람 다이얼로그
  void _showCorpAlarmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text("알림"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _favoriteUsers.map((userMap) {
                final userId = userMap['userId'];
                final userName = userMap['name'] ?? "이름없음";

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(userName, style: const TextStyle(fontSize: 16)),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                UserProfile(userId: userId ?? ''),
                          ),
                        );
                      },
                      child: const Text("바로가기"),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text("닫기"),
            ),
          ],
        );
      },
    );
  }

  /// 유저 알람 다이얼로그
  void _showUserAlarmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text("알림"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _favoriteCorps.map((corpMap) {
                final corpId = corpMap['corpId'];
                final corpName = corpMap['corpName'] ?? "기업명없음";

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(corpName, style: const TextStyle(fontSize: 16)),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                CorpProfile(corpId: corpId ?? ''),
                          ),
                        );
                      },
                      child: const Text("바로가기"),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text("닫기"),
            ),
          ],
        );
      },
    );
  }

  /// 공통 "알람 없음" or "로그인이 필요합니다" 다이얼로그
  void _showNoAlarmDialog(BuildContext context, String msg) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("알림"),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("확인"),
          ),
        ],
      ),
    );
  }
}
