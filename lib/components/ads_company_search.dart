// lib/components/ads_company_search.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/maching_card/corp/match_card_user.dart';
import 'dart:async';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

// 스켈레톤 UI 위젯 (흰색 그라데이션 애니메이션)
class ShimmerSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const ShimmerSkeleton({
    Key? key,
    required this.width,
    required this.height,
    this.borderRadius,
  }) : super(key: key);

  @override
  State<ShimmerSkeleton> createState() => _ShimmerSkeletonState();
}

class _ShimmerSkeletonState extends State<ShimmerSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // NaN, infinity 방지를 위한 유효값 검증
    final validWidth = (widget.width.isFinite && widget.width > 0) ? widget.width : 100.0;
    final validHeight = (widget.height.isFinite && widget.height > 0) ? widget.height : 100.0;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: validWidth,
          height: validHeight,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
          ),
          child: ClipRRect(
            borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
            child: Container(
              width: validWidth,
              height: validHeight,
              color: Colors.grey[300],
            ),
          ),
        );
      },
    );
  }
}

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
  bool _isPaused = false; // 일시정지 상태

  // 이미지 캐시 관련
  final Map<int, List<String>> _corpImages = {};
  final Set<int> _loadingCorpImages = {};
  final Map<int, int> _currentPage = {};
  final Map<int, int> _bgImageIndex = {}; // 각 corp_id별 배경 이미지 인덱스 저장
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
      debugPrint('📸 [광고 $corpId] 이미지 ${urls.length}개 로드:');
      for (int i = 0; i < urls.length; i++) {
        debugPrint('   [$i] ${urls[i]}');
      }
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
      if (ads.length > 1 && !_isPaused) {
        _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
          if (!mounted || ads.isEmpty || _isPaused) return;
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

    final company = ad;
    final corpId = int.tryParse('${company['corpId'] ?? company['corp_id'] ?? '0'}') ?? 0;

    // FutureBuilder로 이미지 가져오기
    return FutureBuilder<List<String>>(
      future: _fetchCompanyImages(corpId),
      builder: (context, snapshot) {
        final images = snapshot.data ?? (ad['corp_images'] as List?)?.cast<String>() ?? [];
        return _buildAdCardContent(ad, images, index);
      },
    );
  }

  Widget _buildAdCardContent(Map<String, dynamic> ad, List<String> images, int index) {
    final company = ad;
    final corpId = '${company['corpId'] ?? company['corp_id'] ?? ''}';
    final corpIdInt = int.tryParse(corpId) ?? 0;

    // 배경 이미지 인덱스 결정 (최초 1회만, 이후 캐시 사용)
    if (!_bgImageIndex.containsKey(corpIdInt) && images.length >= 2) {
      _bgImageIndex[corpIdInt] = Random().nextInt(2) + 1; // 1 또는 2
      debugPrint('🎲 [슬롯형 광고 $corpId] 배경 이미지 인덱스 최초 선택: ${_bgImageIndex[corpIdInt]}');
    }
    final bgIndex = _bgImageIndex[corpIdInt] ?? 1; // 기본값 1

    // 이미지 로드 상태 디버깅
    debugPrint('🖼️ [슬롯형 광고 $corpId] 이미지 개수: ${images.length}');
    debugPrint('   좌측(메인) 사용: images[0] = ${images.isNotEmpty ? images[0] : "없음"}');
    debugPrint('   배경 사용: images[$bgIndex] = ${images.length > bgIndex ? images[bgIndex] : "없음"}');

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
    
    // 위치 정보 (원본 주소 그대로 사용)
    final locationText = (addrText != null && addrText != '-' && addrText.isNotEmpty) ? addrText : '';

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

    /// 쉼표로 구분된 문자열을 파싱하는 헬퍼 함수
    /// "/" 문자가 포함된 직군명도 정확히 파싱 (예: "앱개발,프론트엔드/백엔드,IT기획/PM")
    List<String> _parseCommaSeparatedString(String input) {
      if (input.isEmpty) return [];
      
      final List<String> result = [];
      final List<int> commaIndices = [];
      
      // 모든 쉼표의 위치를 찾기
      for (int i = 0; i < input.length; i++) {
        if (input[i] == ',') {
          commaIndices.add(i);
        }
      }
      
      if (commaIndices.isEmpty) {
        // 쉼표가 없으면 전체를 하나의 항목으로
        final trimmed = input.trim();
        if (trimmed.isNotEmpty) {
          result.add(trimmed);
        }
        return result;
      }
      
      // 첫 번째 항목 (시작부터 첫 번째 쉼표까지)
      int start = 0;
      for (final commaIndex in commaIndices) {
        final item = input.substring(start, commaIndex).trim();
        if (item.isNotEmpty) {
          result.add(item);
        }
        start = commaIndex + 1;
      }
      
      // 마지막 항목 (마지막 쉼표 이후)
      if (start < input.length) {
        final item = input.substring(start).trim();
        if (item.isNotEmpty) {
          result.add(item);
        }
      }
      
      return result;
    }

    String _jobFromTarget(Map<String, dynamic> data) {
      // /allcorp API는 corpJobs 키로 직종을 반환
      final rawJobs = data['corpJobs'] ?? data['jobs'];
      
      if (rawJobs == null) return '-';
      
      List<String> jobList = [];
      
      // JSON 문자열인 경우 파싱
      // "/" 문자가 포함된 직군명도 정확히 파싱되도록 개선
      if (rawJobs is String) {
        final trimmedRaw = rawJobs.trim();
        if (trimmedRaw.isEmpty) {
          jobList = [];
        } else {
          try {
            // JSON 배열인지 확인 (예: ["앱개발","프론트엔드/백엔드","IT기획/PM"])
            final decoded = jsonDecode(trimmedRaw);
            if (decoded is List) {
              jobList = decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
            } else {
              // JSON 객체이거나 다른 형식인 경우, 쉼표로 구분된 문자열로 처리
              jobList = _parseCommaSeparatedString(trimmedRaw);
            }
          } catch (_) {
            // JSON 파싱 실패 시 쉼표로 구분된 문자열로 처리
            jobList = _parseCommaSeparatedString(trimmedRaw);
          }
        }
      } else if (rawJobs is List) {
        // 이미 List인 경우
        jobList = rawJobs.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      } else if (rawJobs.toString().trim().isNotEmpty) {
        jobList = _parseCommaSeparatedString(rawJobs.toString().trim());
      }
      
      // 빈 리스트인 경우
      if (jobList.isEmpty) return '-';
      
      // 원본 데이터 그대로 반환 (모든 직군 표시)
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

    // 복지 데이터 확인 (work_holidays, work_benefits 각각 null이 아니면 1건씩)
    int welfareCount = 0;

    // work_holidays 확인
    final holidays = company["workHolidays"] ?? company["work_holidays"];
    if (holidays != null && holidays.toString().trim().isNotEmpty &&
        holidays.toString().toLowerCase() != 'null' && holidays.toString() != '[]') {
      welfareCount++;
      debugPrint('🎁 [슬롯형 광고 $corpId] work_holidays 있음: $holidays');
    }

    // work_benefits 확인
    final benefits = company["workBenefits"] ?? company["work_benefits"];
    if (benefits != null && benefits.toString().trim().isNotEmpty &&
        benefits.toString().toLowerCase() != 'null' && benefits.toString() != '[]') {
      welfareCount++;
      debugPrint('🎁 [슬롯형 광고 $corpId] work_benefits 있음: $benefits');
    }

    final welfareText = welfareCount >= 2 ? '#다양한 복지' : '';
    debugPrint('🎁 [슬롯형 광고 $corpId] 복지 총 $welfareCount건, 표시: "$welfareText"');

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
            // "프리미엄 채용 (광고ⓘ)" 레이블과 페이지 인디케이터, 일시정지 버튼
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 12, bottom: 0),
              child: Row(
                children: [
                  // "프리미엄 채용 (광고ⓘ)" 텍스트
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                  // 일시정지 버튼 (우측에서 두 번째)
                  if (ads.length > 1)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isPaused = !_isPaused;
                          if (_isPaused) {
                            _autoSlideTimer?.cancel();
                          } else {
                            _autoSlideTimer?.cancel();
                            _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
                              if (!mounted || ads.isEmpty || _isPaused) return;
                              final next = (_currentCardIndex + 1) % ads.length;
                              _cardPageController.animateToPage(
                                next,
                                duration: const Duration(milliseconds: 500),
                                curve: Curves.easeInOut,
                              );
                              setState(() => _currentCardIndex = next);
                            });
                          }
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          _isPaused ? Icons.play_arrow : Icons.pause,
                          color: Colors.black,
                          size: 20,
                        ),
                      ),
                    ),
                  // 페이지 인디케이터 (가장 우측)
                  if (ads.length > 1)
                    Container(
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
                ],
              ),
            ),
            // 메인 카드
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 320,
                  child: Stack(
                    children: [
                      // 블러 처리된 배경 이미지 (sub1 또는 sub2 랜덤 선택 - 페이지 진입 시 1회만)
                      Positioned.fill(
                        child: images.length > bgIndex
                            ? ImageFiltered(
                                imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3), // 블러 강도 약하게
                                child: Transform.scale(
                                  scale: 1.2, // 확대
                                  child: Image.network(
                                    images[bgIndex], // 캐시된 인덱스 사용
                                    fit: BoxFit.cover,
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) {
                                        return child;
                                      }
                                      return ShimmerSkeleton(
                                        width: double.infinity,
                                        height: double.infinity,
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) {
                                      debugPrint('❌ [슬롯형 광고] 배경 이미지 로드 실패: ${images[bgIndex]}, 에러: $error');
                                      return Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              Colors.blue.shade200,
                                              Colors.white,
                                            ],
                                          ),
                                        ),
                                        child: Center(
                                          child: Image.asset(
                                            'assets/icon_img/match/no_img_corp.png',
                                            width: 200,
                                            height: 200,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              )
                            : images.isNotEmpty
                                ? ImageFiltered(
                                    imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3), // 블러 강도 약하게
                                    child: Transform.scale(
                                      scale: 1.2, // 확대
                                      child: Image.network(
                                        images[0], // 2번째 이미지가 없으면 1번째 사용
                                        fit: BoxFit.cover,
                                        loadingBuilder: (context, child, loadingProgress) {
                                          if (loadingProgress == null) {
                                            return child;
                                          }
                                          return ShimmerSkeleton(
                                            width: double.infinity,
                                            height: double.infinity,
                                          );
                                        },
                                        errorBuilder: (context, error, stackTrace) {
                                          return Container(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                                colors: [
                                                  Colors.blue.shade200,
                                                  Colors.white,
                                                ],
                                              ),
                                            ),
                                            child: Center(
                                              child: Image.asset(
                                                'assets/icon_img/match/no_img_corp.png',
                                                width: 200,
                                                height: 200,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  )
                                : Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.blue.shade200,
                                          Colors.white,
                                        ],
                                      ),
                                    ),
                                    child: Center(
                                      child: Image.asset(
                                        'assets/icon_img/match/no_img_corp.png',
                                        width: 200,
                                        height: 200,
                                      ),
                                    ),
                                  ),
                      ),
                      // 딤드 오버레이 (30%)
                      Positioned.fill(
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.3),
                        ),
                      ),
                      // 좌측 이미지 (160x250)
                      Positioned(
                        left: 24,
                        top: 40,
                        child: Container(
                          width: 160,
                          height: 250,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: images.isNotEmpty
                                ? Image.network(
                                    images[0],
                                    fit: BoxFit.cover,
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) {
                                        debugPrint('✅ [슬롯형 광고] 메인 이미지 로드 성공: ${images[0]}');
                                        return child;
                                      }
                                      debugPrint('⏳ [슬롯형 광고] 메인 이미지 로딩 중: ${images[0]}');
                                      return ShimmerSkeleton(
                                        width: double.infinity,
                                        height: double.infinity,
                                        borderRadius: BorderRadius.circular(8),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) {
                                      debugPrint('❌ [슬롯형 광고] 메인 이미지 로드 실패: ${images[0]}, 에러: $error');
                                      return Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              Colors.blue.shade200,
                                              Colors.white,
                                            ],
                                          ),
                                        ),
                                        child: Center(
                                          child: Image.asset(
                                            'assets/icon_img/match/no_img_corp.png',
                                            width: 80,
                                            height: 80,
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                : Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.blue.shade200,
                                          Colors.white,
                                        ],
                                      ),
                                    ),
                                    child: Center(
                                      child: Image.asset(
                                        'assets/icon_img/match/no_img_corp.png',
                                        width: 80,
                                        height: 80,
                                      ),
                                    ),
                                  ),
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
                              borderRadius: BorderRadius.zero,
                            ),
                            child: Text(
                              slotLabel,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      // 우측 정보 영역
                      Positioned(
                        left: 210,
                        right: 24,
                        top: 40,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 회사명
                            Text(
                              nameText,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                            const SizedBox(height: 2),
                            // 규모와 복지
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    scaleText,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.white,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                                if (welfareText.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      welfareText,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Colors.white,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            // 위치 정보
                            if (locationText.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                locationText,
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ],
                            const SizedBox(height: 70),
                            // 채용 정보 헤더
                            const Text(
                              '#채용 정보',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            // 직군
                            Text(
                              '[직군] $jobText',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                            // 급여
                            Text(
                              '[급여] $salaryText',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                            // 형태
                            Text(
                              '[형태] $contractText',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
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
    
    // 광고가 없으면 미노출
    if (ads.isEmpty) {
      return const SizedBox.shrink();
    }

    // ★ PageView로 변경 + 자동 슬라이드
    return SizedBox(
      height: 400, // 카드 높이 + 인디케이터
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
        ],
      ),
    );
  }
}
