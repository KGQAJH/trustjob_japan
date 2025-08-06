import 'package:flutter/material.dart';

class PopupAccess extends StatelessWidget {
  final VoidCallback onConfirm;

  PopupAccess({required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Center(
        child: Container(
          width: 320,
          height: 500,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title Text
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  '서비스를 이용하기 위해 아래 접근 \n권한 허용이 필요합니다.',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              // Access Requirements
              Padding(
                padding: const EdgeInsets.only(left: 20.0),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '[필수]  ',
                        style: TextStyle(
                          color: Color(0xFFFF0000),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(
                        text: 'UUID\n사용자 식별',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _buildAccessItem('프로필 및 파일 등록, 동영상 편집'),
              _buildAccessItem('포토폴리오, 영상파일 등록, 동영상 편집, 멘토링 매치'),
              _buildAccessItem('현 위치 기반 공고 정보 제공'),
              _buildAccessItem('앱에서 제공하는 각종 알림 수신'),
              _buildAccessItem('공고 일정(채용 달력) 등록'),
              // Confirm Button
              Spacer(),
              GestureDetector(
                onTap: onConfirm,
                child: Container(
                  width: 320,
                  height: 50,
                  color: Color.fromARGB(255, 0, 0, 0),
                  alignment: Alignment.center,
                  child: Text(
                    '확인',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccessItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 67.0, top: 10.0),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.black,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }
}
