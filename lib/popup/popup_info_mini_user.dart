import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart'; // ← 추가
import 'package:http/http.dart' as http;
import 'package:trustjob/match_card_user.dart';

import '../match_card_corp.dart'; // (2) 경로 맞춰서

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
                user['name'] ?? '(회사명 없음)',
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
              Text(
                user['name'] ?? '(회사명 없음)',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              _infoRow('경력', (user['job_experience'] as List?)?.join(', ')),
              Text(
                user['name'] ?? '(회사명 없음)',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              _infoRow('어필 포인트', user['appeal_status']),
              Text(
                user['name'] ?? '(회사명 없음)',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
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
                          onLike: (_) {}, // 콜백 더미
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

  Widget _imageStrip(List<dynamic>? urls) {
    if (urls == null || urls.isEmpty) {
      return const Text(
        '등록된 이미지 없음',
        style: TextStyle(fontSize: 12, color: Colors.black),
      );
    }
    final url = urls.first; // ← 첫 번째 이미지만 사용

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        width: double.infinity, // 다이얼로그 가로폭을 그대로 사용
        height: 220, // 원하는 높이 (예: 220)
        fit: BoxFit.cover,
      ),
    );
  }
}
