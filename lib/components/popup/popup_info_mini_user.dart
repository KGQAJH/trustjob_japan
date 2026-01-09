import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:ui'; // ✅ ImageFilter를 위한 import
import 'package:shared_preferences/shared_preferences.dart'; // ← 추가
import 'package:http/http.dart' as http;
import 'package:trustjob/maching_card/user/match_card_corp.dart';
import 'package:trustjob/components/watermarked_image.dart';
import 'package:trustjob/widgets/safe_network_image.dart';
import 'package:trustjob/widgets/profile_required_popup.dart'; // ✅ 프로필 등록 팝업
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정

class PopupInfoMiniUser extends StatelessWidget {
  final Map<String, dynamic> user; // ← nearmap 에서 Map 그대로 전달

  const PopupInfoMiniUser({super.key, required this.user});

  /// 이름 마스킹 함수: 첫 글자만 보이고 나머지는 '*'로 표시
  /// 예: "이장호" → "이**", "홍길동" → "홍**"
  String _maskName(String? name) {
    if (name == null || name.isEmpty) return '익명';
    if (name.length == 1) return name;
    return '${name[0]}${'*' * (name.length - 1)}';
  }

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
                _maskName(user['name']?.toString()),
                style: const TextStyle(
                  fontSize: 20,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              // ─── 유저 이미지 ───────────────
              // ✅ 유저가 기업에 지원했는지 여부 확인
              // ✅ 유저가 기업에 지원했는지 여부 (hasApplied == true이면 지원 완료)
              _imageStrip(user['images'], user['hasApplied'] == true),
              const SizedBox(height: 24),
              // ─── 기본 정보 ───────────────────────────
              _infoRow('💼 구직직종', _stringOrJoined(user['userJobs'])),
              _infoRow('📋 구직타입', _stringOrJoined(user['userWorkTypes'])),
              _infoRow('⏳ 근무기간', user['userPeriod']),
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
                    // 1. 로그인-세션에서 corpId 꺼내기 (없으면 빈 문자열)
                    final prefs = await SharedPreferences.getInstance();
                    final corpId = prefs.getString('corpId') ?? '';

                    // ✅ 2. 프로필 입력 여부 체크 (매칭에 필요한 필수 정보 기준)
                    bool hasProfile = true;
                    if (corpId.isNotEmpty) {
                      try {
                        final response = await http.get(
                          Uri.parse('${AppConfig.apiBaseUrl}/corp-data?corpId=$corpId'),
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
                        userType: 'corp',
                        corpId: corpId,
                      );
                      return;
                    }

                    // 4. 팝업 닫기
                    Navigator.pop(context);

                    // 5. 해당 유저 상세(카드) 화면으로 이동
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
      value = raw.where((e) => e != null && e.toString().isNotEmpty).map((e) => e.toString()).join(', ');
      if (value.isEmpty) value = '-';
    } else {
      value = raw.toString().trim();
      if (value.isEmpty) value = '-';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text('$label : $value',
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black,
            fontWeight: FontWeight.bold,
          )),
    );
  }

  /// 다양한 형태(String | List | Map)를 받아 첫 이미지 URL을 추출해서 표시
  /// ✅ hasUserApplied: 유저가 기업에 지원했는지 여부
  Widget _imageStrip(dynamic imagesLike, bool hasUserApplied) {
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

    // ✅ 유저가 지원한 경우 이미지 그대로 표시
    if (hasUserApplied) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: WatermarkedNetworkImage(
          imageUrl: url,
          width: double.infinity,
          height: 300,
          fit: BoxFit.cover,
        ),
      );
    }

    // ✅ 유저가 지원하지 않은 경우 블러 처리 + 잠금 아이콘
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: double.infinity,
        height: 300,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 블러 처리된 이미지
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
              child: WatermarkedNetworkImage(
                imageUrl: url,
                width: double.infinity,
                height: 300,
                fit: BoxFit.cover,
              ),
            ),
            // 어두운 오버레이
            Container(
              color: Colors.black.withOpacity(0.3),
            ),
            // 잠금 아이콘 및 메시지
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 48,
                    color: Colors.white.withOpacity(0.9),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '지원한 유저만\n사진을 볼 수 있습니다',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
