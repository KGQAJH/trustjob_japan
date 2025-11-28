import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션

class OcrJudgeState {
  final bool loading;
  final bool? bizOk, nameOk, ownerOk;
  const OcrJudgeState.loading() : loading = true, bizOk = null, nameOk = null, ownerOk = null;
  const OcrJudgeState.result({required this.bizOk, required this.nameOk, required this.ownerOk})
      : loading = false;
}

Color _statusColor(bool ok) => ok ? const Color(0xFF06A94D) : const Color(0xFFE53935);
String _status(bool ok) => ok ? '일치' : '불일치';

/// 가로 정렬된 항목: [라벨] ........................ [결과]
Widget _judgeRow(String label, bool ok) {
  return Padding(
    padding: EdgeInsets.only(bottom: 12.h),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text('• ', style: TextStyle(color: Colors.black)),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16.sp,
              color: Colors.black,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Text(
          _status(ok),
          style: TextStyle(
            fontSize: 16.sp,
            color: _statusColor(ok),
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
      ],
    ),
  );
}

/// ✅ 새 함수: 하나의 다이얼로그 안에서
/// 1) 로딩 UI + 텍스트 (확인 버튼 비노출)
/// 2) 완료되면 가로정렬 결과 + (필요 시) 경고문 + 확인 버튼
Future<void> showOcrJudgeDialogProgressAware(
  BuildContext context, {
  required ValueNotifier<OcrJudgeState> state,
}) async {
  await showGeneralDialog(
    context: context,
    barrierColor: Colors.black.withOpacity(0.35),
    barrierDismissible: false,
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (_, __, ___) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.of(context).size.width * 0.86,
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.22),
                  blurRadius: 16,
                  spreadRadius: 2,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ValueListenableBuilder<OcrJudgeState>(
              valueListenable: state,
              builder: (context, s, _) {
                final loading = s.loading;
                final allOk = !loading && (s.bizOk! && s.nameOk! && s.ownerOk!);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 제목
                    Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: Text(
                        loading ? '🔎사업자등록증' : (allOk ? '✅ 인증완료' : '🔎사업자등록증'),
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),

                    // 본문
                    if (loading) ...[
                      SizedBox(height: 6.h),
                      Row(
                        children: [
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '첨부된 파일에서 필요한 정보를 추출 중입니다.',
                              style: TextStyle(fontSize: 15.sp, color: Colors.black87, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16.h),
                      Center(
                        child: SizedBox(
                          width: 80,
                          height: 80,
                          child: Lottie.asset(
                            'assets/lottie/loading_ui.json',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ] else ...[
                      Padding(
                        padding: EdgeInsets.only(top: 6.h, bottom: 12.h),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _judgeRow('사업자등록번호', s.bizOk!),
                            _judgeRow('업체명', s.nameOk!),
                            _judgeRow('대표자명', s.ownerOk!),
                            if (!(s.bizOk! && s.nameOk! && s.ownerOk!))
                              Padding(
                                padding: EdgeInsets.only(top: 6.h),
                                child: Text(
                                  '불일치 항목이 존재합니다.\n입력하신 정보와 사업자등록증을 재확인해주세요.',
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    color: const Color(0xFF616161),
                                    height: 1.4,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],

                    // 버튼 (로딩 중에는 미노출, 완료되면 노출)
                    if (!loading)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                            elevation: 0,
                          ),
                          child: Text(
                            '확인',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
  );
}
