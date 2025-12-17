// lib/popup/msgbox_cardhide.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

/// 서버 베이스 URL
final String _kServerBase = '${AppConfig.apiBaseUrl}';

class MsgBoxCardHide extends StatefulWidget {
  /// 외부에서 빈 문자열로 넘겨도 내부에서 SharedPreferences로 보강
  final String actorType; // 'user' | 'corp'
  final String userId; // 비워도 내부에서 SharedPreferences로 보강
  final String corpId; // 비워도 내부에서 SharedPreferences로 보강

  /// 서버에서 받아온 현재 숨김 상태(profile_hidden == 1).
  /// 타입은 bool / int / String 모두 허용 (예: true, 1, "1")
  final Object? isHidden;

  const MsgBoxCardHide({
    super.key,
    required this.actorType,
    required this.userId,
    required this.corpId,
    this.isHidden,
  });

  @override
  State<MsgBoxCardHide> createState() => _MsgBoxCardHideState();
}

class _MsgBoxCardHideState extends State<MsgBoxCardHide> {
  bool _isProcessing = false;

  /// 어떤 타입이 와도 안전하게 숨김 여부로 변환
  bool _asHiddenBool(Object? v) {
    if (v == null) return false;
    if (v is bool) return v;
    if (v is num) return v.toInt() == 1;
    final s = v.toString().trim().toLowerCase();
    return s == '1' || s == 'true';
  }

  /// SharedPreferences에서 userId를 안전하게 구함
  Future<int?> _resolveId() async {
    final prefs = await SharedPreferences.getInstance();

    if (widget.actorType == 'corp') {
      if (widget.corpId.isNotEmpty) {
        final p = int.tryParse(widget.corpId);
        if (p != null) return p;
      }
      final s = prefs.getString('corpId');
      if (s != null && s.trim().isNotEmpty) {
        final p = int.tryParse(s.trim());
        if (p != null) return p;
      }
      final i = prefs.getInt('corpId');
      if (i != null) return i;
    } else {
      if (widget.userId.isNotEmpty) {
        final p = int.tryParse(widget.userId);
        if (p != null) return p;
      }
      final s = prefs.getString('userId');
      if (s != null && s.trim().isNotEmpty) {
        final p = int.tryParse(s.trim());
        if (p != null) return p;
      }
      final i = prefs.getInt('userId');
      if (i != null) return i;
    }

    return null;
  }

  Future<void> _submitToggle({required bool currentlyHidden}) async {
    setState(() => _isProcessing = true);
    try {
      final targetId = await _resolveId();
      if (targetId == null) {
        throw Exception('${widget.actorType} id를 찾을 수 없습니다.');
      }

      // 현재 숨김이면 → 해제(visible:true)
      // 현재 공개면 → 숨김(visible:false)
      final bool visible = currentlyHidden ? true : false;

      final uri = Uri.parse('$_kServerBase/cardhide/self_visibility');
      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'actorType': widget.actorType, // 'user' 또는 'corp'
          'id': targetId,
          'visible': visible,
        }),
      );

      if (!mounted) return;
      final body = jsonDecode(res.body);
      if (res.statusCode == 200 && body['ok'] == true) {
        final msg = currentlyHidden ? '프로필 숨기기가 해제되었습니다.' : '프로필이 숨겨졌습니다.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));

        // 적용 결과의 숨김 상태를 함께 반환 (상위에서 즉시 갱신 가능)
        Navigator.of(context).pop({
          'changed': true,
          'hidden':
              !visible, // visible:true -> hidden:false, visible:false -> hidden:true
        });
      } else if (res.statusCode == 409 && body['code'] == 'ACTIVE_AD') {
        // ✅ 광고 만료 전에는 숨기기 불가
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(body['message'] ?? '유효기간이 남은 광고가 있어 숨길 수 없습니다.')),
        );
      } else {
        throw Exception('요청 실패 (${res.statusCode}) ${res.body}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('오류: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool currentlyHidden = _asHiddenBool(widget.isHidden);

    // UI 문구/버튼 라벨 분기
    final bool isCorp = widget.actorType == 'corp';
    final String title = currentlyHidden
        ? (isCorp ? '업체 카드 숨기기 해제' : '숨기기 해제')
        : (isCorp ? '업체 카드 숨기기' : '카드 숨기기');
    final String contentText = currentlyHidden
        ? (isCorp
            ? '현재 업체 카드는 숨김 상태입니다.\n유저에게 다시 노출하시겠습니까?'
            : '현재 내 카드는 숨김 상태입니다.\n업체에게 다시 노출하시겠습니까?')
        : (isCorp
            ? '업체 카드를 유저에게 노출하지 않습니다.\n정말로 숨기시겠습니까?'
            : '나의 카드를 업체에게 노출하지 않습니다.\n정말로 숨기시겠습니까?');
    final String actionText = currentlyHidden ? '숨기기 해제' : '숨기기';

    return AlertDialog(
      title: Text(title, style: const TextStyle(color: Colors.black)),
      content: Text(contentText, style: const TextStyle(color: Colors.black)),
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
              : Text(actionText, style: const TextStyle(color: Colors.black)),
          onPressed: _isProcessing
              ? null
              : () => _submitToggle(currentlyHidden: currentlyHidden),
        ),
      ],
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
