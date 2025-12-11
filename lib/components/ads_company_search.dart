// lib/components/ads_company_search.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/maching_card/corp/match_card_user.dart';
import 'package:trustjob/components/watermarked_image.dart';
import 'dart:async';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class AdComponentSearch extends StatefulWidget {
  final String corpId; // 미래 확장용
  final String userId; // 필요하면 확장

  const AdComponentSearch(
      {Key? key, required this.corpId, required this.userId})
      : super(key: key);

  @override
  State<AdComponentSearch> createState() => _AdComponentSearchState();
}

class _AdComponentSearchState extends State<AdComponentSearch> {
  List<Map<String, dynamic>> ads = [];
  bool _loading = true;

  // ★ 자동 슬라이드 추가
  final PageController _cardPageController = PageController();
  Timer? _autoSlideTimer;
  int _currentCardIndex = 0;

  // 이미지 캐시 관련
  final Map<int, List<String>> _corpImages = {};
  final Set<int> _loadingCorpImages = {};
  final Map<int, int> _currentPage = {};
  String? _userId;


  @override
  void initState() {
    super.initState();
    _fetchAds(); // 첫 로딩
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
          '${AppConfig.apiBaseUrl}/ads/company_images?corp_id=$corpId');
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
      final url = Uri.parse('${AppConfig.apiBaseUrl}/ads/active?ad_type=$type');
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
      // ① 각각 불러오기 (서치 광고 전용)
      final aAds = await _fetchByType('SEARCH_A');
      final bAds = await _fetchByType('SEARCH_B');
      final cAds = await _fetchByType('SEARCH_C');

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

      // ③ 합치기: A → B → C (빈 슬롯은 추가하지 않음)
      final seen = <String>{};
      final ordered = <Map<String, dynamic>>[];

      // SEARCH_A 슬롯 (검색 프리미어)
      if (aAds.isNotEmpty) {
        for (final ad in aAds) {
          final key = '${ad['corpId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      }

      // SEARCH_B 슬롯 (검색 부스터)
      if (bAds.isNotEmpty) {
        for (final ad in bAds) {
          final key = '${ad['corpId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      }

      // SEARCH_C 슬롯 (검색 추천)
      if (cAds.isNotEmpty) {
        for (final ad in cAds) {
          final key = '${ad['corpId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      }

      if (!mounted) return;

      setState(() {
        ads = ordered;
        _currentCardIndex = 0;
        _loading = false; // 로딩 완료
      });
      debugPrint('▶ 슬롯형 광고 로드 완료: ads length = ${ads.length}');
      if (ads.isEmpty) {
        debugPrint('⚠️ 슬롯형 광고가 없습니다. SEARCH_A, SEARCH_B, SEARCH_C 타입의 활성화된 광고가 필요합니다.');
      }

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
        border: Border.all(color: Colors.grey.shade300, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_outlined,
            size: 48,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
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
    final corpId = '${company['corpId'] ?? company['corp_id'] ?? ''}';

    final adType = ad['adType'] ?? ''; // 'SEARCH_A', 'SEARCH_B', 'SEARCH_C'

    // 슬롯 타입에 따른 레이블 설정
    String slotLabel = '';
    Color slotColor = Colors.transparent;
    if (adType == 'SEARCH_A') {
      slotLabel = '프리미엄';
      slotColor = Colors.purple;
    } else if (adType == 'SEARCH_B') {
      slotLabel = '프라임';
      slotColor = Colors.green;
    } else if (adType == 'SEARCH_C') {
      slotLabel = '클래식';
      slotColor = Colors.blue;
    }

    // 데이터 처리 함수들 (회사 카드와 동일)
    String _asText(dynamic v) {
      if (v == null) return '-';
      if (v is List) {
        // 빈 문자열 필터링
        final filtered = v.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
        if (filtered.isEmpty) return '-';
        return filtered.join(', ');
      }
      return v.toString();
    }

    final dynamic worktypeRaw = company["corpWorkTypes"] ?? company["work_types"];
    List<String> worktypeList = [];
    if (worktypeRaw is List) {
      worktypeList = worktypeRaw.map((e) => e.toString()).toList();
    } else if (worktypeRaw is String) {
      try {
        final decoded = jsonDecode(worktypeRaw);
        if (decoded is List) {
          worktypeList = decoded.map((e) => e.toString()).toList();
        } else {
          worktypeList = [worktypeRaw];
        }
      } catch (_) {
        worktypeList = [worktypeRaw];
      }
    }
    final String worktypeText = worktypeList.join(", ");

    final nameText = company["corpName"] ?? company["name"] ?? "회사명 없음";
    final addrText = company["corpAdrees"] ?? company["address"] ?? company["corpAddress"] ?? "-";

    String _scaleLabel(String raw) {
      if (raw.isEmpty || raw == '-') return '-';
      
      // 규모 값 치환 로직
      final trimmed = raw.trim();
      
      // 쉼표로 구분된 여러 값이 있을 수 있음
      final parts = trimmed.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      
      // 각 부분을 확인하여 치환
      final has500 = parts.any((p) => p.contains('500명 이상'));
      final has300 = parts.any((p) => p.contains('300명 이상'));
      final has30 = parts.any((p) => p.contains('30명 이상'));
      final has50 = parts.any((p) => p.contains('50명 이상'));
      final has100 = parts.any((p) => p.contains('100명 이상') || p.contains('인원 수 100명 이상'));
      final has10Over = parts.any((p) => p.contains('10명 이상'));
      final has10Under = parts.any((p) => p.contains('10명 미만'));
      
      // 우선순위: 대기업 > 중견기업 > 중소기업 > 스타트업 > 업체
      if (has500) {
        return '#대기업';
      }
      
      if (has300) {
        return '#중견기업';
      }
      
      if (has30 || has50 || has100) {
        return '#중소기업';
      }
      
      if (has10Over) {
        return '#스타트업';
      }
      
      if (has10Under) {
        return '#업체';
      }
      
      // 매칭되지 않으면 원본 반환
      return raw;
    }

    String _jobFromTarget(Map<String, dynamic> data) {
      // /allcorp API는 corpJobs 키로 직종을 반환
      final rawJobs = data['corpJobs'] ?? data['jobs'];
      
      if (rawJobs == null) return '-';
      
      List<String> jobList = [];
      
      // JSON 문자열인 경우 파싱
      if (rawJobs is String) {
        try {
          final decoded = jsonDecode(rawJobs);
          if (decoded is List) {
            jobList = decoded.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
          } else if (decoded.toString().trim().isNotEmpty) {
            jobList = [decoded.toString()];
          }
        } catch (_) {
          // JSON 파싱 실패 시 쉼표로 구분된 문자열로 처리
          if (rawJobs.trim().isNotEmpty) {
            jobList = rawJobs.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          }
        }
      } else if (rawJobs is List) {
        // 이미 List인 경우
        jobList = rawJobs.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
      } else if (rawJobs.toString().trim().isNotEmpty) {
        jobList = [rawJobs.toString()];
      }
      
      // 빈 리스트인 경우
      if (jobList.isEmpty) return '-';
      
      // 텍스트와 쉼표만으로 구성된 문자열 반환
      return jobList.join(', ');
    }

    // 규모 데이터 확인 (디버깅용)
    final rawScaleValue = company["corpemployee"] ?? 
                         company["employee"] ?? 
                         company["corpEmp"] ?? 
                         company["scale"] ??
                         company["corp_employee"] ??
                         company["corpEmployee"];
    
    debugPrint('🔍 슬롯형 광고 규모 데이터: rawScaleValue=$rawScaleValue, keys=${company.keys.toList()}');
    
    final rawScale = _asText(rawScaleValue);
    debugPrint('🔍 슬롯형 광고 규모 처리 후: rawScale=$rawScale');
    
    final scaleText = _scaleLabel(rawScale);
    debugPrint('🔍 슬롯형 광고 규모 최종: scaleText=$scaleText');
    
    final jobText = _jobFromTarget(company);
    debugPrint('🔍 슬롯형 광고 직군: jobText=$jobText');

    String _salaryText(String raw) {
      if (raw.isEmpty || raw == '-') return '-';
      final trimmed = raw.trim();
      if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is List) {
            final filtered = decoded.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
            if (filtered.isEmpty) return '-';
            final joined = filtered.join(', ');
            if (joined.contains('협의')) return '회사 내규에 따라 협의';
            return joined;
          }
        } catch (_) {}
      }
      if (trimmed.contains(',')) {
        final parts = trimmed.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        if (parts.isEmpty) return '-';
        final joined = parts.join(', ');
        if (joined.contains('협의')) return '회사 내규에 따라 협의';
        return joined;
      }
      if (trimmed.isEmpty) return '-';
      if (trimmed.contains('협의')) return '회사 내규에 따라 협의';
      return trimmed;
    }

    final salaryText = _salaryText(_asText(company["salary"] ?? company["corpSalary"] ?? company["workPay"]));
    final contractText = worktypeText.isNotEmpty ? worktypeText : "-";

    return GestureDetector(
      onTap: () async {
        final prefs = await SharedPreferences.getInstance();
        final viewerId = prefs.getString('userId') ?? '';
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
          if (applied == true) {
            debugPrint('[ADS] reloading after apply…');
            _fetchAds();
          }
        });
      },
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // "프리미엄 채용 (광고ⓘ)" 레이블
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                child: const Text(
                  '프리미엄 채용 (광고ⓘ)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              ),
            ),
            // 메인 카드
            Container(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const double imageHeight = 220; // 이미지 높이
                  const double panelMaxHeight = 200; // 패널 최대 높이
                  // 이미지 + 패널 높이 합산하여 Stack의 유한 높이 보장
                  final double totalHeight = imageHeight + panelMaxHeight;
                  return Stack(
                    children: [
                      // 이미지 영역
                      SizedBox(
                        width: double.infinity,
                        height: totalHeight, // 이미지 + 패널 영역 높이
                        child: images.isNotEmpty
                            ? WatermarkedNetworkImage(
                                imageUrl: images[0],
                                fit: BoxFit.cover,
                                errorWidget: Container(
                                  color: Colors.grey[800],
                                  alignment: Alignment.center,
                                  child: Image.asset(
                                    'assets/icon_img/match/no_img_corp.png',
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Icon(Icons.image_not_supported,
                                          color: Colors.grey[400]);
                                    },
                                  ),
                                ),
                              )
                            : Container(
                                color: Colors.grey[800],
                                alignment: Alignment.center,
                                child: Image.asset(
                                  'assets/icon_img/match/no_img_corp.png',
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Icon(Icons.image_not_supported,
                                        color: Colors.grey[400]);
                                  },
                                ),
                              ),
                      ),
                      // 우측 상단 슬롯 타입 레이블
                      if (slotLabel.isNotEmpty)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: slotColor,
                              borderRadius: BorderRadius.zero, // 라운드 없음
                            ),
                            child: Text(
                              slotLabel,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      // 유리 패널
                      Positioned(
                        left: 0,
                        right: 0,
                        top: imageHeight, // 이미지 하단부터 시작
                        child: SizedBox(
                          height: panelMaxHeight,
                          width: double.infinity,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Stack(
                              children: [
                                // Google 느낌의 그라데이션 배경
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFF4285F4).withOpacity(0.5), // Google Blue
                                          Color(0xFFEA4335).withOpacity(0.4), // Google Red
                                          Color(0xFFFBBC04).withOpacity(0.5), // Google Yellow
                                          Color(0xFF34A853).withOpacity(0.4), // Google Green
                                        ],
                                        stops: const [0.0, 0.33, 0.66, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                                // 블러 레이어
                                Positioned.fill(
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                                    child: Container(
                                      color: Colors.white.withOpacity(0.1),
                                    ),
                                  ),
                                ),
                                // 글래스 패널
                                Positioned.fill(
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.35),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Row(
                children: [
                                              Expanded(
                                                child: Text(
                                                  nameText,
                                                  style: const TextStyle(
                                                    fontSize: 20,
                                                    fontWeight: FontWeight.w800,
                                                    color: Colors.white,
                                                  ),
                                                  textAlign: TextAlign.left,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                scaleText,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            addrText,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              color: Colors.white,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 10),
                                          const Text(
                                            '#채용 정보',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                                              const Text(
                                                '[직군] ',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                      Expanded(
                                                child: Text(
                                                  jobText,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    color: Colors.white,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                              const Text(
                                                '[급여] ',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                    Expanded(
                                                child: Text(
                                                  salaryText,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    color: Colors.white,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                '[형태] ',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  contractText,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    color: Colors.white,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 로딩 중일 때는 로딩 인디케이터 표시
    if (_loading) {
      return Container(
        height: 480,
        alignment: Alignment.center,
        child: SizedBox(
          width: 100,
          height: 100,
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    // 광고가 없으면 플레이스홀더 표시 (디버깅용)
    if (ads.isEmpty) {
      debugPrint('⚠️ 슬롯형 광고가 없어서 플레이스홀더를 표시합니다.');
      return Container(
        height: 480,
        alignment: Alignment.center,
        child: _buildPlaceholderCard({
          'slotName': '슬롯형 광고',
          'slotDesc': '현재 등록된 슬롯형 광고가 없습니다.\nSEARCH_A, SEARCH_B, SEARCH_C 타입의 광고를 등록해주세요.',
        }),
      );
    }

    // ★ PageView로 변경 + 자동 슬라이드
    return SizedBox(
      height: 480, // 카드 높이 + 인디케이터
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
