// lib/components/ads_user_search.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart';
import 'package:trustjob/components/vip_ribbon.dart';
import 'package:trustjob/maching_card/user/match_card_corp.dart'; // 페이지 import
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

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
  List<List<Map<String, dynamic>>> _adPages = []; // ★ 2개씩 묶은 페이지
  bool _loading = true;
  String? _corpId;

  /// userId -> 이미지 URL 리스트 캐시
  final Map<int, List<String>> _userImages = {};

  /// 로딩 중인 userId 집합(중복 요청 방지)
  final Set<int> _loadingUserImages = {};

  /// userId -> 현재 페이지 인덱스 (슬라이드 위치)
  final Map<int, int> _currentPage = {};

  // ★ 자동 슬라이드 추가
  final PageController _cardPageController = PageController();
  Timer? _autoSlideTimer;
  int _currentCardIndex = 0;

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

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _cardPageController.dispose();
    super.dispose();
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
          '${AppConfig.apiBaseUrl}/ads_user/ads/user_images?user_id=$userId');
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
          Uri.parse('${AppConfig.apiBaseUrl}/ads_user/active?ad_type=$type');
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

      // ③ 합치기: A → B → C → D → E → F (빈 슬롯은 플레이스홀더 추가)
      final seen = <String>{};
      final ordered = <Map<String, dynamic>>[];

      // SEARCH_A 슬롯
      if (aAds.isNotEmpty) {
        for (final ad in aAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      } else {
        ordered.add({
          'isPlaceholder': true,
          'adType': 'SEARCH_A',
          'slotName': '🔍 검색 프리미어A',
          'slotDesc': '현재 광고가 등록되어 있지 않습니다.',
        });
      }

      // SEARCH_B 슬롯
      if (bAds.isNotEmpty) {
        for (final ad in bAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      } else {
        ordered.add({
          'isPlaceholder': true,
          'adType': 'SEARCH_B',
          'slotName': '🔍 검색 프리미어B',
          'slotDesc': '현재 광고가 등록되어 있지 않습니다.',
        });
      }

      // SEARCH_C 슬롯
      if (cAds.isNotEmpty) {
        for (final ad in cAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      } else {
        ordered.add({
          'isPlaceholder': true,
          'adType': 'SEARCH_C',
          'slotName': '🔍 검색 부스터C',
          'slotDesc': '현재 광고가 등록되어 있지 않습니다.',
        });
      }

      // SEARCH_D 슬롯
      if (dAds.isNotEmpty) {
        for (final ad in dAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      } else {
        ordered.add({
          'isPlaceholder': true,
          'adType': 'SEARCH_D',
          'slotName': '🔍 검색 부스터D',
          'slotDesc': '현재 광고가 등록되어 있지 않습니다.',
        });
      }

      // SEARCH_E 슬롯
      if (eAds.isNotEmpty) {
        for (final ad in eAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      } else {
        ordered.add({
          'isPlaceholder': true,
          'adType': 'SEARCH_E',
          'slotName': '🔍 검색 추천E',
          'slotDesc': '현재 광고가 등록되어 있지 않습니다.',
        });
      }

      // SEARCH_F 슬롯
      if (fAds.isNotEmpty) {
        for (final ad in fAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      } else {
        ordered.add({
          'isPlaceholder': true,
          'adType': 'SEARCH_F',
          'slotName': '🔍 검색 추천F',
          'slotDesc': '현재 광고가 등록되어 있지 않습니다.',
        });
      }

      if (!mounted) return;

      // ④ 광고를 2개씩 묶어서 페이지로 그룹화
      final pages = <List<Map<String, dynamic>>>[];
      for (int i = 0; i < ordered.length; i += 2) {
        final page = <Map<String, dynamic>>[];
        page.add(ordered[i]);
        if (i + 1 < ordered.length) {
          page.add(ordered[i + 1]);
        }
        pages.add(page);
      }

      setState(() {
        _ads
          ..clear()
          ..addAll(ordered);
        _adPages = pages;
        _currentCardIndex = 0;
      });
      debugPrint('▶ ads length = ${_ads.length}, pages = ${pages.length}');

      // ★ 자동 슬라이드 타이머 시작 (페이지가 2개 이상일 때만)
      _autoSlideTimer?.cancel();
      if (pages.length > 1) {
        _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
          if (!mounted || _adPages.isEmpty) return;
          final next = (_currentCardIndex + 1) % _adPages.length;
          _cardPageController.animateToPage(
            next,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
          setState(() => _currentCardIndex = next);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      } else {
        _loading = false;
      }
    }
  }

  // ── 텍스트 아이템 빌더 (라벨 + 값) ──
  Widget _buildTextItem(String label, String? value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("$label: ",
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    fontSize: 12)),
            Expanded(
                child: Text(value ?? "-",
                    style: const TextStyle(
                        color: Colors.black,
                        fontSize: 12),
                    overflow: TextOverflow.ellipsis)),
          ],
        ),
      );

  /// 페이지 빌더 (최대 2개 광고를 가로로 배치)
  Widget _buildAdPage(List<Map<String, dynamic>> adsInPage) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: adsInPage.asMap().entries.map((entry) {
        final globalIndex = _ads.indexOf(entry.value);
        final ad = entry.value;
        return _buildAdCard(
          ad,
          globalIndex,
          ad['adType'] as String,
        );
      }).toList(),
    );
  }

  /// 빈 슬롯 플레이스홀더 카드
  Widget _buildPlaceholderCard(Map<String, dynamic> placeholder) {
    final slotName = placeholder['slotName'] ?? '광고 슬롯';
    final slotDesc = placeholder['slotDesc'] ?? '현재 비어있는 광고 슬롯입니다.';

    // 화면 크기에 맞춰 카드 너비 계산
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth / 2) - 33; // margin + border + 여유

    return Container(
      width: cardWidth,
      height: 380,
      margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              slotName,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              slotDesc,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Text(
              '📢 비어있는 슬롯',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdCard(
      Map<String, dynamic> user, int index, String adTypeParam) {
    // ★ 플레이스홀더 체크
    final isPlaceholder = user['isPlaceholder'] == true;

    if (isPlaceholder) {
      return _buildPlaceholderCard(user);
    }

    // ★ adType 전달(파라미터와 이름 충돌 방지)
    final String adType = (user['adType'] as String?) ?? adTypeParam; // 'A'~'F'
    final userId = user['userId'];
    /* ───────── 새 카드 레이아웃 ───────── */
    final List<String> initialImages =
        ((user['images'] as List?) ?? []).map((e) => e.toString()).toList();
    final age = _calcAge(user['birthdate']);
    const double h = 380; // 카드 높이

    // 화면 크기에 맞춰 카드 너비 계산
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth / 2) - 31; // margin + border + 여유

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
            width: cardWidth,
            height: h,
            margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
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
                          return Center(
                            child: SizedBox(
                              height: 40,
                              width: 40,
                              child: Lottie.asset(
                                'assets/lottie/loading_ui.json',
                                fit: BoxFit.contain,
                              ),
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
                                itemBuilder: (ctx, i) {
                                  // 레티나 디스플레이 최적화
                                  final dpr = MediaQuery.of(ctx).devicePixelRatio;
                                  final memWidth = (cardWidth * dpr).round();
                                  final memHeight = (250 * dpr).round();

                                  return CachedNetworkImage(
                                    imageUrl: urls[i],
                                    fit: BoxFit.cover,
                                    memCacheWidth: memWidth,
                                    memCacheHeight: memHeight,
                                    filterQuality: FilterQuality.medium,
                                    placeholder: (_, __) => Container(color: Colors.grey.shade300),
                                    errorWidget: (_, __, ___) => Container(
                                      color: Colors.grey.shade300,
                                      alignment: Alignment.center,
                                      child: const Icon(Icons.image_not_supported, size: 40),
                                    ),
                                  );
                                },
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
                        // 나이
                        _buildTextItem("🎂 나이", age > 0 ? '$age세' : null),
                        // 구직 직종
                        _buildTextItem("💼 구직 직종",
                            (user['jobs'] as List?)?.join(', ')),
                        // 구직 타입 (근무형태)
                        _buildTextItem("🧭 구직 타입",
                            (user['work_types'] as List?)?.join(', ')),
                        // 직무경험
                        _buildTextItem("📊 직무경험",
                            user['job_experience']?.toString()),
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
    if (_loading || _adPages.isEmpty) return const SizedBox.shrink();

    // ★ PageView로 변경 + 자동 슬라이드 (2개씩 가로 배치)
    return SizedBox(
      height: 400, // 카드 높이 + 인디케이터
      child: Stack(
        children: [
          PageView.builder(
            controller: _cardPageController,
            onPageChanged: (i) => setState(() => _currentCardIndex = i),
            itemCount: _adPages.length,
            itemBuilder: (_, i) => Center(
              child: _buildAdPage(_adPages[i]),
            ),
          ),
          // 페이지 인디케이터 (우측 하단)
          if (_adPages.length > 1)
            Positioned(
              right: 16,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_currentCardIndex + 1} / ${_adPages.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
