import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../function/login_act_btn.dart'; // LoginButton import

class TopNavigationBar extends StatefulWidget {
  const TopNavigationBar({super.key});

  @override
  _TopNavigationBarState createState() => _TopNavigationBarState();
}

class _TopNavigationBarState extends State<TopNavigationBar> {
  String _currentLocation = "로딩 중...";

  @override
  void initState() {
    super.initState();
    _fetchLocation();
  }

  Future<void> _fetchLocation() async {
    try {
      // 위치 권한 요청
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

      // 위치 데이터 가져오기
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      // Express API 호출
      final response = await http.post(
        Uri.parse('http://127.0.0.1:3000/api/location'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "latitude": position.latitude,
          "longitude": position.longitude,
        }),
      );

      if (response.statusCode == 200) {
        final location = jsonDecode(response.body)["location"];
        setState(() {
          _currentLocation = location;
        });
      } else {
        setState(() {
          _currentLocation = "위치 정보를 가져올 수 없음";
        });
      }
    } catch (e) {
      setState(() {
        _currentLocation = "오류 발생: $e";
      });
    }
  }

  //글자 수 제한
  String _truncateText(String text, int maxLength) {
    if (text.length > maxLength) {
      return "${text.substring(0, maxLength)}..."; // 길이를 초과하면 "..." 추가
    }
    return text; // 길이가 5 이하일 경우 그대로 반환
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      flexibleSpace: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: 105, // 높이를 늘려 검색창 포함
        child: Stack(
          children: [
            // 로그인 버튼 및 메뉴 아이콘
            Positioned(
              right: 16,
              top: 13,
              child: Row(
                children: [
                  const LoginButton(),
                  const SizedBox(width: 15),
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: SvgPicture.asset('assets/icon_img/btn_menu.svg'),
                  ),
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
                width: 98,
                padding: const EdgeInsets.only(
                    top: 8, left: 23, right: 5, bottom: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _truncateText(_currentLocation, 5), // 5글자 제한
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 13,
                        fontFamily: 'NotoSansKR-Bold',
                        fontWeight: FontWeight.w400,
                        overflow: TextOverflow.ellipsis, // "..." 추가
                      ),
                      maxLines: 1, // 한 줄로 제한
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
            // 검색창 추가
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
