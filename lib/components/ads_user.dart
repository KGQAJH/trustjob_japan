// lib/components/ads_company.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/components/vip_ribbon.dart';
import 'package:trustjob/match_card_corp.dart'; // 페이지 import
import 'package:shared_preferences/shared_preferences.dart';

class AdComponentUser extends StatefulWidget {
  final String userId; // 필요하면 확장
  final String corpId;
  const AdComponentUser({Key? key, required this.userId, required this.corpId})
      : super(key: key);

  @override
  State<AdComponentUser> createState() => _AdComponentUserState();
}

class _AdComponentUserState extends State<AdComponentUser> {
  final List<Map<String, dynamic>> _ads = [];
  bool _loading = true;
  String? _corpId;

  // ── 리스트·JSON → 쉼표 구분 문자열 ─────────────────────────────
  String _formatList(dynamic raw) {
    if (raw is List) return raw.join(', ');
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return decoded.join(', ');
      } catch (_) {}
      return raw;
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    _fetchAds(); // 첫 로딩
    _loadCorpId(); // ★
  }

  Future<void> _loadCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _corpId = prefs.getString('corpId'));
  }

  // yyyy-MM-dd → 나이(숫자)
  int _calcAge(String? birth) {
    if (birth == null || birth.isEmpty) return -1;
    final y = int.tryParse(birth.split('-').first) ?? 0;
    return DateTime.now().year - y;
  }

  Future<List<Map<String, dynamic>>> _fetchByType(String type) async {
    try {
      final url =
          Uri.parse('http://15.165.253.125:3000/ads_user/active?ad_type=$type');
      final res = await http.get(url, headers: {'Accept': 'application/json'});

      if (res.statusCode == 404) return []; // 광고 없음
      if (res.statusCode != 200) {
        debugPrint('❌ ads/active[$type] HTTP ${res.statusCode}');
        return [];
      }
      final jsonRes = jsonDecode(res.body);
      if (jsonRes is! Map || jsonRes['success'] != true) return [];

      // ad_type 필드 주입 → 이후 정렬에 사용
      return List<Map<String, dynamic>>.from(jsonRes['data'] ?? [])
          .map((e) => {...e, 'adType': type})
          .toList();
    } catch (e) {
      debugPrint('❌ 광고[$type] 로드 실패: $e');
      return [];
    }
  }

  Future<void> _fetchAds() async {
    try {
      // ① 각각 불러오기
      final aAds = await _fetchByType('A');
      final bAds = await _fetchByType('B');
      final cAds = await _fetchByType('C');
      final dAds = await _fetchByType('D');
      final eAds = await _fetchByType('E');
      final fAds = await _fetchByType('F');

      // ② 각 리스트 안에서 activated_at 내림차순 정렬
      int _dateDesc(a, b) {
        final tsA = DateTime.tryParse(
                (a['activated_at'] ?? a['activatedAt'] ?? '') as String) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final tsB = DateTime.tryParse(
                (b['activated_at'] ?? b['activatedAt'] ?? '') as String) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return tsB.compareTo(tsA);
      }

      aAds.sort(_dateDesc);
      bAds.sort(_dateDesc);
      cAds.sort(_dateDesc);
      dAds.sort(_dateDesc);
      eAds.sort(_dateDesc);
      fAds.sort(_dateDesc);

      // ③ 합치기: A 먼저, 그다음 B, 그다음 C
      final seen = <String>{};
      final ordered = <Map<String, dynamic>>[];

      for (final ad in [...aAds, ...bAds, ...cAds, ...dAds, ...eAds, ...fAds]) {
        final key = '${ad['userId']}'; // ✅ userId 로 dedup
        if (seen.add(key)) ordered.add(ad);
      }
      if (!mounted) return;

      setState(() {
        _ads
          ..clear()
          ..addAll(ordered);
      });
      debugPrint('▶ ads length = ${_ads.length}');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      } else {
        _loading = false;
      }
    }
  }

  /// 단일 광고 카드
  Widget _buildAdCard(Map<String, dynamic> user, int index, String adType) {
    // ★ adType 전달
    final adType = user['adType'] as String; // 'A'~'F'
    final userId = user['userId'];
    /* ───────── 새 카드 레이아웃 ───────── */
    final imgUrl =
        (user['images'] as List?)?.isNotEmpty == true ? user['images'][0] : '';

    final age = _calcAge(user['birthdate']);
    const double h = 380; // 카드 높이

    return InkWell(
      // ① 터치 감지
      onTap: () {
        debugPrint('[CARD-TAP] adType=${user['adType']} '
            'userId=${user['userId']} corpId=$_corpId');

        if (_corpId == null || _corpId!.isEmpty) {
          debugPrint('[ERROR] corpId is null - cannot open match page');
          return;
        }

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchUserCardFromCorp(
              userData: user,
              matchScore: user['matchScore'] ?? {},
              userId: '${user['userId']}',
              corpId: _corpId!, // ✅ state 값 그대로 전달
              allUsers: _ads,
              currentIndex: index,
              onLike: (liked) => setState(() => user['isLiked'] = liked),
              summaryText: user['summary'] ?? '',
              item: user,
              adType: user['adType'] as String, viewerId: '',
              /* ② 선택 파라미터(isLiked, corpShortformUrl)는 필요 시 전달 */
              // isLiked: false,
              // corpShortformUrl: user['corpUrl'],
            ),
          ),
        ).then((result) {
          if (result == null) return; // 아무 결과 없음

          // ▶ 지원 완료 → 전체 리스트 새로고침
          if (result is Map && result['applied'] == true) {
            debugPrint('[ADS] apply done → reload ads');
            _fetchAds();
            return;
          }

          // ▶ 좋아요 토글 → 해당 카드만 즉시 갱신
          if (result is Map && result.containsKey('liked')) {
            debugPrint('[ADS] like toggle index=$index → ${result['liked']}');
            setState(() => _ads[index]['isLiked'] = result['liked']);
          }
        });
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          /* ── ① 실제 카드 ────────────────────────────── */
          Container(
            width: 180,
            height: h,
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
              // ✨ 2-단(레이어) 그림자 → 입체감 ↑
              boxShadow: [
                // 부드러운 베이스 그림자
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  spreadRadius: 1,
                  offset: const Offset(0, 4),
                ),
                // 짧고 진한 코어 그림자
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 16,
                  spreadRadius: 0,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                /* ── 상단 1/3 : 유저 프로필 이미지 ── */
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                  child: SizedBox(
                    height: 250,
                    width: double.infinity,
                    child: imgUrl.isNotEmpty
                        ? Image.network(imgUrl, fit: BoxFit.cover)
                        : Image.asset('assets/no_image.png', fit: BoxFit.cover),
                  ),
                ),

                /* ── 하단 2/3 : 이름·주소·생년·직무·근무형태 ── */
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user['userName'] ?? '이름 없음',
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.black),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on,
                                size: 14, color: Colors.blue),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                user['address'] ?? '주소 없음',
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.black),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.cake,
                                size: 14, color: Colors.pink),
                            const SizedBox(width: 2),
                            Text(
                              age > 0 ? '$age세' : '생년월일 없음',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.work,
                                size: 14, color: Colors.orange),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                (user['jobs'] as List?)?.join(', ') ??
                                    '직무 정보 없음',
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.black),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.schedule,
                                size: 14, color: Colors.green),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                (user['work_types'] as List?)?.join(', ') ??
                                    '근무형태 없음',
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.black),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          /* ── ② 왼쪽-상단 VIP 리본 ───────────────────────── */
          const VipRibbon(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 광고가 없거나 로딩 중이면 아무것도 렌더링하지 않음
    if (_loading || _ads.isEmpty) return const SizedBox.shrink();

    // 새 카드 레이아웃 사용 (1/2 크기)
    return SizedBox(
      height: 390, // 카드 높이 = 이미지 100 + 텍스트 + 마진
      width: 420,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        scrollDirection: Axis.horizontal,
        itemCount: _ads.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => _buildAdCard(
          _ads[i], // Map user
          i, // index
          _ads[i]['adType'] as String, // 'A' ~ 'F'
        ),
      ),
    );
  }
}
