import 'package:flutter/material.dart';

void showSourceModal(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const OpenSourceSheet(),
  );
}

class OpenSourceSheet extends StatelessWidget {
  const OpenSourceSheet({super.key});

Widget section(String title, String body) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // 제목 (흰 배경 + 볼드)
      Container(
        width: double.infinity,
        color: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 20),
        child: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.black,
          ),
        ),
      ),
      // 본문 (회색 배경 + 테두리 둥글고 좌우 마진 있음)
      Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), // 좌우 간격 추가
        decoration: BoxDecoration(
          color: const Color(0xFFF4F4F4),
          borderRadius: BorderRadius.circular(12), // 둥근 모서리
        ),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        child: Text(
          body,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black,
            height: 1.6,
          ),
        ),
      ),
    ],
  );
}


  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.95,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // 닫기 버튼
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.black),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(height: 4),

              // 스크롤 가능한 약관 내용
              Expanded(
                child: Scrollbar(
                  thumbVisibility: true,
                  thickness: 6,
                  radius: const Radius.circular(4),
                  trackVisibility: true,
                  interactive: true,
                  child: SingleChildScrollView(
                    controller: scrollController,
                    child: Column(
                      children: [
                        section(
                          '기반 프레임워크 및 주요 라이브러리',
                          '''
■ Flutter SDK – BSD 3-Clause License
■ cupertino_icons – MIT License
■ shared_preferences – BSD 3-Clause License
■ flutter_svg – MIT License
■ intl – BSD 3-Clause License
■ http – BSD 3-Clause License
■ path_provider – BSD 3-Clause License
■ permission_handler – MIT License
■ image_picker – MIT License
■ file_picker – MIT License
■ video_player – MIT License
■ video_thumbnail – MIT License
■ geolocator – MIT License
■ geocoding – MIT License
■ latlng – MIT License
■ table_calendar – BSD 3-Clause License
■ image – Apache License 2.0
■ socket_io_client – MIT License''',
                        ),
                        section(
                          'Firebase 및 인증 관련',
                          '''
■ firebase_core – BSD 3-Clause License
■ firebase_auth – BSD 3-Clause License
■ google_sign_in – BSD 3-Clause License
■ sign_in_with_apple – MIT License''',
                        ),
                        section(
                          '카카오/네이버 SDK',
                          '''
■ kakao_flutter_sdk_user – MIT License
■ kakao_flutter_sdk_auth – MIT License
■ kakao_flutter_sdk_common – MIT License
■ naver_login_sdk – MIT License''',
                        ),
                        section(
                          '기타 사용 라이브러리',
                          '''
■ daum_postcode_view – MIT License
■ flutter_naver_map – MIT License
■ google_mlkit_face_detection – Apache License 2.0
■ in_app_purchase – BSD 3-Clause License
■ in_app_purchase_android – BSD 3-Clause License''',
                        ),
                        const SizedBox(height: 40),
                      ],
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
}
