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
          margin: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 8), // 좌우 간격 추가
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
                          '기반 프레임워크',
                          '''
■ Flutter SDK – BSD 3-Clause License''',
                        ),
                        section(
                          'Firebase 서비스',
                          '''
■ firebase_core – BSD 3-Clause License
■ firebase_auth – BSD 3-Clause License
■ firebase_messaging – BSD 3-Clause License''',
                        ),
                        section(
                          '소셜 로그인',
                          '''
■ google_sign_in – BSD 3-Clause License
■ sign_in_with_apple – MIT License
■ kakao_flutter_sdk – Apache License 2.0
■ flutter_naver_login – MIT License''',
                        ),
                        section(
                          '위치 및 지도 서비스',
                          '''
■ geolocator – MIT License
■ geocoding – MIT License
■ latlng – MIT License
■ flutter_naver_map – MIT License''',
                        ),
                        section(
                          '네트워크 통신',
                          '''
■ http – BSD 3-Clause License
■ dio – MIT License
■ socket_io_client – MIT License''',
                        ),
                        section(
                          'UI 및 사용자 경험',
                          '''
■ flutter_screenutil – MIT License
■ flutter_svg – MIT License
■ cupertino_icons – MIT License
■ table_calendar – BSD 3-Clause License
■ flutter_spinkit – MIT License
■ shimmer – MIT License
■ cached_network_image – MIT License''',
                        ),
                        section(
                          '미디어 처리',
                          '''
■ image_picker – BSD 3-Clause License
■ file_picker – MIT License
■ image – Apache License 2.0
■ video_player – BSD 3-Clause License
■ video_thumbnail – MIT License
■ video_compress – MIT License
■ google_mlkit_face_detection – Apache License 2.0''',
                        ),
                        section(
                          '데이터 저장 및 관리',
                          '''
■ shared_preferences – BSD 3-Clause License
■ path_provider – BSD 3-Clause License
■ hive – Apache License 2.0
■ hive_flutter – Apache License 2.0''',
                        ),
                        section(
                          '권한 및 보안',
                          '''
■ permission_handler – MIT License
■ screen_protector – MIT License
■ crypto – BSD 3-Clause License''',
                        ),
                        section(
                          '결제 및 인앱 구매',
                          '''
■ in_app_purchase – BSD 3-Clause License
■ in_app_purchase_android – BSD 3-Clause License''',
                        ),
                        section(
                          '유틸리티',
                          '''
■ intl – BSD 3-Clause License
■ package_info_plus – BSD 3-Clause License
■ url_launcher – BSD 3-Clause License
■ open_file – BSD 3-Clause License
■ share_plus – BSD 3-Clause License
■ flutter_keyboard_visibility – MIT License
■ daum_postcode_view – MIT License''',
                        ),
                        section(
                          '개발 도구',
                          '''
■ flutter_launcher_icons – MIT License
■ flutter_lints – BSD 3-Clause License''',
                        ),
                        section(
                          '라이선스 고지',
                          '''
본 어플리케이션은 오픈소스 소프트웨어를 사용하고 있으며, 각 라이브러리의 라이선스를 준수합니다.

자세한 라이선스 내용은 각 라이브러리의 공식 저장소를 참고하시기 바랍니다:

© 2025 사잇 (itLAB)
모든 오픈소스 라이브러리 제작자분들께 감사드립니다.''',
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
