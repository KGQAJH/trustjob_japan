import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart'; //  로그아웃용
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class MsgBoxDelete extends StatefulWidget {
  final String userId;
  final VoidCallback? onLogout;
  // ✅ 기업 안내 모드 (GUI 동일, 동작만 변경)
  final bool corpGuideMode;
  final String? guideTitle;
  final String? guideMessage;

  const MsgBoxDelete({
    Key? key,
    required this.userId,
    this.onLogout,
    this.corpGuideMode = false,
    this.guideTitle,
    this.guideMessage,
  }) : super(key: key);

  @override
  State<MsgBoxDelete> createState() => _MsgBoxDeleteState();
}

class _MsgBoxDeleteState extends State<MsgBoxDelete> {
  bool _isProcessing = false; // 중복 클릭 방지 & 로딩 표시

  @override
  Widget build(BuildContext context) {
    // ✅ 안내 모드일 때만 타이틀/메시지 오버라이드

    final String _message = widget.corpGuideMode
        ? (widget.guideMessage ?? '기업의 경우 문의사항을 이용해 주세요')
        : '정말 탈퇴하시겠습니까?'; // ← 기존 기본 문구 유지
    final bool _isGuide = widget.corpGuideMode;
    return AlertDialog(
      title: const Text('회원 탈퇴', style: TextStyle(color: Colors.black)),
      content: Text(
        _message, // ✅ 기업 모드면 안내 문구로 표시
        style: const TextStyle(color: Colors.black),
      ),
      actions: [
        TextButton(
          child: const Text('취소', style: TextStyle(color: Colors.black)),
          onPressed: _isProcessing ? null : () => Navigator.pop(context),
        ),
        TextButton(
          child: _isProcessing
              ? SizedBox(
                  width: 40,
                  height: 40,
                  child: Lottie.asset(
                    'assets/lottie/loading_ui.json',
                    fit: BoxFit.contain,
                  ),
                )
              : const Text('예', style: TextStyle(color: Colors.black)),
          onPressed: _isProcessing
              ? null
              : () async {
                  // ✅ 기업 모드: '예' → 팝업만 닫기
                  if (_isGuide) {
                    Navigator.pop(context);
                    return;
                  }

                  setState(() => _isProcessing = true);

                  try {
                    // 1️⃣ 탈퇴 요청 (정식 엔드포인트)
                    final url = Uri.parse(
                      '${AppConfig.apiBaseUrl}/user_delete/delete-request/${widget.userId}',
                    );
                    final res = await http.post(
                      url,
                      // 서버가 JSON을 보내도록 힌트
                      headers: {'Accept': 'application/json'},
                    );
                    final contentType = res.headers['content-type'] ?? '';
                    Map<String, dynamic> body = {};
                    // JSON인 경우에만 parse (HTML이면 파싱 시도하지 않음)
                    if (contentType.contains('application/json')) {
                      body = jsonDecode(res.body) as Map<String, dynamic>;
                    } else {
                      // 디버깅에 도움
                      // ignore: avoid_print
                      print('🟥 delete-request non-JSON: '
                          'status=${res.statusCode} ct=$contentType body=${res.body}');
                    }
                    if (!mounted) return;

                    // ✅ 응답 분기 처리
                    if (res.statusCode == 200 &&
                        (body['success'] == true || body['ok'] == true)) {
                      // 성공 케이스
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(body['message'] ??
                                '탈퇴 요청이 등록되었습니다. 7일 후 계정이 삭제됩니다.')),
                      );

                      // 2️⃣ 로그아웃 & 로그인 페이지로 이동
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.clear();
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        '/login',
                        (_) => false,
                      );
                      // 3️⃣ 추가 콜백 실행(필요 시)
                      widget.onLogout?.call();
                    } else if (res.statusCode == 409 &&
                        body['code'] == 'ACTIVE_AD') {
                      // ⛔ 활성 광고가 남아 있어 탈퇴 요청 불가
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(body['message'] ??
                                '유효기간이 남은 광고가 있어 탈퇴 요청이 불가합니다.')),
                      );
                      // 여기서는 로그아웃/화면이동/세션삭제를 하지 않습니다.
                    } else {
                      // 기타 오류
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('요청 실패 (${res.statusCode})')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('오류: $e')));
                    }
                  } finally {
                    if (mounted) {
                      setState(() => _isProcessing = false);
                      // pushNamed 이후 자동 pop 되므로 Navigator.pop 생략
                    }
                  }
                },
        ),
      ],
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
