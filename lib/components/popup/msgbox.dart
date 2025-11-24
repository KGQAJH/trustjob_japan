import 'package:flutter/material.dart';
import 'package:trustjob/services/app_navigator.dart';


Future<Future<Object?>?> msgbox(
  BuildContext? ctx, // ✅ nullable 로 변경
  String title,
  String message,
  bool yesOnly,
  VoidCallback onYesPressed, {
  VoidCallback? onNoPressed,
  String? yesText,
  String? noText,
}) async {
  // 1) 사용할 컨텍스트 선택 (전달된 ctx 우선)
  BuildContext? useCtx = ctx;

  // 2) 필요하면 전역 navigatorKey에서 가져오기
  // 분리한 경우:
  // useCtx ??= AppNavigator.context;

  // 분리 안 한 경우(파일 추가 싫을 때): 호출부에서 null 넘겨도 됨
  // → 아래처럼 전역 컨텍스트를 못 쓰면 안전 탈출
  if (useCtx == null) {
    // 아직 네비게이터가 준비 안 됐을 수 있어 한 프레임 미룸
    await Future<void>.delayed(const Duration(milliseconds: 1));
    // 분리한 경우만 다음 라인 활성화
    // useCtx = AppNavigator.context;
  }

  if (useCtx == null || (useCtx is Element && !useCtx.mounted)) {
    // 안전 탈출 (로그만)
    // ignore: avoid_print
    print('[msgbox] No available Navigator context. Dialog skipped.');
    return null;
  }

  // pageBuilder 안에서 쓸 "루트 컨텍스트"를 잡아둠
  final rootCtx = useCtx;

  return showGeneralDialog(
    context: useCtx,
    useRootNavigator: true, // ✅ 루트 네비게이터 강제
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogCtx, animation, secondaryAnimation) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.of(dialogCtx).size.width * 0.8,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16), // ✅ 둥근 모서리 추가
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2), // ✅ 그림자 약간 연하게
                  offset: const Offset(0, 4),
                  blurRadius: 20,
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 12), // ✅ 패딩 조정
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18, // ✅ 크기 통일
                      fontWeight: FontWeight.w700, // ✅ 가중치 통일
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                      decoration: TextDecoration.none,
                    ),
                    textAlign: TextAlign.center, // ✅ 중앙 정렬
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 28), // ✅ 패딩 조정
                  child: Text(
                    message,
                    style: const TextStyle(
                      fontSize: 15, // ✅ 크기 통일
                      fontFamily: 'NotoSansKR',
                      fontWeight: FontWeight.w400, // ✅ 가중치 통일
                      color: Color(0xFF666666), // ✅ 색상 통일
                      decoration: TextDecoration.none,
                      height: 1.5, // ✅ 줄 간격 추가
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), // ✅ 패딩 통일
                  child: yesOnly
                      ? SizedBox(
                          width: double.infinity,
                          height: 48, // ✅ 명시적 높이 설정
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(rootCtx, rootNavigator: true).pop();
                              onYesPressed();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEAB349), // ✅ 브랜드 색상
                              elevation: 0, // ✅ 그림자 제거
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8), // ✅ 둥근 모서리
                              ),
                            ),
                            child: Text(
                              yesText ?? "확인",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16, // ✅ 크기 통일
                                fontFamily: 'NotoSansKR',
                                fontWeight: FontWeight.w600, // ✅ 가중치 통일
                              ),
                            ),
                          ),
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 48, // ✅ 명시적 높이 설정
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(rootCtx, rootNavigator: true).pop();
                                    if (onNoPressed != null) onNoPressed();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE0E0E0), // ✅ 밝은 회색
                                    elevation: 0, // ✅ 그림자 제거
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8), // ✅ 둥근 모서리
                                    ),
                                  ),
                                  child: Text(
                                    noText ?? "아니오",
                                    style: const TextStyle(
                                      color: Color(0xFF666666), // ✅ 진한 회색 텍스트
                                      fontSize: 16, // ✅ 크기 통일
                                      fontFamily: 'NotoSansKR',
                                      fontWeight: FontWeight.w600, // ✅ 가중치 통일
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12), // ✅ 간격 넓힘
                            Expanded(
                              child: SizedBox(
                                height: 48, // ✅ 명시적 높이 설정
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(rootCtx, rootNavigator: true).pop();
                                    onYesPressed();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFEAB349), // ✅ 브랜드 색상
                                    elevation: 0, // ✅ 그림자 제거
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8), // ✅ 둥근 모서리
                                    ),
                                  ),
                                  child: Text(
                                    yesText ?? "예",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16, // ✅ 크기 통일
                                      fontFamily: 'NotoSansKR',
                                      fontWeight: FontWeight.w600, // ✅ 가중치 통일
                                    ),
                                  ),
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
    },
  );
}
