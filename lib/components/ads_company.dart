// lib/components/ads_company.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/components/vip_ribbon.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/maching_card/corp/match_card_user.dart';
import 'dart:async';

class AdComponent extends StatefulWidget {
  final String corpId; // 미래 확장용
  final String userId; // 필요하면 확장

  const AdComponent({Key? key, required this.corpId, required this.userId})
      : super(key: key);

  @override
  State<AdComponent> createState() => _AdComponentState();
}

class _AdComponentState extends State<AdComponent> {
  List<Map<String, dynamic>> ads = [];
  bool _loading = true;
  String? _userId; // 로그인한 유저(id)
  // 전체 이미지 캐시: corpId -> [urls...]
  final Map<int, List<String>> _corpImages = {};
  // 중복 호출 방지
  final Set<int> _loadingCorpImages = {};
  // 슬라이드 위치: corpId -> index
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
    _fetchAds(); // 첫 로딩
    _loadUserId(); // ★ 추가
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _cardPageController.dispose();
    super.dispose();
  }

  Future<List<String>> _fetchCompanyImages(int corpId) async {
    // 캐시 히트
    if (_corpImages.containsKey(corpId)) return _corpImages[corpId]!;
    if (_loadingCorpImages.contains(corpId)) return const [];
    _loadingCorpImages.add(corpId);
    try {
      final uri = Uri.parse(
          'https://api.itlab.io.kr/ads/company_images?corp_id=$corpId');
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode != 200) return const [];
      final decoded = json.decode(res.body);
      final List images = (decoded is Map && decoded['images'] is List)
          ? decoded['images'] as List
          : <dynamic>[];
      final urls = images
          .map((e) => e?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .cast<String>()
          .toList();
      _corpImages[corpId] = urls;
      _currentPage.putIfAbsent(corpId, () => 0);
      return urls;
    } catch (_) {
      return const [];
    } finally {
      _loadingCorpImages.remove(corpId);
    }
  }

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _userId = prefs.getString('userId'));
  }

  Future<List<Map<String, dynamic>>> _fetchByType(String type) async {
    try {
      final url = Uri.parse('https://api.itlab.io.kr/ads/active?ad_type=$type');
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

      // ② 각 리스트 안에서 activated_at 내림차순 정렬
      int _dateDesc(a, b) {
        final tsA = DateTime.tryParse(
                (a['activated_at'] ?? a['activatedAt'] ?? '') as String) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final tsB = DateTime.tryParse(
                (b['activated_at'] ?? b['activatedAt'] ?? '') as String) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final tsC = DateTime.tryParse(
                (b['activated_at'] ?? b['activatedAt'] ?? '') as String) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return tsB.compareTo(tsA);
      }

      aAds.sort(_dateDesc);
      bAds.sort(_dateDesc);
      cAds.sort(_dateDesc);

      // ③ 합치기: A 먼저, 그다음 B, 그다음 C (빈 슬롯은 플레이스홀더 추가)
      final seen = <String>{};
      final ordered = <Map<String, dynamic>>[];

      // A 슬롯 (프론티어)
      if (aAds.isNotEmpty) {
        for (final ad in aAds) {
          final key = '${ad['corpId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      } else {
        // 빈 슬롯 플레이스홀더
        ordered.add({
          'isPlaceholder': true,
          'adType': 'A',
          'slotName': '🚀 프론티어 광고',
          'slotDesc': '현재 광고가 등록되어 있지 않습니다.',
        });
      }

      // B 슬롯 (프라임)
      if (bAds.isNotEmpty) {
        for (final ad in bAds) {
          final key = '${ad['corpId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      } else {
        ordered.add({
          'isPlaceholder': true,
          'adType': 'B',
          'slotName': '💎 프라임 광고',
          'slotDesc': '현재 광고가 등록되어 있지 않습니다.',
        });
      }

      // C 슬롯 (베이직)
      if (cAds.isNotEmpty) {
        for (final ad in cAds) {
          final key = '${ad['corpId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      } else {
        ordered.add({
          'isPlaceholder': true,
          'adType': 'C',
          'slotName': '🌟 베이직 광고',
          'slotDesc': '현재 광고가 등록되어 있지 않습니다.',
        });
      }

      if (!mounted) return;

      // ★ 디버그: 급여 데이터 확인
      if (ordered.isNotEmpty) {
        debugPrint('📊 광고 데이터 샘플: ${ordered[0]}');
        debugPrint(
            '급여 필드들: salary=${ordered[0]['salary']}, corpSalary=${ordered[0]['corpSalary']}, workPay=${ordered[0]['workPay']}');
      }

      setState(() {
        ads = ordered;
        _currentCardIndex = 0;
      });
      debugPrint('▶ ads length = ${ads.length}');

      // ★ 자동 슬라이드 타이머 시작 (광고가 2개 이상일 때만)
      _autoSlideTimer?.cancel();
      if (ads.length > 1) {
        _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
          if (!mounted || ads.isEmpty) return;
          final next = (_currentCardIndex + 1) % ads.length;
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
                    style: const TextStyle(color: Colors.black, fontSize: 12),
                    overflow: TextOverflow.ellipsis)),
          ],
        ),
      );

  /// 빈 슬롯 플레이스홀더 카드
  Widget _buildPlaceholderCard(Map<String, dynamic> placeholder) {
    final cardWidth = MediaQuery.of(context).size.width - 20;
    final slotName = placeholder['slotName'] ?? '광고 슬롯';
    final slotDesc = placeholder['slotDesc'] ?? '현재 비어있는 광고 슬롯입니다.';

    return Container(
      width: cardWidth,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: Colors.grey.shade300, width: 2, style: BorderStyle.solid),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 빈 슬롯 아이콘
          Icon(
            Icons.business_outlined,
            size: 48,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          // 슬롯 이름
          Text(
            slotName,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          // 설명
          Text(
            slotDesc,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          // 안내 텍스트
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '📢 현재 비어있는 슬롯입니다',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 단일 광고 카드
  Widget _buildAdCard(Map<String, dynamic> ad, int index) {
    // ★ 플레이스홀더 체크
    final isPlaceholder = ad['isPlaceholder'] == true;

    if (isPlaceholder) {
      return _buildPlaceholderCard(ad);
    }

    final images = (ad['corp_images'] as List?)?.cast<String>() ?? [];
    final company = ad;
    final corpId = '${company['corpId'] ?? company['corp_id'] ?? ''}'; // ★ ② 대비

    final adType = ad['adType'] ?? ''; // 'A'~'F'

    final workTypeText = _formatList(company['corpWorkTypes']);
    final workPeriodText = _formatList(company['workPeriod']);

    // ① 가로 전체 폭(카테고리 카드 크기)로 변경
    final cardWidth = MediaQuery.of(context).size.width - 20; // 좌우 12px 여백
    // ─── Stack 으로 카드  리본 겹치기 ──────────────────
    return InkWell(
      // ★ 터치 감지
      onTap: () async {
        final prefs = await SharedPreferences.getInstance();
        final viewerId = prefs.getString('userId') ?? '';
        /* ② 페이지 이동 */
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchUserCardUnified(
              corpId: corpId,
              userId: viewerId,
              item: company,
              allCorps: ads,
              currentIndex: index,
              adType: adType,
            ),
          ),
        ).then((applied) {
          /* applied == true → 즉시 목록 갱신 */
          if (applied == true) {
            debugPrint('[ADS] reloading after apply…');
            _fetchAds(); // 또는 setState(()=> _ads[index]['applied']=true);
          }
        });
      },
      child: Container(
        width: cardWidth,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // ▶ 1. 실제 카드 ◀
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔽 1/2 사이즈 이미지 블록 (100 × 48 × 48)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ② 왼쪽 큰 이미지: 여러 장일 경우 슬라이드(PageView)
                      Expanded(
                        flex: 1,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: SizedBox(
                            height: 230, // 전체 높이의 2/3 (375 * 2/3 = 250)
                            child: FutureBuilder<List<String>>(
                              // 서버에서 최대 3장(corp_images)만 받은 경우가 많으므로
                              // 1장 이하일 땐 전체 이미지 지연 로딩
                              future: images.length > 1
                                  ? Future.value(images)
                                  : _fetchCompanyImages(
                                      int.tryParse(corpId) ?? 0),
                              builder: (context, snap) {
                                final urls = (snap.data ?? images);
                                if (urls.isEmpty) {
                                  return Container(
                                    color: const Color(0xFFEFEFEF),
                                    alignment: Alignment.center,
                                    child: const Icon(Icons.business, size: 40),
                                  );
                                }
                                final id = int.tryParse(corpId) ?? 0;
                                final controller = PageController(
                                  initialPage: _currentPage[id] ?? 0,
                                );
                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Expanded(
                                      child: PageView.builder(
                                        controller: controller,
                                        itemCount: urls.length,
                                        onPageChanged: (p) => setState(
                                            () => _currentPage[id] = p),
                                        itemBuilder: (_, i) => Image.network(
                                            urls[i],
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return Container(
                                                color: Colors.grey.shade300,
                                                child: Icon(
                                                  Icons.image_not_supported,
                                                  color: Colors.grey.shade500,
                                                ),
                                              );
                                            },
                                          ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: List.generate(urls.length, (i) {
                                        final active =
                                            (_currentPage[id] ?? 0) == i;
                                        return AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 200),
                                          margin: const EdgeInsets.symmetric(
                                              horizontal: 3),
                                          height: 4,
                                          width: active ? 12 : 4,
                                          decoration: BoxDecoration(
                                            color: active
                                                ? Colors.black
                                                : Colors.black26,
                                            borderRadius:
                                                BorderRadius.circular(2),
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
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // 🔽 텍스트 영역
                  Text(
                    company['corpName'] ?? '회사명 없음',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // 모집 직종
                  _buildTextItem(
                      "💼 모집 직종",
                      company['category'] ??
                          (company['corpJobs'] is List
                              ? (company['corpJobs'] as List).join(', ')
                              : company['corpJobs']?.toString())),
                  // 근무형태
                  _buildTextItem("🧭 근무 형태",
                      workTypeText.isNotEmpty ? workTypeText : null),
                  // 근무 위치
                  _buildTextItem("📍 근무 위치", company['corpAdrees']),
                  // 급여
                  _buildTextItem(
                      "💰 급여",
                      company['salary']?.toString() ??
                          company['corpSalary']?.toString() ??
                          company['workPay']?.toString()),
                ],
              ),
            ),
            // ── VIP 리본 ──────────────────────────────
            const VipRibbon(), // 필요하면 VipRibbon(label:'HOT') 등으로 재사용
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 광고가 없거나 로딩 중이면 아무것도 렌더링하지 않음
    if (_loading || ads.isEmpty) return const SizedBox.shrink();

    // ★ PageView로 변경 + 자동 슬라이드
    return SizedBox(
      height: 375, // 카드 높이 + 인디케이터 (250 * 1.5 = 375)
      child: Stack(
        children: [
          PageView.builder(
            controller: _cardPageController,
            onPageChanged: (i) => setState(() => _currentCardIndex = i),
            itemCount: ads.length,
            itemBuilder: (_, i) => Center(
              child: _buildAdCard(ads[i], i),
            ),
          ),
          // 페이지 인디케이터 (우측 하단)
          if (ads.length > 1)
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
                  '${_currentCardIndex + 1} / ${ads.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
