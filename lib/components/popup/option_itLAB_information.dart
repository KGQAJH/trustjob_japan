import 'package:flutter/material.dart';

void itLABInformation(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    enableDrag: false, // ↩️ 시트를 끌어서 닫기 비활성화(선택)
    isDismissible: true, // ✅ 바깥 영역 탭으로 닫기
    barrierColor: Colors.black54, // (선택) 바깥 어둡게
    builder: (_) => const OpenSourceSheet(),
  );
}

class OpenSourceSheet extends StatelessWidget {
  const OpenSourceSheet({super.key});

  Widget section(String title, String body) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 제목 (흰 배경  볼드)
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
        // 본문 (회색 배경  테두리 둥글고 좌우 마진 있음)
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
    // 드래그 불가: 고정 높이(예: 화면의 30%)
    final double sheetHeight = MediaQuery.of(context).size.height * 0.30;
    return SizedBox(
      height: sheetHeight,
      child: Container(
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
                alignment: Alignment.topRight,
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
                    child: Column(
                      children: [
                        section(
                          'itLAB',
                          '''
■ 대표이사 이승주
■ 주소 서울시 송파구 올림픽로4길 42
■ 이메일 itlab@itlab.io.kr
■ 사업자등록번호 803-88-03291''',
                        ),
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
