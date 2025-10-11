import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart'; // ← 추가
import 'package:http/http.dart' as http;
import 'package:trustjob/match_card_corp.dart';
import 'package:trustjob/widgets/safe_network_image.dart';

class PopupInfoMiniUser extends StatelessWidget {
  final Map<String, dynamic> user; // ← nearmap 에서 Map 그대로 전달

  const PopupInfoMiniUser({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Dialog(
      backgroundColor: Colors.white, // ← 배경색을 흰색으로 지정

      // 화면 여백(=팝업이 차지하지 않는 영역)
      insetPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          // 팝업 최대 크기 (= 기존보다 넉넉하게)
          maxWidth: size.width * 0.90,
          maxHeight: size.height * 0.80,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── 헤더 ────────────────────────────────
              Text(
                user['name'] ?? '(이름 없음)',
                style: const TextStyle(
                  fontSize: 20,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              // ─── 기업 이미지(최대 3장) ───────────────
              _imageStrip(user['images']),
              const SizedBox(height: 24),
              // ─── 기본 정보 ───────────────────────────
              _infoRow('주소', user['address']),

              _infoRow('경력', _stringOrJoined(user['job_experience'])),

              _infoRow('어필 포인트', user['appeal_status']),

              const SizedBox(height: 16),

              // 기타 필요한 추가 정보···
              // Text(corp['corpIntro'] ?? ''),
              // ...
              Align(
                alignment: Alignment.center,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    backgroundColor: Colors.black, // ✅ 버튼 배경색 검정
                    foregroundColor: Colors.white, // ✅ 텍스트 색상 흰색
                  ),
                  child: const Text('상세보기'),
                  onPressed: () async {
                    // 1. 팝업 닫기
                    Navigator.pop(context);

                    // 2. 로그인-세션에서 userId 꺼내기 (없으면 빈 문자열)
                    final prefs = await SharedPreferences.getInstance();
                    final corpId = prefs.getString('corpId') ?? '';

                    // 3. 해당 기업 상세(카드) 화면으로 이동
                    if (!context.mounted) return; // safety check

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MatchUserCardFromCorp(
                          userData: user, // 필수
                          matchScore: user['matchScore'] ?? {}, // 없으면 빈 Map
                          userId: (user['id'] ?? user['userId']).toString(),
                          corpId: corpId,
                          allUsers: [user], // 스와이프용
                          currentIndex: 0,
                          summaryText: '', // 최초엔 공백
                          item: user, // 관성 유지용
                          onLike: (_) {}, adType: '', viewerId: '', // 콜백 더미
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 8), // 버튼과 닫기 사이 간격
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, dynamic raw) {
    String value;
    if (raw == null) {
      value = '-';
    } else if (raw is List) {
      value = raw.join(', ');
    } else {
      value = raw.toString();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text('$label : $value',
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black,
            fontWeight: FontWeight.bold,
          )),
    );
  }

  /// 다양한 형태(String | List | Map)를 받아 첫 이미지 URL을 추출해서 표시
  Widget _imageStrip(dynamic imagesLike) {
    final url = _firstImageUrl(imagesLike);
    if (url == null || url.isEmpty) {
      return const Text(
        '등록된 이미지 없음',
        style: TextStyle(fontSize: 12, color: Colors.black),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SafeNetworkImage(
        imageUrl: url,
        width: double.infinity,
        height: 220,
        fit: BoxFit.cover,
      ),
    );
  }

  /// String / List / Map 모두에서 첫 이미지 URL을 안전하게 꺼내기
  String? _firstImageUrl(dynamic value) {
    if (value == null) return null;
    if (value is String) return value.trim().isEmpty ? null : value;
    if (value is List && value.isNotEmpty) {
      final first = value.first;
      return first == null ? null : first.toString();
    }
    if (value is Map && value['url'] != null) {
      final s = value['url'].toString();
      return s.trim().isEmpty ? null : s;
    }
    return null;
  }

  /// String이면 그대로, List면 join, 그 외는 toString
  String _stringOrJoined(dynamic v) {
    if (v == null) return '';
    if (v is String) return v;
    if (v is List)
      return v.where((e) => e != null).map((e) => e.toString()).join(', ');
    return v.toString();
  }
}
