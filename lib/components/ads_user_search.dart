// lib/components/ads_user_search.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/components/vip_ribbon.dart';
import 'package:trustjob/match_card_corp.dart'; // 페이지 import
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

class AdComponentUserSearch extends StatefulWidget {
  final String userId; // 필요하면 확장
  final String corpId;
  const AdComponentUserSearch({Key? key, required this.userId, required this.corpId})
      : super(key: key);

  @override
  State<AdComponentUserSearch> createState() => _AdComponentUserSearchState();
}

class _AdComponentUserSearchState extends State<AdComponentUserSearch> {
  final List<Map<String, dynamic>> _ads = [];
  bool _loading = true;
  String? _corpId;

  /// userId -> 이미지 URL 리스트 캐시
  final Map<int, List<String>> _userImages = {};

  /// 로딩 중인 userId 집합(중복 요청 방지)
  final Set<int> _loadingUserImages = {};

  /// userId -> 현재 페이지 인덱스 (슬라이드 위치)
  final Map<int, int> _currentPage = {};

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
    _corpId = widget.corpId; // 우선 위젯 값 사용
    _fetchAds(); // 첫 로딩
    _loadCorpId(); // (옵션) 비어있을 때만 보강
  }

  Future<List<String>> _fetchUserImages(int userId) async {
    // 캐시 히트
    if (_userImages.containsKey(userId)) {
      return _userImages[userId]!;
    }
    // 중복 호출 방지
    if (_loadingUserImages.contains(userId)) {
      return const [];
    }
    _loadingUserImages.add(userId);
    try {
      final uri = Uri.parse(
          'https://api.itlab.io.kr/ads_user/ads/user_images?user_id=$userId');
      final res = await http.get(uri);
      if (res.statusCode != 200) return const [];
      final decoded = json.decode(res.body);
      List<String> urls = [];
      // ① { images: [...] } 형태
      if (decoded is Map && decoded['images'] is List) {
        urls = (decoded['images'] as List)
            .map((e) {
              if (e is String) return e;
              if (e is Map) {
                return (e['compressed_s3_url'] ?? e['s3_url'] ?? e['url'] ?? '')
                    as String;
              }
              return '';
            })
            .where((s) => s.isNotEmpty)
            .cast<String>()
            .toList();
      }
      // ② 리스트 루트 형태
      else if (decoded is List) {
        urls = decoded
            .map((e) {
              if (e is String) return e;
              if (e is Map) {
                return (e['compressed_s3_url'] ?? e['s3_url'] ?? e['url'] ?? '')
                    as String;
              }
              return '';
            })
            .where((s) => s.isNotEmpty)
            .cast<String>()
            .toList();
      }
      _userImages[userId] = urls;
      // 기본 페이지 0
      _currentPage.putIfAbsent(userId, () => 0);
      return urls;
    } catch (_) {
      return const [];
    } finally {
      _loadingUserImages.remove(userId);
    }
  }

  Future<void> _loadCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('corpId');
    if ((_corpId ?? '').isEmpty && saved != null) {
      setState(() => _corpId = saved);
    }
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
          Uri.parse('https://api.itlab.io.kr/ads_user/active?ad_type=$type');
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
      // ① 병렬 로딩 (서치 광고 전용)
      final results = await Future.wait([
        _fetchByType('SEARCH_A'),
        _fetchByType('SEARCH_B'),
        _fetchByType('SEARCH_C'),
        _fetchByType('SEARCH_D'),
        _fetchByType('SEARCH_E'),
        _fetchByType('SEARCH_F'),
      ]);
      final aAds = results[0];
      final bAds = results[1];
      final cAds = results[2];
      final dAds = results[3];
      final eAds = results[4];
      final fAds = results[5];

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

  Widget _buildAdCard(
      Map<String, dynamic> user, int index, String adTypeParam) {
    // ★ adType 전달(파라미터와 이름 충돌 방지)
    final String adType = (user['adType'] as String?) ?? adTypeParam; // 'A'~'F'
    final userId = user['userId'];
    /* ───────── 새 카드 레이아웃 ───────── */
    final List<String> initialImages =
        ((user['images'] as List?) ?? []).map((e) => e.toString()).toList();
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
                  color: Color.fromARGB(60, 0, 0, 0),
                  blurRadius: 15,
                  offset: Offset(0, 0),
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
                    child: FutureBuilder<List<String>>(
                      // 이미지가 1장 이하면 서버에서 전체 이미지 추가로 로딩
                      future: initialImages.length > 1
                          ? Future.value(initialImages)
                          : _fetchUserImages((userId is int)
                              ? userId
                              : int.tryParse(userId.toString()) ?? 0),
                      builder: (context, snap) {
                        final urls = (snap.data ?? initialImages);
                        if (urls.isEmpty &&
                            snap.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        }
                        if (urls.isEmpty) {
                          return Image.asset('assets/no_image.png',
                              fit: BoxFit.cover);
                        }
                        final int uid = (userId is int)
                            ? userId
                            : int.tryParse(userId.toString()) ?? 0;
                        final controller = PageController(
                          initialPage: _currentPage[uid] ?? 0,
                        );
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Expanded(
                              child: PageView.builder(
                                controller: controller,
                                itemCount: urls.length,
                                onPageChanged: (p) =>
                                    setState(() => _currentPage[uid] = p),
                                itemBuilder: (_, i) =>
                                    Image.network(urls[i], fit: BoxFit.cover),
                              ),
                            ),
                            const SizedBox(height: 8),
                            // 도트 인디케이터
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(urls.length, (i) {
                                final active = (_currentPage[uid] ?? 0) == i;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  height: 6,
                                  width: active ? 14 : 6,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? Colors.black
                                        : const Color(0xFFBDBDBD),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                );
                              }),
                            ),
                          ],
                        );
                      },
                    ),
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

          /* ── ② 왼쪽-상단 검색추천 리본 ───────────────────────── */
          const VipRibbon(label: '검색추천'),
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
      height: 390, // 카드 높이 = 이미지 100  텍스트  마진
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
