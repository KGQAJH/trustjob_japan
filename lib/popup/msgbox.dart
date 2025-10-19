import 'package:flutter/material.dart';
import 'package:trustjob/app_navigator.dart';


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
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  offset: const Offset(0, 0),
                  blurRadius: 24,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Text(
                    message,
                    style: const TextStyle(
                      fontSize: 17,
                      fontFamily: 'NotoSansKR',
                      fontWeight: FontWeight.normal,
                      color: Colors.black87,
                      decoration: TextDecoration.none,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: yesOnly
                      ? SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(rootCtx, rootNavigator: true).pop();
                              onYesPressed();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color.fromARGB(255, 0, 0, 0),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.zero,
                              ),
                            ),
                            child: Text(
                              yesText ?? "확인",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontFamily: 'NotoSansKR',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.of(rootCtx, rootNavigator: true).pop();
                                  if (onNoPressed != null) onNoPressed();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.grey,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.zero,
                                  ),
                                ),
                                child: Text(
                                  noText ?? "아니오",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontFamily: 'NotoSansKR',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.of(rootCtx, rootNavigator: true).pop();
                                  onYesPressed();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.zero,
                                  ),
                                ),
                                child: Text(
                                  yesText ?? "예",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontFamily: 'NotoSansKR',
                                    fontWeight: FontWeight.bold,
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
