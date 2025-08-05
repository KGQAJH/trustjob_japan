import 'package:flutter/material.dart';

void showTermsModal(
  BuildContext context, {
  required String title,
  required String content,
  required VoidCallback onAgree,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => TermsBottomSheet(
      title: title,
      content: content,
      onAgree: onAgree,
    ),
  );
}

class TermsBottomSheet extends StatelessWidget {
  final String title;
  final String content;
  final VoidCallback onAgree;

  const TermsBottomSheet({
    super.key,
    required this.title,
    required this.content,
    required this.onAgree,
  });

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
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F4F4),
            borderRadius: BorderRadius.circular(12),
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
                  controller: scrollController, // ✅ 이 줄 추가
                  thumbVisibility: true,
                  thickness: 6,
                  radius: const Radius.circular(4),
                  trackVisibility: true,
                  interactive: true,
                  child: SingleChildScrollView(
                    controller: scrollController,
                    child: section(title, content),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 0),
                child: Row(
                  children: [
                    // 취소 버튼
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[300], // 연회색
                            foregroundColor: Colors.grey[800], // 진회색 텍스트
                            shape: RoundedRectangleBorder(), // 사각형
                            textStyle: const TextStyle(fontSize: 18),
                            elevation: 0, // ✅ 그림자 제거
                          ),
                          child: const Text('취소'),
                        ),
                      ),
                    ),
                    // 동의 버튼
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onAgree();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Color.fromARGB(255, 0, 0, 0), // 보라색
                            foregroundColor: Colors.white, // 흰 텍스트
                            shape: const RoundedRectangleBorder(), // 사각형
                            textStyle: const TextStyle(fontSize: 18),
                            elevation: 0, // ✅ 그림자 제거
                          ),
                          child: const Text('동의'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
