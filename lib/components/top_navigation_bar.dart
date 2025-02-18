import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../function/login_act_btn.dart'; // LoginButton import
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/info_page_user.dart';
import 'package:trustjob/info_page_corp.dart';

class TopNavigationBar extends StatefulWidget {
  const TopNavigationBar({super.key});

  @override
  _TopNavigationBarState createState() => _TopNavigationBarState();
}

class _TopNavigationBarState extends State<TopNavigationBar> {
  String _currentLocation = "로딩 중...";
  String _loginText = "로그인";
  String? _userId; // 일반 회원 ID
  String? _corpId; // 법인 회원 ID

  @override
  void initState() {
    super.initState();
    _fetchLocation();
    _checkLoginStatus();
  }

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
    String? storedUserId = prefs.getString('userId');
    String? storedCorpId = prefs.getString('corpId');

    setState(() {
      _userId = storedUserId;
      _corpId = storedCorpId; // 📌 corpId도 저장

      // 둘 중 하나라도 값이 있으면 "로그아웃"
      _loginText = ((storedUserId != null && storedUserId.isNotEmpty) ||
              (storedCorpId != null && storedCorpId.isNotEmpty))
          ? "로그아웃"
          : "로그인";
    });
  }

  /// 로그아웃
  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');
    await prefs.remove('corpId');

    setState(() {
      _loginText = "로그인";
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
      flexibleSpace: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: 105,
        child: Stack(
          children: [
            // 로그인 버튼 및 메뉴 아이콘
            Positioned(
              right: 16,
              top: 13,
              child: Row(
                children: [
                  TextButton(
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
                  const SizedBox(width: 15),
                  GestureDetector(
                    onTap: () {
                      // corpId가 있으면 InfoPageCorp로, 아니면 userId 체크
                      if (_corpId != null && _corpId!.isNotEmpty) {
                        // 법인 회원용 페이지로 이동
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                InfoPageCorp(corpId: _corpId!),
                          ),
                        );
                      } else if (_userId != null && _userId!.isNotEmpty) {
                        // 일반 회원용 페이지로 이동
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                InfoPageUser(userId: _userId!),
                          ),
                        );
                      } else {
                        // 로그인 안 된 경우
                        Navigator.pushReplacementNamed(context, "/login");
                      }
                    },
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: SvgPicture.asset('assets/icon_img/btn_menu.svg'),
                    ),
                  )
                ],
              ),
            ),
            // 로고
            Positioned(
              left: 10,
              top: 6,
              child: SizedBox(
                width: 200,
                height: 38,
                child: SvgPicture.asset('assets/icon_img/logo.svg'),
              ),
            ),
            // 현재 위치 표시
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
            // 검색창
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
                      padding: const EdgeInsets.only(right: 5.0),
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
            // 하단 경계선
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
}
