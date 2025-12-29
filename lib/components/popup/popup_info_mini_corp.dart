import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart'; // ← 추가
import 'package:http/http.dart' as http;
import 'package:trustjob/maching_card/corp/match_card_user.dart'; // (2) 경로 맞춰서
import 'package:trustjob/components/watermarked_image.dart';
import 'package:trustjob/widgets/safe_network_image.dart';
import 'package:trustjob/widgets/profile_required_popup.dart'; // ✅ 프로필 등록 팝업
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정

class PopupInfoMiniCorp extends StatelessWidget {
  final Map<String, dynamic> corp; // ← nearmap 에서 Map 그대로 전달

  const PopupInfoMiniCorp({super.key, required this.corp});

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
                corp['corpName'] ?? '(회사명 없음)',
                style: const TextStyle(
                  fontSize: 20,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              // ─── 기업 이미지 ───────────────
              _imageStrip(corp['corp_images']),
              const SizedBox(height: 24),
              // ─── 기업 정보 ───────────────────────────
              _infoRow('💼 모집 직종', corp['corpJobs']),
              _infoRow('🧭 근무 형태', corp['corpWorkTypes']),
              _infoRow('📍 근무 위치', corp['corpLocations']),
              _infoRow('💰 급여', corp['workPay']),
              _infoRow('💼 경력 무관 여부', corp['careerNoPref']),
              _infoRow('👥 희망 나이대', corp['workerAge']),
              _infoRow('⚧️ 희망 성별', corp['genderNoPref']),
              _infoRow('🌍 희망 국적', corp['nationalityNoPref']),
              const SizedBox(height: 16),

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
                    // 1. 로그인-세션에서 userId 꺼내기 (없으면 빈 문자열)
                    final prefs = await SharedPreferences.getInstance();
                    final userId = prefs.getString('userId') ?? '';

                    // ✅ 2. 프로필 입력 여부 체크 (매칭에 필요한 필수 정보 기준)
                    bool hasProfile = true;
                    if (userId.isNotEmpty) {
                      try {
                        final response = await http.get(
                          Uri.parse('${AppConfig.apiBaseUrl}/user-data?userId=$userId'),
                        );
                        if (response.statusCode == 200) {
                          final data = jsonDecode(response.body);
                          // ✅ isProfileComplete: 매칭에 필요한 필수 정보가 모두 입력되었는지 확인
                          hasProfile = data['isProfileComplete'] == true;
                        }
                      } catch (e) {
                        // 오류 시 기본값(프로필 있음)으로 유지
                      }
                    }

                    // ✅ 3. 프로필 미입력 시 팝업 표시
                    if (!hasProfile) {
                      if (!context.mounted) return;
                      Navigator.pop(context); // 현재 팝업 닫기
                      ProfileRequiredPopup.show(
                        context: context,
                        userType: 'user',
                        userId: userId,
                      );
                      return;
                    }

                    // 4. 팝업 닫기
                    Navigator.pop(context);

                    // 5. 해당 기업 상세(카드) 화면으로 이동
                    if (!context.mounted) return; // safety check

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MatchUserCardUnified(
                          item: corp, // ← Map 그대로 전달
                          userId: userId, // ← 로그인 안 되어 있으면 ''
                          allCorps: [corp], // ← 단일 기업이라도 리스트 형태
                          currentIndex: 0,
                          corpId: corp['corp_id'], adType: '',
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

  /// 문자열/JSON/배열 어떤 입력이 와도 보기 좋게 "A, B"로 변환
  String _formatListish(dynamic raw) {
    if (raw == null) return '-';
    if (raw is List) {
      return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).join(', ');
    }
    String s = raw.toString().trim();
    if (s.isEmpty) return '-';
    // JSON처럼 보이면 파싱 시도: ["A","B"] / {"a":"A","b":"B"}
    if (s.startsWith('[') || s.startsWith('{')) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is List) {
          return decoded
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .join(', ');
        }
        if (decoded is Map) {
          return decoded.values
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .join(', ');
        }
      } catch (_) {
        // fallthrough (아래 일반 문자열 처리)
      }
    }
    // JSON이 아니면: 대괄호/따옴표 제거 후 콤마/슬래시 기준 분리
    s = s
        .replaceAll(RegExp(r'^\s*[\[\{]\s*'), '')
        .replaceAll(RegExp(r'\s*[\]\}]\s*$'), '')
        .replaceAll('"', '')
        .replaceAll("'", '');
    final parts = s
        .split(RegExp(r'[,/]| {2,}|\t'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return parts.isEmpty ? '-' : parts.join(', ');
  }

  Widget _infoRow(String label, dynamic raw) {
    final value = _formatListish(raw);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        '$label : $value',
        style: const TextStyle(
          fontSize: 14,
          color: Colors.black,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _imageStrip(dynamic imagesLike) {
    List<String> urls = [];

    if (imagesLike is List) {
      urls = imagesLike.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    } else if (imagesLike is String && imagesLike.isNotEmpty) {
      urls = [imagesLike];
    }

    if (urls.isEmpty) {
      return const Text(
        '등록된 이미지 없음',
        style: TextStyle(fontSize: 12, color: Colors.grey),
      );
    }

    final url = urls.first; // 첫 번째 이미지만 사용

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: WatermarkedNetworkImage(
        imageUrl: url,
        width: double.infinity,
        height: 220,
        fit: BoxFit.cover,
      ),
    );
  }

}
