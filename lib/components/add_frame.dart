import 'package:flutter/material.dart';

class AddFrame extends StatelessWidget {
  final String text; // 버튼에 표시할 텍스트
  final int limit; // 최대 추가 가능 갯수
  final int currentCount; // 현재 추가된 갯수
  final VoidCallback onAddFrame; // 그룹 복사 동작

  const AddFrame({
    Key? key,
    required this.text,
    required this.limit,
    required this.currentCount,
    required this.onAddFrame,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 제한 초과 시 버튼 숨기기
    if (currentCount >= limit) {
      return const SizedBox.shrink(); // 빈 공간을 반환하여 버튼 숨김
    }

    // 경력 추가 버튼인지 파일 추가 버튼인지 구분
    final isCareerButton = text.contains('경력');
    final isFileButton = text.contains('파일') || text.contains('이미지');

    // 경력 추가: 검은색 배경 스타일
    if (isCareerButton) {
      return Container(
        width: double.infinity,
        height: 48,
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: currentCount < limit ? onAddFrame : null,
            child: Container(
              decoration: BoxDecoration(
                color: currentCount < limit
                    ? Colors.black
                    : Colors.grey[400],
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.add,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      text,
                      style: const TextStyle(
                        decoration: TextDecoration.none,
                        fontSize: 15,
                        color: Colors.white,
                        fontFamily: 'NotoSansKR',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 파일/이미지 추가 또는 기본: 흰색 배경 + 회색 테두리
    return Container(
      width: double.infinity,
      height: 48,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: currentCount < limit ? onAddFrame : null,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                color: const Color(0xFFC2C2C2),
                width: 1,
                strokeAlign: BorderSide.strokeAlignInside,
              ),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isFileButton ? Icons.upload_file : Icons.add,
                    color: currentCount < limit
                        ? Colors.black
                        : Colors.grey[400],
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    text,
                    style: TextStyle(
                      decoration: TextDecoration.none,
                      fontSize: 15,
                      color: currentCount < limit
                          ? Colors.black
                          : Colors.grey[400],
                      fontFamily: 'NotoSansKR',
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
