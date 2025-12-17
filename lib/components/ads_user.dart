// lib/components/ads_user.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'dart:math';
import 'package:trustjob/maching_card/user/match_card_corp.dart'; // 페이지 import
import 'package:shared_preferences/shared_preferences.dart';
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // width와 height가 유효한 값인지 확인 (NaN, infinity 체크)
        final validWidth = widget.width.isFinite && widget.width > 0 
            ? widget.width 
            : 100.0; // 기본값
        final validHeight = widget.height.isFinite && widget.height > 0 
            ? widget.height 
            : 100.0; // 기본값
        
        return Container(
          width: widget.width.isFinite ? widget.width : double.infinity,
          height: widget.height.isFinite ? widget.height : double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
          ),
          child: ClipRRect(
            borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
            child: Stack(
              children: [
                // 배경 (회색)
                Container(
                  width: widget.width.isFinite ? widget.width : double.infinity,
                  height: widget.height.isFinite ? widget.height : double.infinity,
                  color: Colors.grey[300],
                ),
                // 흰색 그라데이션이 좌측에서 우측으로 흘러가는 효과
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(
                      (validWidth * 2) * _controller.value - validWidth,
                      0,
                    ),
                    child: Container(
                      width: validWidth * 0.6,
                      height: validHeight,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.transparent,
                            Colors.white.withOpacity(0.6),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.5, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class AdComponentUser extends StatefulWidget {
  final String userId; // 필요하면 확장
  final String corpId;
  const AdComponentUser({Key? key, required this.userId, required this.corpId})
      : super(key: key);

  @override
  State<AdComponentUser> createState() => _AdComponentUserState();
}

class _AdComponentUserState extends State<AdComponentUser> {
  List<Map<String, dynamic>> ads = [];
  bool _loading = true;
  String? _corpId;

  // ★ 자동 슬라이드 추가
  final PageController _cardPageController = PageController();
  Timer? _autoSlideTimer;
  int _currentCardIndex = 0;
  bool _isPaused = false; // 일시정지 상태

  // 이미지 캐시 관련
  final Map<int, List<String>> _userImages = {};
  final Set<int> _loadingUserImages = {};
  final Map<int, int> _bgImageIndex = {}; // 각 user_id별 배경 이미지 인덱스 저장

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
    if (_userImages.containsKey(userId)) return _userImages[userId]!;
    if (_loadingUserImages.contains(userId)) return const [];
    _loadingUserImages.add(userId);
    try {
      final uri = Uri.parse(
          '${AppConfig.apiBaseUrl}/ads_user/ads/user_images?user_id=$userId');
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode != 200) return const [];
      final decoded = json.decode(res.body);
      final List images = (decoded is Map && decoded['images'] is List)
          ? decoded['images'] as List
          : <dynamic>[];
      final urls = images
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
      _userImages[userId] = urls;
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
        return [];
      }
      final jsonRes = jsonDecode(res.body);
      if (jsonRes is! Map || jsonRes['success'] != true) return [];

      // ad_type 필드 주입 → 이후 정렬에 사용
      return List<Map<String, dynamic>>.from(jsonRes['data'] ?? [])
          .map((e) => {...e, 'adType': type})
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> _fetchAds() async {
    try {
      // ① 병렬 로딩
      final results = await Future.wait([
        _fetchByType('A'),
        _fetchByType('B'),
        _fetchByType('C'),
        _fetchByType('D'),
        _fetchByType('E'),
        _fetchByType('F'),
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

      // ③ 합치기: A → B → C → D → E → F (빈 슬롯은 제외)
      final seen = <String>{};
      final ordered = <Map<String, dynamic>>[];

      // A 슬롯 (탑 쇼케이스A)
      if (aAds.isNotEmpty) {
        for (final ad in aAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      }

      // B 슬롯
      if (bAds.isNotEmpty) {
        for (final ad in bAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      }

      // C 슬롯
      if (cAds.isNotEmpty) {
        for (final ad in cAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      }

      // D 슬롯
      if (dAds.isNotEmpty) {
        for (final ad in dAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      }

      // E 슬롯
      if (eAds.isNotEmpty) {
        for (final ad in eAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      }

      // F 슬롯
      if (fAds.isNotEmpty) {
        for (final ad in fAds) {
          final key = '${ad['userId']}';
          if (seen.add(key)) ordered.add(ad);
        }
      }

      if (!mounted) return;

      // 플레이스홀더 제거 (빈 슬롯은 표시하지 않음)
      final filteredAds = ordered.where((ad) => ad['isPlaceholder'] != true).toList();
      
      setState(() {
        ads = filteredAds;
        _currentCardIndex = 0;
        _loading = false; // 로딩 완료
      });
      if (ads.isEmpty) {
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

    final user = ad;
    final userId = int.tryParse('${user['userId'] ?? user['user_id'] ?? '0'}') ?? 0;

    // FutureBuilder로 이미지 가져오기
    return FutureBuilder<List<String>>(
      future: _fetchUserImages(userId),
      builder: (context, snapshot) {
        final images = snapshot.data ?? (ad['images'] as List?)?.cast<String>() ?? [];
        return _buildAdCardContent(ad, images, index);
      },
    );
  }

  Widget _buildAdCardContent(Map<String, dynamic> ad, List<String> images, int index) {
    final user = ad;
    final userId = '${user['userId'] ?? user['user_id'] ?? ''}';
    final userIdInt = int.tryParse(userId) ?? 0;

    // 배경 이미지 인덱스 결정 (최초 1회만, 이후 캐시 사용)
    if (!_bgImageIndex.containsKey(userIdInt) && images.length >= 2) {
      _bgImageIndex[userIdInt] = Random().nextInt(2) + 1; // 1 또는 2
    }
    final bgIndex = _bgImageIndex[userIdInt] ?? 1; // 기본값 1

    final adTypeRaw = ad['adType'] ?? ''; // 'A', 'B', 'C', 'D', 'E', 'F'
    final adType = adTypeRaw.toString().trim().toUpperCase();
    
    // 슬롯 타입에 따른 레이블 설정
    // 프리미엄: A, B
    // 프라임: C, D
    // 클래식: E, F
    String slotLabel = '';
    Color slotColor = Colors.transparent;
    if (adType == 'A' || adType == 'B') {
      slotLabel = '프리미엄';
      slotColor = Colors.purple;
    } else if (adType == 'C' || adType == 'D') {
      slotLabel = '프라임';
      slotColor = Colors.green;
    } else if (adType == 'E' || adType == 'F') {
      slotLabel = '클래식';
      slotColor = Colors.blue;
    }

    // 데이터 처리 함수들 (ads_user_search.dart와 동일)
    String _asText(dynamic v) {
      if (v == null) return '-';
      if (v is List) {
        final filtered = v.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
        if (filtered.isEmpty) return '-';
        return filtered.join(', ');
      }
      return v.toString();
    }

    // 이름 처리: 첫 글자만 노출, 나머지는 **
    String _formatName(String? name) {
      if (name == null || name.isEmpty) return '이름 없음';
      if (name.length == 1) return '$name＊';
      return '${name[0]}${'＊' * (name.length - 1)}';
    }

    // 나이 계산
    final birthdateRaw = user['birthdate'];
    final age = _calcAge(birthdateRaw is String ? birthdateRaw : (birthdateRaw?.toString() ?? ''));
    final nameRaw = user['userName'] ?? user['name'];
    final nameText = _formatName(nameRaw is String ? nameRaw : (nameRaw?.toString()));
    final nameWithAge = age > 0 ? '$nameText($age)' : nameText;

    // 위치 처리: 앞 2글자만 노출 (예: 서울 송파구 → 서울)
    String _formatLocation(String? location) {
      if (location == null || location.isEmpty) return '';
      final trimmed = location.trim();
      if (trimmed.length >= 2) {
        return trimmed.substring(0, 2);
      }
      return trimmed;
    }

    final locationRaw = user['address'] ?? user['locations'] ?? '';
    final locationText = _formatLocation(locationRaw is String ? locationRaw : (locationRaw?.toString()));

    // 성별 처리: 0이면 남자, 1이면 여자
    String _formatGender(dynamic gender) {
      if (gender == null) return '';
      int genderValue;
      if (gender is int) {
        genderValue = gender;
      } else if (gender is String) {
        genderValue = int.tryParse(gender) ?? -1;
      } else {
        return '';
      }
      if (genderValue == 0) return '남자';
      if (genderValue == 1) return '여자';
      return '';
    }

    final genderText = _formatGender(user['gender']);

    // 국적 처리: 0이면 대한민국, 1이면 외국인
    String _formatNationality(dynamic nationality) {
      if (nationality == null) return '';
      int nationalityValue;
      if (nationality is int) {
        nationalityValue = nationality;
      } else if (nationality is String) {
        nationalityValue = int.tryParse(nationality) ?? -1;
      } else {
        return '';
      }
      if (nationalityValue == 0) return '대한민국';
      if (nationalityValue == 1) return '외국인';
      return '';
    }

    final nationalityText = _formatNationality(user['nationality']);

    // 최종 학력 처리: #level(state) 형식
    String _formatEducation(dynamic education) {
      if (education == null) return '';
      
      // user_education 배열에서 최종 학력 확인
      if (education is List && education.isNotEmpty) {
        final latestEducation = education[0];
        
        if (latestEducation is Map) {
          final level = latestEducation['level']?.toString() ?? '';
          final state = latestEducation['state']?.toString() ?? '';
          
          if (level.isNotEmpty) {
            if (state.isNotEmpty) {
              return '$level($state)';
            } else {
              return level;
            }
          }
        }
      }
      return '';
    }

    // 여러 키 확인: user_education, education
    final educationText = _formatEducation(user['user_education'] ?? user['education']);

    // 직종 처리: 상위 항목 제거, 하위 항목만 표시
    String _jobFromTarget(Map<String, dynamic> data) {
      final rawJobs = data['jobs'];
      if (rawJobs == null) return '-';
      
      List<String> jobList = [];
      if (rawJobs is String) {
        try {
          final decoded = jsonDecode(rawJobs);
          if (decoded is List) {
            jobList = decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
          } else {
            jobList = rawJobs.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          }
        } catch (_) {
          jobList = rawJobs.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        }
      } else if (rawJobs is List) {
        jobList = rawJobs.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      }
      
      if (jobList.isEmpty) return '-';
      
      // 상위 항목 목록
      final parentCategories = [
        '서비스직', '사무직', '생산/기술직', 'IT/개발', '디자인', '영업/판매',
        '건설/건축', '의료/보건', '교육', '미디어', '전문직', '기타'
      ];
      
      // 각 직종에서 상위 항목 제거 처리
      final List<String> filteredJobs = [];
      for (final job in jobList) {
        // 1. 정확히 상위 항목과 일치하는 경우 제거
        if (parentCategories.contains(job)) {
          continue;
        }
        
        // 2. "상위항목 하위항목" 형식인 경우 하위 항목만 추출
        bool foundParent = false;
        for (final parent in parentCategories) {
          if (job.startsWith('$parent ')) {
            final childJob = job.substring(parent.length + 1).trim();
            if (childJob.isNotEmpty) {
              filteredJobs.add(childJob);
              foundParent = true;
              break;
            }
          }
        }
        
        // 3. 상위 항목이 포함되지 않은 경우 그대로 추가
        if (!foundParent) {
          filteredJobs.add(job);
        }
      }
      
      if (filteredJobs.isEmpty) return '-';
      return filteredJobs.join(', ');
    }

    final jobText = _jobFromTarget(user);

    // 급여 처리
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

    final salaryText = _salaryText(_asText(user['pay'] ?? user['salary']));

    // 근무형태 처리
    final dynamic worktypeRaw = user["work_types"] ?? user["workTypes"];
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
    final String workTypeText = worktypeList.join(", ");

    // 경력 처리: task(company) duration 형식, duration은 년차로 계산
    String _careerText(dynamic careerRaw) {
      // career 필드를 먼저 확인 (백엔드에서 user_career 테이블 데이터)
      dynamic careerData = user['career'];
      
      // career가 없으면 job_experience 확인 (user_keywords 테이블 데이터)
      if (careerData == null || (careerData is List && careerData.isEmpty)) {
        careerData = user['job_experience'];
      }
      
      // 둘 다 없으면 파라미터로 받은 값 확인
      if (careerData == null || (careerData is List && careerData.isEmpty)) {
        careerData = careerRaw;
      }
      
      if (careerData == null) return '신입';
      
      List<Map<String, dynamic>> careerList = [];
      
      if (careerData is List) {
        careerList = careerData.map((e) {
          if (e is Map) return Map<String, dynamic>.from(e);
          return <String, dynamic>{};
        }).where((e) => e.isNotEmpty).toList();
      } else if (careerData is String && careerData.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(careerData);
          if (decoded is List) {
            careerList = decoded.map((e) {
              if (e is Map) return Map<String, dynamic>.from(e);
              return <String, dynamic>{};
            }).where((e) => e.isNotEmpty).toList();
          }
        } catch (_) {}
      }
      
      if (careerList.isEmpty) return '신입';
      
      // 각 경력 항목을 "task(company) duration" 형식으로 변환
      final List<String> formattedCareers = [];
      
      for (final career in careerList) {
        final task = career['task']?.toString() ?? '';
        final company = career['company']?.toString() ?? '';
        final duration = career['duration']?.toString() ?? '';
        
        if (task.isEmpty && company.isEmpty) continue;
        
        // duration에서 년차 계산
        String durationText = '';
        if (duration.isNotEmpty && duration != '-') {
          try {
            // "2019-03-02 ~ 재직중" 또는 "2019-03-02 ~ 2023-05-15" 형식 파싱
            final parts = duration.split('~');
            if (parts.length == 2) {
              final startStr = parts[0].trim();
              final endStr = parts[1].trim();
              
              DateTime? startDate;
              DateTime? endDate;
              
              // 시작일 파싱
              try {
                startDate = DateTime.parse(startStr);
              } catch (_) {
                // "2019. 03. 02" 형식도 처리
                try {
                  final formatted = startStr.replaceAll('. ', '-').replaceAll('.', '');
                  startDate = DateTime.parse(formatted);
                } catch (_) {}
              }
              
              // 종료일 파싱 (재직중이면 현재 날짜)
              if (endStr.contains('재직') || endStr.contains('재직중') || endStr.contains('재직 중')) {
                endDate = DateTime.now();
              } else {
                try {
                  endDate = DateTime.parse(endStr);
                } catch (_) {
                  try {
                    final formatted = endStr.replaceAll('. ', '-').replaceAll('.', '');
                    endDate = DateTime.parse(formatted);
                  } catch (_) {}
                }
              }
              
              if (startDate != null && endDate != null) {
                // 년차 계산: 종료일 - 시작일
                final difference = endDate.difference(startDate);
                final totalDays = difference.inDays;
                
                // 년으로 계산 (365일 기준, 반올림)
                final totalYears = (totalDays / 365.0).round();
                
                if (totalYears < 0) {
                  durationText = '0년';
                } else {
                  durationText = '$totalYears년';
                }
              }
            }
          } catch (_) {
            durationText = duration;
          }
        }
        
        // "task(company) duration" 형식으로 조합
        String careerText = '';
        if (task.isNotEmpty && company.isNotEmpty) {
          careerText = '$task($company)';
        } else if (task.isNotEmpty) {
          careerText = task;
        } else if (company.isNotEmpty) {
          careerText = company;
        }
        
        if (durationText.isNotEmpty) {
          careerText = '$careerText $durationText';
        }
        
        if (careerText.isNotEmpty) {
          formattedCareers.add(careerText);
        }
      }
      
      if (formattedCareers.isEmpty) return '신입';
      return formattedCareers.join(', ');
    }

    final careerText = _careerText(user['career'] ?? user['job_experience']);

    return GestureDetector(
      onTap: () async {
        // userId가 없으면 이동 불가
        if (userIdInt == 0) {
          return;
        }

        // corpId가 없어도 빈 문자열로 처리하여 페이지 이동 가능하도록 수정
        final corpIdForNavigation = _corpId ?? '';

        // ✅ userId로 직접 유저 상세 정보 가져오기
        Map<String, dynamic> fullUserData = user; // 기본값은 광고 데이터
        Map<String, dynamic> fullMatchScore = user['matchScore'] ?? {}; // 기본값은 광고 데이터의 matchScore
        
        try {
          
          // InquireUser API로 유저 상세 정보 가져오기
          final url = Uri.parse('${AppConfig.apiBaseUrl}/InquireUser/$userId');
          final response = await http.get(url);
          
          if (response.statusCode == 200) {
            final jsonResult = jsonDecode(response.body);
            if (jsonResult['success'] == true && jsonResult['data'] != null) {
              final data = jsonResult['data'] as Map<String, dynamic>;
              final users = data['users'] as Map<String, dynamic>? ?? {};
              final userEducation = data['user_education'] as List? ?? [];
              final userCareer = data['user_career'] as List? ?? [];
              final jobPreferences = data['job_preferences'] as Map<String, dynamic>? ?? {};
              final userKeywords = data['user_keywords'] as Map<String, dynamic>? ?? {};
              final userFiles = data['user_files'] as List? ?? [];
              
              // 이미지 URL 추출 (user_files에서 image 타입만)
              final imageFiles = userFiles.where((f) => f['file_type'] == 'image').toList();
              final imageUrls = imageFiles.map((f) => f['compressed_s3_url'] ?? f['original_s3_url'] ?? '').where((url) => url.isNotEmpty).toList();
              
              
              // match_card_corp 형식으로 변환
              fullUserData = Map<String, dynamic>.from(user);
              fullUserData.addAll({
                'userId': userId,
                'userName': users['name'] ?? user['userName'],
                'birthdate': users['birthdate'] ?? user['birthdate'],
                'gender': users['gender'] ?? user['gender'],
                'nationality': users['nationality'] ?? user['nationality'],
                'address': users['address'] ?? user['address'],
                // 이미지 (user_image 또는 user_files에서)
                'userImage1': users['user_image'] ?? (imageUrls.isNotEmpty ? imageUrls[0] : user['userImage1']),
                'userImage2': imageUrls.length > 1 ? imageUrls[1] : user['userImage2'],
                'userImage3': imageUrls.length > 2 ? imageUrls[2] : user['userImage3'],
                'userImage4': imageUrls.length > 3 ? imageUrls[3] : user['userImage4'],
                'userImage5': imageUrls.length > 4 ? imageUrls[4] : user['userImage5'],
                // 학력 (첫 번째 학력 정보)
                'userSchool': userEducation.isNotEmpty ? userEducation[0]['school_name'] : null,
                'userSchoolLevel': userEducation.isNotEmpty ? userEducation[0]['level'] : null,
                'userSchoolState': userEducation.isNotEmpty ? userEducation[0]['state'] : null,
                // 희망 구직
                'userJobs': jobPreferences['jobs'] ?? user['userJobs'],
                'userWorkTypes': jobPreferences['work_types'] ?? user['userWorkTypes'],
                'userPay': jobPreferences['pay'] ?? user['userPay'],
                'userPeriod': jobPreferences['period'] ?? user['userPeriod'],
                'userDate': jobPreferences['date'] ?? user['userDate'],
                // 자기소개
                'userIntro': userKeywords['self_intro'] ?? user['userIntro'],
                'userIntro2': userKeywords['self_intro2'] ?? user['userIntro2'],
                'userIntro3': userKeywords['self_intro3'] ?? user['userIntro3'],
                // 기타
                'userMbti': userKeywords['mbti'] ?? user['userMbti'],
                'userExp': userKeywords['job_experience'] ?? user['userExp'],
                'userAppeal': userKeywords['appeal_status'] ?? user['userAppeal'],
                'smoke': userKeywords['smoke'] ?? user['smoke'],
                'drunk': userKeywords['drunk'] ?? user['drunk'],
                'religion': userKeywords['religion'] ?? user['religion'],
                'specialty': userKeywords['specialty'] ?? user['specialty'],
                'height': userKeywords['height'] ?? user['height'],
                'body': userKeywords['body'] ?? user['body'],
                'face': userKeywords['face'] ?? user['face'],
                // 경력
                'user_career': userCareer,
                'careerCount': data['careerCount'] ?? user['careerCount'] ?? 0,
                // 배지 정보
                'hasGrad': data['hasGrad'] ?? user['hasGrad'] ?? false,
                'hasCert': data['hasCert'] ?? user['hasCert'] ?? false,
                'hasPort': data['hasPort'] ?? user['hasPort'] ?? false,
                // 광고 데이터의 특수 필드 보존
                'adType': ad['adType']?.toString() ?? '',
                'isLiked': user['isLiked'] ?? false,
              });
            } else {
            }
          } else {
          }
        } catch (e) {
          // 에러 발생 시 광고 데이터 사용
        }

        if (!mounted) return;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchUserCardFromCorp(
              userData: fullUserData,
              matchScore: fullMatchScore,
              userId: userId,
              corpId: corpIdForNavigation,
              allUsers: ads,
              currentIndex: index,
              onLike: (liked) => setState(() => user['isLiked'] = liked),
              summaryText: fullUserData['summary'] ?? user['summary'] ?? '',
              item: fullUserData,
              adType: ad['adType']?.toString() ?? '',
              viewerId: corpIdForNavigation,
            ),
          ),
        ).then((result) {
          if (result == null) return;
          if (result is Map && result['applied'] == true) {
            _fetchAds();
            return;
          }
          if (result is Map && result.containsKey('liked')) {
            setState(() => ads[index]['isLiked'] = result['liked']);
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
                  // 일시정지/재생 버튼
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
                  // 페이지 인디케이터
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
                      // 블러 처리된 배경 이미지
                      Positioned.fill(
                        child: images.length > bgIndex
                            ? ImageFiltered(
                                imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                                child: Transform.scale(
                                  scale: 1.2,
                                  child: Image.network(
                                    images[bgIndex],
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
                                            'assets/no_image.png',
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
                                    imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                                    child: Transform.scale(
                                      scale: 1.2,
                                      child: Image.network(
                                        images[0],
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
                                                'assets/no_image.png',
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
                                        'assets/no_image.png',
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
                                        return child;
                                      }
                                      return ShimmerSkeleton(
                                        width: double.infinity,
                                        height: double.infinity,
                                        borderRadius: BorderRadius.circular(8),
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
                                            'assets/no_image.png',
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
                                        'assets/no_image.png',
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
                            // 이름(나이)
                            Text(
                              nameWithAge,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                            const SizedBox(height: 2),
                            // 위치, 성별, 국적, 최종 학력
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                if (locationText.isNotEmpty)
                                  Text(
                                    '#$locationText',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                if (genderText.isNotEmpty)
                                  Text(
                                    '#$genderText',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                if (nationalityText.isNotEmpty && nationalityText != '-')
                                  Text(
                                    '#$nationalityText',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                if (educationText.isNotEmpty)
                                  Text(
                                    '#$educationText',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            // 채용 조건 헤더
                            const Text(
                              '#채용 조건',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            // 직종
                            Text(
                              '[직종] $jobText',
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
                              '[형태] ${workTypeText.isNotEmpty ? workTypeText : "-"}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                            // 경력
                            Text(
                              '[경력] $careerText',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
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
        height: 400,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 프리미엄 채용 레이블 스켈레톤
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 8),
              child: ShimmerSkeleton(
                width: 150,
                height: 20,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            // 카드 스켈레톤
            Expanded(
              child: ShimmerSkeleton(
                width: double.infinity,
                height: double.infinity,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        ),
      );
    }
    
    // 광고가 없으면 미노출
    if (ads.isEmpty) {
      return const SizedBox.shrink();
    }

    // ★ PageView로 변경 + 자동 슬라이드
    return SizedBox(
      height: 400,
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
