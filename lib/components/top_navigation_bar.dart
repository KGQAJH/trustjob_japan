import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../function/login_act_btn.dart'; // LoginButton import

class TopNavigationBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      flexibleSpace: Container(
        width: MediaQuery.of(context).size.width,
        height: 105,
        child: Stack(
          children: [
            Positioned(
              right: 16,
              top: 13,
              child: Row(
                children: [
                  LoginButton(), // 로그인 버튼 컴포넌트로 분리된 위젯 사용
                  SizedBox(width: 15),
                  Container(
                    width: 24,
                    height: 24,
                    child: SvgPicture.asset('assets/icon_img/btn_menu.svg'), // 로그인 우측 아이콘 이미지
                  ),
                ],
              ),
            ),
            Positioned(
              left: 10,
              top: 6,
              child: Container(
                width: 200,
                height: 38,
                child: SvgPicture.asset('assets/icon_img/logo.svg'), // "TRUST JOB" 로고 이미지
              ),
            ),
            Positioned(
              left: 10,
              top: 55,
              child: Container(
                width: 98,
                padding: const EdgeInsets.only(top: 8, left: 23, right: 5, bottom: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '분당구', // DB로 연결해서 가져와야 함
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 13,
                        fontFamily: 'NotoSansKR-Bold',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Align(
                      alignment: Alignment.center,
                      child: Container(
                        width: 13,
                        height: 8,
                        child: SvgPicture.asset('assets/icon_img/btn_drop_menu.svg'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 16,
              top: 55,
              child: Container(
                width: MediaQuery.of(context).size.width * 0.65,
                height: 35,
                decoration: ShapeDecoration(
                  shape: RoundedRectangleBorder(
                    side: BorderSide(width: 1, color: Color(0xFF7851A9)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8.0),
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
                      child: Container(
                        width: 24,
                        height: 24,
                        child: SvgPicture.asset('assets/icon_img/btn_search.svg'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 1,
                color: Color(0xFF7851A9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
