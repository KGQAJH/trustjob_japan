// Company login state (shows user list cards in a horizontal carousel)

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui'; // BackdropFilter를 위한 import

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trustjob/maching_card/user/match_card_corp.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form_main.dart';
import 'package:trustjob/components/bottom_nv.dart';

import '../../components/ads_card.dart';
import '../../components/ads_user.dart';
import '../../components/big_ads.dart';
import '../../components/community_posts_corp.dart';
import '../../components/search_nearby_button_corp.dart';
import '../../jicjob/job_post_list.dart';
import '../../search_main_page.dart';
import '../../jicjob/job_post_detail.dart';
import '../../components/watermarked_image.dart';
import '../../string_list_parser.dart';
import '../../widgets/safe_network_image.dart';
import '../../widgets/report_dialog.dart';
import '../../cash/SubscriptionPage.dart'; // ✅ 구독 페이지 import
import '../../widgets/skeleton_loading.dart'; // ✅ 스켈레톤 UI import
import '../../components/notice_event_button.dart'; // ✅ 이벤트 버튼
import '../../components/notice_notification_button.dart'; // ✅ 공지사항 버튼
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import '../../widgets/profile_required_popup.dart'; // ✅ 프로필 등록 팝업
import '../../input_data/corp/0_upload_shape.dart'; // ✅ 기업 프로필 등록 페이지
import '../../services/input_data_popup_helper.dart'; // ✅ 입력 데이터 누락 팝업
import '../../services/input_data_checker.dart'; // ✅ 입력 데이터 체크
import '../../components/popup/proof_required_popup.dart'; // ✅ 사업자등록증 인증 팝업
import '../../account/account_corp_proof.dart'; // ✅ 사업자등록증 등록 페이지

const Duration kCacheDuration = Duration(hours: 12);
const Duration kCycleResetDuration = Duration(days: 3); // 3일 후 전체 리셋

/// 이름 마스킹 함수: 첫 글자만 보이고 나머지는 '*'로 표시
/// 예: "홍길동" → "홍**", "김철수" → "김**"
String maskName(String? name) {
  if (name == null || name.isEmpty) return '익명';
  if (name.length == 1) return name;
  return '${name[0]}${'*' * (name.length - 1)}';
}

class MatchCardAllListCorp extends StatefulWidget {
  const MatchCardAllListCorp({
    super.key,
    required this.title,
    required this.corpId,
    this.showBottomNav = true, // ✅ 기본값은 true (기존 동작 유지)
  });

  final String title;
  final String corpId;
  final bool showBottomNav; // ✅ 바텀 네비게이션바 표시 여부

  @override
  State<MatchCardAllListCorp> createState() => _MatchCardAllListCorpState();
}

class _MatchCardAllListCorpState extends State<MatchCardAllListCorp>
    with SingleTickerProviderStateMixin {
  DateTime? _cacheTime;
  List<Map<String, dynamic>> _cachedRecommendedList = [];
  late SharedPreferences _prefs;
  late TabController _tabController;
  bool _busy = false;

  List<Map<String, dynamic>> _allData = [];
  bool _isLoading = true;
  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  // 신고 모드 관련 상태
  bool _isReportMode = false;
  String? _selectedReportCardId;

  // ✅ 카드 섞기 관련 상태
  bool _isShuffling = false;

  // ✅ 직잡 카드 관련 상태
  List<Map<String, dynamic>> _jobPosts = [];
  String _corpCity = '';

  // ✅ 프로필 입력 여부 상태
  bool _hasProfile = false; // 기본값 false (프로필 체크 완료 전까지 잠금 표시)
  bool _hasShownPopupInInit = false; // ✅ initState에서 팝업 표시 여부 플래그

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        // ✅ 탭 변경 시 UI 업데이트 (바로추천 버튼 표시/숨김)
        setState(() {});
        if (_cacheTime == null ||
            DateTime.now().difference(_cacheTime!) >= kCacheDuration) {
          _fetchDataFromServer();
        }
      }
    });

    _scrollController.addListener(_handleScroll);

    _initialize();
    _fetchDataFromServer();
    _fetchJobPosts(); // ✅ 직잡 데이터 로드
    _checkCorpProfile(); // ✅ 프로필 입력 여부 체크
    
    // ✅ 입력 데이터 누락 팝업 체크 및 표시 (1순위: 필수 정보 누락, 2순위: 사업자등록증)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) {
        // 1순위: 필수 정보 누락 체크
        final checkResult = await InputDataChecker.checkCorpData(widget.corpId);

        if (checkResult.needsPopup3) {
          // 필수 매칭 정보 누락 → 해당 팝업 표시
          await InputDataPopupHelper.checkAndShowPopup(
            context,
            corpId: widget.corpId,
            userType: 'corp',
          );
        } else {
          // 필수 정보가 모두 입력됨 → 2순위: 사업자등록증 인증 체크
          await _checkAndShowProofPopup();

          // 사업자등록증도 OK면 → 나머지 팝업 체크 (이미지, 소개 등)
          if (mounted && (checkResult.needsPopup1 || checkResult.needsPopup2)) {
            await InputDataPopupHelper.checkAndShowPopup(
              context,
              corpId: widget.corpId,
              userType: 'corp',
            );
          }
        }
        _hasShownPopupInInit = true;
      }
    });
  }

  /// ✅ 사업자등록증 인증 필요 여부 체크 및 팝업 표시
  Future<void> _checkAndShowProofPopup() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/corp_proof_verify/${widget.corpId}'),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) return;

      final data = jsonDecode(response.body);
      if (data['success'] != true) return;

      final proofOk = data['data']?['proofOk'] ?? 0;

      // proof_ok가 0인 경우에만 팝업 표시
      if (proofOk != 0) return;

      if (!mounted) return;

      // 팝업 표시
      await showProofRequiredPopup(
        context: context,
        onInputPressed: () {
          // 사업자등록증 등록 페이지로 이동
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AccountCorpProof(
                isEditMode: true,
                corpId: widget.corpId,
                businessName: data['data']?['businessName']?.toString(),
                representativeName: data['data']?['representativeName']?.toString(),
                businessNumber: data['data']?['businessNumber']?.toString(),
              ),
            ),
          );
        },
      );
    } catch (e) {
      // 오류 발생 시 무시
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // ✅ 뒤로가기로 돌아왔을 때 팝업 다시 표시
    // initState에서 이미 표시했고, 현재 라우트가 활성화되어 있으면 다시 표시
    if (_hasShownPopupInInit) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future.delayed(const Duration(milliseconds: 800));
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          // 1순위: 필수 정보 누락 체크
          final checkResult = await InputDataChecker.checkCorpData(widget.corpId);

          if (checkResult.needsPopup3) {
            // 필수 매칭 정보 누락 → 해당 팝업 표시
            await InputDataPopupHelper.checkAndShowPopup(
              context,
              corpId: widget.corpId,
              userType: 'corp',
            );
          } else {
            // 필수 정보가 모두 입력됨 → 2순위: 사업자등록증 인증 체크
            await _checkAndShowProofPopup();

            // 사업자등록증도 OK면 → 나머지 팝업 체크 (이미지, 소개 등)
            if (mounted && (checkResult.needsPopup1 || checkResult.needsPopup2)) {
              await InputDataPopupHelper.checkAndShowPopup(
                context,
                corpId: widget.corpId,
                userType: 'corp',
              );
            }
          }
        }
      });
    }
  }

  /// ✅ 기업 프로필 입력 여부 체크 (매칭에 필요한 필수 정보 기준)
  Future<void> _checkCorpProfile() async {
    try {
      // ✅ /corp-data/all API를 사용하여 필수 필드 직접 체크
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/corp-data/all?corpId=${widget.corpId}'),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['ok'] == true && result['data'] != null) {
          final data = result['data'];

          // ✅ 필수 필드 직접 체크 (corp_target: jobs, locations / corp_keywords: mbti, appeal_status)
          final jobs = data['jobs'];
          final locations = data['locations'];
          final mbti = data['mbti'];
          final appealStatus = data['appeal_status'];

          // ✅ 배열인 경우 length 체크, 문자열인 경우 빈 문자열/[] 체크
          bool isValidField(dynamic value) {
            if (value == null) return false;
            if (value is List) return value.isNotEmpty;
            if (value is String) {
              final trimmed = value.trim();
              return trimmed.isNotEmpty && trimmed != '[]' && trimmed != 'null';
            }
            return false;
          }

          final hasJobs = isValidField(jobs);
          final hasLocations = isValidField(locations);
          final hasMbti = isValidField(mbti);
          final hasAppealStatus = isValidField(appealStatus);

          final isProfileComplete = hasJobs && hasLocations && hasMbti && hasAppealStatus;

          if (mounted) {
            setState(() {
              _hasProfile = isProfileComplete;
            });
          }
        } else {
          // ✅ ok가 false이거나 data가 없으면 프로필 미완료
          if (mounted) {
            setState(() {
              _hasProfile = false;
            });
          }
        }
      } else {
        // ✅ API 실패 시 프로필 미완료로 처리
        if (mounted) {
          setState(() {
            _hasProfile = false;
          });
        }
      }
    } catch (e) {
      // ✅ 오류 시 프로필 미완료로 처리 (안전하게)
      if (mounted) {
        setState(() {
          _hasProfile = false;
        });
      }
    }
  }

  void _handleScroll() {
    if (_scrollController.hasClients) {
      final bool scrolled = _scrollController.offset > 10;
      if (scrolled != _isScrolled) {
        setState(() {
          _isScrolled = scrolled;
        });
      }
    }
  }

  Future<void> _initialize() async {
    _prefs = await SharedPreferences.getInstance();

    final cachedTimestamp = _prefs.getInt('cache_time_${widget.corpId}');
    if (cachedTimestamp != null) {
      _cacheTime = DateTime.fromMillisecondsSinceEpoch(cachedTimestamp);
      final cachedJson = _prefs.getString('cache_list_${widget.corpId}');
      if (cachedJson != null) {
        final decoded =
            (jsonDecode(cachedJson) as List).cast<Map<String, dynamic>>();
        _cachedRecommendedList = decoded;
      }
    }

    await _fetchDataFromServer();
  }

  void _onLikeChanged(String userId, bool isLiked) {
    setState(() {
      final index =
          _allData.indexWhere((item) => item['userId'].toString() == userId);
      if (index != -1) {
        _allData[index]['isLiked'] = isLiked;
      }

      final cacheIndex = _cachedRecommendedList
          .indexWhere((item) => item['userId'].toString() == userId);
      if (cacheIndex != -1) {
        _cachedRecommendedList[cacheIndex]['isLiked'] = isLiked;
      }
    });
  }

  /// 카드 리스트 표시 로직
  /// 1. 매칭 점수 기준 상위 3명 + 하위 3명 = 6명 노출
  /// 2. 12시간 후 이전에 보여진 유저 제외하고 동일 조건 6명 노출
  /// 3. 3일간 2번 반복, 4일째 전체 리셋 후 1번부터 재시작
  /// 4. 보여줄 유저가 없으면 즉시 리셋 후 1번부터 진행
  List<Map<String, dynamic>> _getDisplayRecommended(
      List<Map<String, dynamic>> recommendedList) {
    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;

    // ✅ 12시간 캐시 확인 - 캐시가 유효하면 기존 리스트 반환
    if (_cacheTime != null &&
        now.difference(_cacheTime!) < kCacheDuration &&
        _cachedRecommendedList.isNotEmpty) {
      return _cachedRecommendedList;
    }

    // ✅ 사이클 시작 시간 확인 (3일 리셋용)
    final cycleStartMs = _prefs.getInt('cycle_start_${widget.corpId}');
    DateTime? cycleStart;
    if (cycleStartMs != null) {
      cycleStart = DateTime.fromMillisecondsSinceEpoch(cycleStartMs);
    }

    // ✅ 3일(72시간) 경과 시 전체 리셋
    bool shouldFullReset = false;
    if (cycleStart == null ||
        now.difference(cycleStart) >= kCycleResetDuration) {
      shouldFullReset = true;
    }

    // ✅ 보여진 카드 목록 가져오기
    Map<String, int> shownCards = {};
    if (!shouldFullReset) {
      final shownCardsJson = _prefs.getString('shown_cards_${widget.corpId}');
      if (shownCardsJson != null) {
        try {
          final decoded = jsonDecode(shownCardsJson) as Map<String, dynamic>;
          shownCards = decoded.map((key, value) => MapEntry(key, value as int));
        } catch (_) {}
      }
    }

    // ✅ 아직 보여지지 않은 카드 필터링
    final availableCards = recommendedList.where((item) {
      final oderId = item['userId']?.toString() ?? '';
      return !shownCards.containsKey(oderId);
    }).toList();

    // ✅ 조건4: 보여줄 유저가 6명 미만이면 전체 리셋
    if (availableCards.length < 6 && !shouldFullReset) {
      shouldFullReset = true;
      shownCards.clear();
    }

    // ✅ 전체 리셋 시 사이클 시작 시간 갱신
    if (shouldFullReset) {
      _prefs.setInt('cycle_start_${widget.corpId}', nowMs);
      shownCards.clear();
      _prefs.setString('shown_cards_${widget.corpId}', jsonEncode({}));
    }

    // ✅ 리셋 후 사용 가능한 카드 목록 재계산
    final cardsToUse = shouldFullReset ? recommendedList : availableCards;

    // ✅ 매칭 점수로 정렬 (높은 순)
    final sortedByScore = List<Map<String, dynamic>>.from(cardsToUse);
    sortedByScore.sort((a, b) {
      final scoreA = _getMatchScoreTotal(a);
      final scoreB = _getMatchScoreTotal(b);
      return scoreB.compareTo(scoreA); // 내림차순
    });

    // ✅ 조건1: 상위 3명 + 하위 3명 선택
    List<Map<String, dynamic>> selectedCards = [];

    if (sortedByScore.length <= 6) {
      // 6명 이하면 전체 사용
      selectedCards = sortedByScore;
    } else {
      // 상위 3명
      final top3 = sortedByScore.take(3).toList();
      // 하위 3명
      final bottom3 = sortedByScore.reversed.take(3).toList();

      // 중복 제거 (6명 미만일 경우 대비)
      final Set<String> addedIds = {};
      for (var card in top3) {
        final oderId = card['userId']?.toString() ?? '';
        if (!addedIds.contains(oderId)) {
          selectedCards.add(card);
          addedIds.add(oderId);
        }
      }
      for (var card in bottom3) {
        final oderId = card['userId']?.toString() ?? '';
        if (!addedIds.contains(oderId)) {
          selectedCards.add(card);
          addedIds.add(oderId);
        }
      }
    }

    // ✅ 선택된 카드를 보여진 목록에 추가
    for (var card in selectedCards) {
      final oderId = card['userId']?.toString() ?? '';
      if (oderId.isNotEmpty) {
        shownCards[oderId] = nowMs;
      }
    }

    // ✅ 캐시 저장
    _cacheTime = now;
    _cachedRecommendedList = selectedCards;

    _prefs.setString('shown_cards_${widget.corpId}', jsonEncode(shownCards));
    _prefs.setInt(
        'cache_time_${widget.corpId}', _cacheTime!.millisecondsSinceEpoch);
    _prefs.setString(
        'cache_list_${widget.corpId}', jsonEncode(_cachedRecommendedList));

    return _cachedRecommendedList;
  }

  /// 매칭 점수 total 값 추출 헬퍼
  int _getMatchScoreTotal(Map<String, dynamic> item) {
    final matchScore = item['matchScore'];
    if (matchScore is Map) {
      return (matchScore['total'] as num?)?.toInt() ?? 0;
    } else if (matchScore is num) {
      return matchScore.toInt();
    }
    return 0;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchDataFromServer({bool reset = false}) async {
    if (_busy) return;
    _busy = true;
    try {
      final resetParam = reset ? '&reset=true' : '';
      final url = Uri.parse(
        '${AppConfig.apiBaseUrl}/matching_corp_user/company?corpId=${widget.corpId}$resetParam',
      );
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final rawList = jsonDecode(response.body) as List<dynamic>;
        setState(() {
          _allData = rawList.map((e) => e as Map<String, dynamic>).toList();
          _isLoading = false;
        });

        // ✅ 카드 로드 시간 기록 (12시간 후 푸시 알림용)
        // 다시 뽑기(reset=true)인 경우 알림 없이 타이머만 리셋
        _recordCardLoadTime(isManualReset: reset);

        // 첫 번째 아이템 정보 (디버그 제거됨)

        // ✅ 빈 리스트일 경우 자동으로 reset하여 다시 시도
        if (_allData.isEmpty && !reset) {
          _busy = false; // 재귀 호출 전 플래그 해제
          await _fetchDataFromServer(reset: true);
          return;
        }
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    } finally {
      _busy = false;
    }
  }

  /// 카드 로드 시간 기록 (12시간 후 푸시 알림용)
  /// [isManualReset]: true면 다시 뽑기 - 알림 없이 타이머만 리셋
  Future<void> _recordCardLoadTime({bool isManualReset = false}) async {
    try {
      await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/card_load/record'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'target_type': 'corp',
          'target_id': widget.corpId,
          'is_manual_reset': isManualReset,
        }),
      );
    } catch (e) {}
  }

  // 신고 다이얼로그 표시
  void _showReportDialog(Map<String, dynamic> item) {
    final userId = item['userId']?.toString() ?? '';
    final userName = item['userName1']?.toString() ?? '유저';

    ReportDialog.show(
      context: context,
      reporterId: widget.corpId,
      reporterType: 'corp',
      reportedId: userId,
      reportedType: 'user',
      reportedName: userName,
      onReportComplete: () {
        setState(() {
          _isReportMode = false;
          _selectedReportCardId = null;
        });
      },
    );
  }

  // ✅ 씨앗 잔액 조회
  Future<int> _getSeedBalance() async {
    try {
      final response = await http.get(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/purchase/corp/total_balance?corp_id=${widget.corpId}'),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final balance = int.tryParse(data['balance'].toString()) ?? 0;
        return balance;
      }
    } catch (e) {}
    return 0;
  }

  // ✅ 씨앗 차감
  Future<bool> _deductSeeds(int amount) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/purchase/corp/use'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'corp_id': widget.corpId,
          'use_quantity': amount,
          'use_type': 'card_shuffle',
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['success'] == true;
      }
    } catch (e) {
    }
    return false;
  }

  // ✅ 카드 섞기 팝업
  void _showShufflePopup() async {
    final balance = await _getSeedBalance();

    if (balance < 100) {
      // 씨앗이 부족한 경우
      _showNoSeedPopup();
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Text(
          '다시 뽑기',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            fontFamily: 'NotoSansKR',
          ),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '카드를 섞어 다시 추천을 받아볼까요?\n100씨앗을 소모합니다',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              '보유 씨앗: $balance',
              style: TextStyle(
                fontSize: 16.sp,
                fontFamily: 'NotoSansKR',
                color: Color(0xFFEAB349),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              '닫기',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.grey,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _executeCardShuffle();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFEAB349),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              '다시 뽑기',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ 씨앗 부족 팝업
  void _showNoSeedPopup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Text(
          '씨앗 부족',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            fontFamily: 'NotoSansKR',
          ),
          textAlign: TextAlign.center,
        ),
        content: Text(
          '씨앗이 부족해요!\n당장 새로운 추천을 받으려면 씨앗을 구매해야해요!',
          style: TextStyle(
            fontSize: 14.sp,
            fontFamily: 'NotoSansKR',
            color: Colors.grey[700],
          ),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              '닫기',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.grey,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SubscriptionPage(
                    corpId: widget.corpId,
                    userId: '',
                    currentUserType: 'corp',
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFEAB349),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              '씨앗 구매',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ 카드 섞기 실행 (2번 조건: 이전에 보여진 카드 제외하고 새로운 6명 선택)
  Future<void> _executeCardShuffle() async {
    // 씨앗 차감
    final success = await _deductSeeds(100);
    if (!success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('씨앗 차감에 실패했습니다. 다시 시도해주세요.')),
        );
      }
      return;
    }

    // 셔플 애니메이션 시작
    setState(() {
      _isShuffling = true;
    });

    // ✅ 12시간 캐시만 초기화 (shown_cards는 유지 → 2번 조건 실행)
    _cacheTime = null;
    _cachedRecommendedList.clear();
    await _prefs.remove('cache_time_${widget.corpId}');
    await _prefs.remove('cache_list_${widget.corpId}');

    // 잠시 대기 (애니메이션 효과)
    await Future.delayed(const Duration(milliseconds: 800));

    // ✅ 서버 데이터 다시 로드 (reset: false → 2번 조건 유지)
    await _fetchDataFromServer(reset: false);

    // 셔플 애니메이션 종료
    setState(() {
      _isShuffling = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('새로운 추천 카드가 준비되었습니다!'),
          backgroundColor: Color(0xFFEAB349),
        ),
      );
    }
  }

  // ✅ 셔플 애니메이션 위젯
  Widget _buildShuffleAnimation() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 120.w,
            height: 120.w,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 카드 애니메이션 효과
                ...List.generate(3, (index) {
                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: Duration(milliseconds: 500 + (index * 100)),
                    curve: Curves.easeInOut,
                    builder: (context, value, child) {
                      final angle = math.sin(value * math.pi * 4) * 0.15;
                      final offset = math.sin(value * math.pi * 2) * 20;
                      return Transform.translate(
                        offset: Offset(
                          offset * (index - 1),
                          math.cos(value * math.pi * 2) * 10,
                        ),
                        child: Transform.rotate(
                          angle: angle * (index - 1),
                          child: Container(
                            width: 80.w,
                            height: 110.h,
                            decoration: BoxDecoration(
                              color: Color(0xFFEAB349)
                                  .withOpacity(0.9 - (index * 0.2)),
                              borderRadius: BorderRadius.circular(12.r),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                Icons.person,
                                size: 32.sp,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }),
              ],
            ),
          ),
          SizedBox(height: 24.h),
          Text(
            '카드를 섞고 있습니다...',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              color: Color(0xFFEAB349),
              fontFamily: 'NotoSansKR',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: const SkeletonLoading(
          type: SkeletonType.card,
          showIndicator: true,
        ),
      );
    }

    // ✅ 추천 목록: hasApplied=false이고 isLiked=false인 유저만 (이미 찜한 유저 제외)
    final recommendedList = _allData.where((item) {
      final hasApplied = item['hasApplied'];
      final isLiked = item['isLiked'];
      // hasApplied가 false 또는 null인 경우만 추천 목록에 포함
      final isNotApplied = (hasApplied != true);
      final isNotLiked = (isLiked != true);
      return isNotApplied && isNotLiked;
    }).toList();
    // ✅ 지원 목록: 유저가 기업에 지원한 경우
    final appliedList = _allData
        .where((item) => (item['hasApplied'] ?? false) == true)
        .toList();
    // ✅ 찜 목록: 기업이 유저를 찜한 경우
    final likedList =
        _allData.where((item) => (item['isLiked'] ?? false) == true).toList();

    // ✅ 디버그: 첫 5개 항목의 필터링 관련 필드 출력 (제거됨)

    final displayRecommended = _getDisplayRecommended(recommendedList);

    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding +
        40.h +
        30.h; // dynamicTopPadding + title area + tab area

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: widget.showBottomNav
          ? const BottomNavigationBarWidget(
              selectedMenu: '데일리',
              currentUserType: 'corp',
            )
          : null, // ✅ MainContainer에서 사용 시 바텀바 숨김
      body: Stack(
        children: [
          // 스크롤 컨텐츠 (네비게이션 높이만큼 padding 추가)
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                // 신고 모드 배너
                if (_isReportMode)
                  Container(
                    width: double.infinity,
                    padding:
                        EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
                    color: Colors.orange.shade100,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '신고할 카드를 선택해주세요',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _isReportMode = false;
                              _selectedReportCardId = null;
                            });
                          },
                          child: Text(
                            '취소',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSection(displayRecommended, '추천할 항목이 없습니다'),
                      _buildSection(appliedList, '지원 리스트가 없습니다'),
                      _buildSection(likedList, '찜 목록이 없습니다'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 그라데이션 오버레이 (스크롤 시에만 표시)
          if (_isScrolled)
            Positioned(
              top: navHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFEAB349).withOpacity(0.15),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 네비게이션 바 (최상단에 덮어씌우기)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalFormMain(
              title: widget.title,
              currentUserType: 'corp', // ✅ 수정: corpId가 아닌 'corp' 문자열
              onReportModeChanged: (bool enabled) {
                setState(() {
                  _isReportMode = enabled;
                  _selectedReportCardId = null;
                });
              },
              onShop: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SubscriptionPage(
                      corpId: widget.corpId,
                      userId: '',
                      currentUserType: 'corp',
                    ),
                  ),
                );
              },
              tabs: const [
                Tab(text: 'AI 추천!'),
                Tab(text: '지원 리스트'),
                Tab(text: '찜 목록'),
              ],
              tabController: _tabController,
              isScrolled: _isScrolled,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(List<Map<String, dynamic>> list, String emptyMessage) {
    if (list.isEmpty) {
      // ✅ 프로필 미완료 시 프로필 등록 안내 메시지 표시
      final bool isRecommendTab = emptyMessage == '추천할 항목이 없습니다';
      final String displayMessage = (isRecommendTab && !_hasProfile)
          ? '프로필을 등록하면\n맞춤 인재를 추천받을 수 있어요!'
          : emptyMessage;

      // 빈 상태일 때도 하단 광고 컴포넌트 표시
      return CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: 400.h,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isRecommendTab && !_hasProfile) ...[
                      Icon(
                        Icons.person_add_alt_1,
                        size: 48.sp,
                        color: const Color(0xFFEAB349),
                      ),
                      SizedBox(height: 16.h),
                    ],
                    Text(
                      displayMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16.sp,
                        color: (isRecommendTab && !_hasProfile)
                            ? Colors.black87
                            : Colors.grey,
                        fontFamily: 'NotoSansKR',
                        fontWeight: (isRecommendTab && !_hasProfile)
                            ? FontWeight.w500
                            : FontWeight.normal,
                      ),
                    ),
                    if (isRecommendTab && !_hasProfile) ...[
                      SizedBox(height: 20.h),
                      ElevatedButton(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CorpCareerImage(corpId: widget.corpId),
                            ),
                          );
                          // ✅ 프로필 등록 후 돌아오면 상태 재확인
                          if (mounted) {
                            await _checkCorpProfile();
                            if (_hasProfile) {
                              _fetchDataFromServer();
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEAB349),
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                        ),
                        child: Text(
                          '프로필 등록하기',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 0.w, vertical: 16.h),
              child: const AdSliderDb(horizontalPadding: 0),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: const CommunityPostsCorp(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: const AdComponentUser(
                userId: '',
                corpId: '',
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: const CardAds(),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: 16.h)),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: NoticeEventButton(
                currentUserType: 'corp',
                tabIndex: _tabController.index, // 탭 인덱스 전달
              ),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: 8.h)),
          // ✅ 공지사항 버튼 (블루 컬러)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: NoticeNotificationButton(
                currentUserType: 'corp',
                tabIndex: _tabController.index,
              ),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: 16.h)),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: _buildSearchButtons(),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: 40.h)),
        ],
      );
    }

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 8.h, bottom: 12.h),
            child: Column(
              children: [
                // ✅ 상단 영역: 타이머만 표시 (오른쪽 정렬)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _NextRefreshTimerCorp(cacheTime: _cacheTime),
                    ],
                  ),
                ),
                SizedBox(height: 4.h),
                // 캐러셀 (셔플 애니메이션 적용)
                SizedBox(
                  height: 520.h,
                  child: AnimatedSwitcher(
                    duration: Duration(milliseconds: 300),
                    child: _isShuffling
                        ? _buildShuffleAnimation()
                        : _MatchCardCarousel(
                            items: list,
                            itemBuilder: (context, item, index) =>
                                _buildCard(context, item, index),
                          ),
                  ),
                ),
                SizedBox(height: 16.h),
                // ✅ 바로추천! 버튼 (오늘의 추천 탭에서만 노출)
                if (_tabController.index == 0)
                  Center(
                    child: _ShuffleIconButtonCorp(
                      isShuffling: _isShuffling,
                      onTap: _showShufflePopup,
                      isLarge: true,
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 0.w, vertical: 16.h),
            child: const AdSliderDb(horizontalPadding: 0),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: const CommunityPostsCorp(),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: const AdComponentUser(
              userId: '',
              corpId: '',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: NoticeEventButton(
              currentUserType: 'corp',
              tabIndex: _tabController.index, // 탭 인덱스 전달
            ),
          ),
        ),
        // ✅ 공지사항 버튼 (블루 컬러)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: NoticeNotificationButton(
              currentUserType: 'corp',
              tabIndex: _tabController.index,
            ),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 16.h)),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: const CardAds(),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 16.h)),
        // ✅ 직잡 카드 섹션
        SliverToBoxAdapter(
          child: _buildJobPostsSection(),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 16.h)),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: _buildSearchButtons(),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 40.h)),
      ],
    );
  }

  /// ✅ 직잡 게시글 로드 (기업: 도와드림만 5개, 12시간 캐시)
  Future<void> _fetchJobPosts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final corpId = widget.corpId;

      // 캐시 확인 (12시간)
      final cacheTimeMs = prefs.getInt('jobposts_cache_time_corp_$corpId');
      final cachedListJson =
          prefs.getString('jobposts_cache_list_corp_$corpId');

      if (cacheTimeMs != null && cachedListJson != null) {
        final cacheTime = DateTime.fromMillisecondsSinceEpoch(cacheTimeMs);
        if (DateTime.now().difference(cacheTime) < kCacheDuration) {
          // 캐시가 유효하면 캐시된 데이터 사용
          try {
            final cachedList = (json.decode(cachedListJson) as List)
                .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
                .toList();
            if (mounted) {
              setState(() {
                _jobPosts = cachedList;
              });
            }
            return;
          } catch (_) {}
        }
      }

      final corpAddress = prefs.getString('corpAdrees') ?? '';

      // 주소에서 시 추출 (예: "서울특별시 강남구" -> "서울특별시")
      final addressParts = corpAddress.split(' ');
      _corpCity = addressParts.isNotEmpty ? addressParts[0] : '';

      // 12시간 이내 보여진 직잡 ID 목록 가져오기
      final shownJobPostsJson = prefs.getString('shown_jobposts_corp_$corpId');
      Map<String, int> shownJobPosts = {};
      if (shownJobPostsJson != null) {
        try {
          final decoded =
              json.decode(shownJobPostsJson) as Map<String, dynamic>;
          shownJobPosts =
              decoded.map((key, value) => MapEntry(key, value as int));
        } catch (_) {}
      }

      // 12시간 지난 직잡 제거
      final now = DateTime.now().millisecondsSinceEpoch;
      shownJobPosts.removeWhere((key, timestamp) {
        return now - timestamp > 12 * 60 * 60 * 1000; // 12시간
      });

      // 도와드림 게시글만 로드 (기업 입장)
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts?post_mode=도와드림&size=50'),
      );

      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        List<Map<String, dynamic>> posts = data
            .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
            .toList();

        // 위치 기반 필터링 (시 단위)
        if (_corpCity.isNotEmpty) {
          final filteredPosts = posts.where((post) {
            final locationText = post['location_text']?.toString() ?? '';
            return locationText.contains(_corpCity);
          }).toList();
          if (filteredPosts.isNotEmpty) {
            posts = filteredPosts;
          }
        }

        // 12시간 이내 보여지지 않은 게시글 필터링
        final availablePosts = posts.where((post) {
          final postId = post['id']?.toString() ?? '';
          return !shownJobPosts.containsKey(postId);
        }).toList();

        // 필터링 후 5개 미만이면 전체에서 선택
        final postsToShuffle =
            availablePosts.length >= 5 ? availablePosts : posts;
        postsToShuffle.shuffle();
        final selectedPosts = postsToShuffle.take(5).toList();

        // 선택된 직잡을 보여진 목록에 추가
        for (var post in selectedPosts) {
          final postId = post['id']?.toString() ?? '';
          if (postId.isNotEmpty) {
            shownJobPosts[postId] = now;
          }
        }

        // 보여진 직잡 목록 저장
        await prefs.setString(
            'shown_jobposts_corp_$corpId', json.encode(shownJobPosts));

        // 캐시 저장
        await prefs.setInt('jobposts_cache_time_corp_$corpId', now);
        await prefs.setString(
            'jobposts_cache_list_corp_$corpId', json.encode(selectedPosts));

        if (mounted) {
          setState(() {
            _jobPosts = selectedPosts;
          });
        }
      }
    } catch (e) {}
  }

  /// ✅ 직잡 카드 섹션 위젯
  Widget _buildJobPostsSection() {
    if (_jobPosts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 섹션 헤더
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '주변 직잡',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
        // 캐러셀
        SizedBox(
          height: 520.h,
          child: PageView.builder(
            controller: PageController(viewportFraction: 0.85),
            itemCount: _jobPosts.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                child: _buildJobPostCard(_jobPosts[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  /// ✅ 직잡 카드 위젯 (구인구직 카드와 동일한 디자인)
  Widget _buildJobPostCard(Map<String, dynamic> post) {
    final title = post['title']?.toString() ?? '제목 없음';
    final locationText = post['location_text']?.toString() ?? '';
    final postMode = post['post_mode']?.toString() ?? '';
    final imageUrl = post['image_url']?.toString() ?? '';

    final borderRadius = BorderRadius.circular(28);
    final textShadows = [
      Shadow(
        color: Colors.black.withOpacity(0.42),
        offset: const Offset(0, 1),
        blurRadius: 6,
      ),
      Shadow(
        color: Colors.black.withOpacity(0.24),
        offset: const Offset(0, 2),
        blurRadius: 11,
      ),
    ];

    // 근무형태 포맷팅
    final workTypeFormatted = _formatWorkTypeCorp(post['type']?.toString());

    // 출근 희망 날짜 포맷팅 (work_date_from 사용)
    final startDateFormatted =
        _formatStartDateCorp(post['work_date_from'] ?? post['start_date']);

    // 급여 정보 포맷팅
    final payInfo = _formatPayInfoForCardCorp(post);

    // 정보 목록 (형태, 시작일, 급여만 표시, 항목명 제거)
    final infoPairs = <MapEntry<String, String>>[
      MapEntry('형태', workTypeFormatted),
      MapEntry('시작일', startDateFormatted),
      MapEntry('급여', payInfo),
    ]
        .where((entry) =>
            entry.value.trim().isNotEmpty && entry.value.trim() != '-')
        .toList();

    final List<String> infoTexts =
        infoPairs.map((entry) => entry.value).toList();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => JobPostDetailPage(
              postId: post['id'].toString(),
              currentUserType: 'corp',
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 배경 이미지
              imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.blue.shade100,
                        child: Icon(Icons.work_outline,
                            size: 80.sp, color: Colors.grey),
                      ),
                    )
                  : Container(
                      color: Colors.blue.shade100,
                      child: Icon(Icons.work_outline,
                          size: 80.sp, color: Colors.grey),
                    ),
              // 그라디언트 오버레이
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.0),
                      Colors.black.withOpacity(0.15),
                      Colors.black.withOpacity(0.5),
                    ],
                  ),
                ),
              ),
              // 타입 배지
              Positioned(
                top: 24.w,
                right: 24.w,
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    postMode,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              // 하단 정보
              Positioned(
                left: 24.w,
                right: 24.w,
                bottom: 32.h,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 26.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontFamily: 'NotoSansKR',
                        shadows: textShadows,
                      ),
                    ),
                    if (infoTexts.isNotEmpty) ...[
                      SizedBox(height: 16.h),
                      ...infoTexts.map(
                        (text) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                              fontFamily: 'NotoSansKR',
                              shadows: textShadows,
                            ),
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: 20.h),
                    // 위치 정보
                    Row(
                      children: [
                        Icon(Icons.location_on,
                            size: 16.sp, color: Colors.white70),
                        SizedBox(width: 4.w),
                        Expanded(
                          child: Text(
                            locationText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.sp,
                              color: Colors.white70,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 근무형태 포맷팅
  String _formatWorkTypeCorp(String? type) {
    switch (type) {
      case 'short_term':
        return '알바';
      case 'freelancer':
        return '프로젝트';
      case 'errand':
        return '심부름';
      default:
        return type ?? '';
    }
  }

  /// 근무 가능 요일 포맷팅
  String _formatWorkDaysCorp(dynamic workDays) {
    if (workDays == null) return '';

    // List인 경우
    if (workDays is List) {
      if (workDays.isEmpty) return '';
      final daysList = workDays.map((d) => d.toString()).toList();
      if (daysList.length == 7) return '매일';
      return daysList.join(', ');
    }

    // String인 경우 (JSON 배열 형태일 수 있음)
    final str = workDays.toString();
    if (str.isEmpty || str == '[]') return '';

    try {
      final decoded = json.decode(str);
      if (decoded is List) {
        if (decoded.isEmpty) return '';
        if (decoded.length == 7) return '매일';
        return decoded.map((d) => d.toString()).join(', ');
      }
    } catch (_) {}

    return str;
  }

  /// 출근 희망 날짜 포맷팅
  String _formatStartDateCorp(dynamic date) {
    if (date == null || date.toString().isEmpty) return '';

    try {
      final dateTime = DateTime.parse(date.toString());
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final targetDate = DateTime(dateTime.year, dateTime.month, dateTime.day);
      final difference = targetDate.difference(today).inDays;

      if (difference == 0) {
        return '오늘';
      } else if (difference == 1) {
        return '내일';
      } else {
        return '${dateTime.month}월 ${dateTime.day}일';
      }
    } catch (_) {
      return date.toString();
    }
  }

  /// 급여 정보 포맷팅
  String _formatPayInfoForCardCorp(Map<String, dynamic> data) {
    // 목록 API: pay_amount, pay_unit
    final payAmount = data['pay_amount'];
    final payUnit = (data['pay_unit'] ?? '').toString();

    // 상세 API: salary, salary_type (fallback)
    final salary = data['salary'];
    final salaryType = (data['salary_type'] ?? '').toString();

    // pay_amount 사용 (목록 API)
    if (payAmount != null) {
      try {
        final amount = double.parse(payAmount.toString());
        final formattedAmount = amount.toInt().toString().replaceAllMapped(
              RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
              (Match m) => '${m[1]},',
            );

        String unitLabel = '';
        switch (payUnit.toLowerCase()) {
          case 'hourly':
          case 'hour':
            unitLabel = '시급';
            break;
          case 'daily':
            unitLabel = '일급';
            break;
          case 'project':
          case 'task':
            unitLabel = '건당';
            break;
          default:
            unitLabel = payUnit.isNotEmpty ? payUnit : '';
        }

        return unitLabel.isNotEmpty
            ? '$unitLabel $formattedAmount원'
            : '$formattedAmount원';
      } catch (_) {}
    }

    // salary 사용 (상세 API fallback)
    if (salary != null) {
      try {
        final salaryNum = double.parse(salary.toString());
        final formattedSalary = salaryNum.toInt().toString().replaceAllMapped(
              RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
              (Match m) => '${m[1]},',
            );

        switch (salaryType.toLowerCase()) {
          case 'hourly':
          case 'hour':
            return '시급 $formattedSalary원';
          case 'daily':
            return '일급 $formattedSalary원';
          case 'project':
            return '건당 $formattedSalary원';
          default:
            return '$formattedSalary원';
        }
      } catch (_) {}
    }

    return '';
  }

  /// 주변 검색 + 직잡 검색 버튼 Row
  Widget _buildSearchButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 상단 텍스트 (한 줄씩 노출 애니메이션)
        _AnimatedIntroTextCorp(),
        SizedBox(height: 16.h),
        // 버튼 Row
        LayoutBuilder(
          builder: (context, constraints) {
            final screenW = MediaQuery.of(context).size.width;
            const hPad = 10;
            const spacing = 10;
            const ratio = 0.50;
            final cardWidth = (screenW - hPad * 2 - spacing) / 2;
            final cardHeight = cardWidth / ratio;
            final buttonH = cardHeight * 0.5;

            return Row(
              children: [
                // 주변 검색 버튼 (노란색-초록색 그라데이션)
                Expanded(
                  child: _LiquidGlassButtonCorp(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SearchMainPage(
                          currentUserType: 'corp',
                          initialTabIndex: 0,
                        ),
                      ),
                    ),
                    gradientColors: [
                      const Color(0xFFEAB349), // 노란색
                      const Color(0xFF4CAF50), // 초록색
                    ],
                    height: buttonH,
                    icon: Image.asset('assets/daily/near_map.webp',
                        fit: BoxFit.contain),
                    label: '주변 인재 검색',
                  ),
                ),
                SizedBox(width: 10.w),
                // 직잡 검색 버튼 (파란색-보라색 그라데이션)
                Expanded(
                  child: _LiquidGlassButtonCorp(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JobPostListPage(
                          currentUserType: 'corp',
                        ),
                      ),
                    ),
                    gradientColors: [
                      const Color(0xFF2196F3), // 파란색
                      const Color(0xFF9C27B0), // 보라색
                    ],
                    height: buttonH,
                    icon: Image.asset('assets/icon_img/gicjob/with.webp',
                        fit: BoxFit.contain),
                    label: '직잡 검색',
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
  ) {
    return GestureDetector(
      onTap: () async {
        // ✅ 프로필 미입력 시 프로필 등록 팝업 표시
        if (!_hasProfile) {
          await ProfileRequiredPopup.show(
            context: context,
            userType: 'corp',
            corpId: widget.corpId,
          );
          // ✅ 팝업에서 돌아온 후 프로필 상태 재확인
          if (mounted) {
            await _checkCorpProfile();
            // 프로필 완료 시 데이터도 새로고침
            if (_hasProfile) {
              _fetchDataFromServer();
            }
          }
          return;
        }

        // 신고 모드일 경우 신고 다이얼로그 표시
        if (_isReportMode) {
          _showReportDialog(item);
          return;
        }

        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchUserCardFromCorp(
              userId: item['userId'].toString(),
              corpId: widget.corpId,
              userData: item,
              matchScore: item['matchScore'],
              isLiked: item['isLiked'] ?? false,
              summaryText: item['summary'] ?? 'AI 요약 없음',
              allUsers: _allData,
              currentIndex: index,
              item: {},
              corpShortformUrl: item['corpShortformUrl'],
              onLike: (bool liked) {
                _onLikeChanged(item['userId'].toString(), liked);
              },
              adType: '',
              viewerId: '',
            ),
          ),
        );

        // ✅ 상세 화면에서 돌아올 때 데이터 새로고침 (지원 상태 변경 반영)
        if (mounted) {
          _fetchDataFromServer();
        }
      },
      child: Stack(
        children: [
          ColorFiltered(
            colorFilter: _isReportMode
                ? ColorFilter.mode(
                    Colors.orange.withOpacity(0.3),
                    BlendMode.srcATop,
                  )
                : const ColorFilter.mode(
                    Colors.transparent,
                    BlendMode.dst,
                  ),
            child: _buildActualCard(item),
          ),
          // ✅ 프로필 미입력 시 자물쇠 오버레이 표시
          if (!_hasProfile)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[800]!.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Center(
                  child: Container(
                    width: 80.w,
                    height: 80.w,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock_outline,
                      size: 40.sp,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActualCard(Map<String, dynamic> item) {
    String ageFrom(String iso) {
      try {
        final parsed = DateTime.parse(iso);
        final now = DateTime.now();
        var age = now.year - parsed.year;
        if (now.month < parsed.month ||
            (now.month == parsed.month && now.day < parsed.day)) {
          age--;
        }
        return '$age세';
      } catch (_) {
        return '';
      }
    }

    String shortRegion(String full) {
      final parts = full.split(RegExp(r'\s+'));
      return parts.length >= 2 ? '${parts[0]} ${parts[1]}' : full;
    }

    // ✅ 유저 이름: name 필드의 첫 글자 제외 마스킹 처리
    final String rawName = item['userName']?.toString() ?? '';
    final String userName = maskName(rawName);
    final String birthdate = (item['birthdate'] ?? '').toString();
    final String age = ageFrom(birthdate);
    final String region = shortRegion((item['address'] ?? '').toString());

    String career = (item['career'] ?? '').toString();
    final dynamic rawCareerCount = item['careerCount'];
    final int? careerCount =
        rawCareerCount is num ? rawCareerCount.toInt() : null;
    if (career.trim().isEmpty && careerCount != null) {
      career = careerCount > 0 ? '있음' : '없음';
    }

    final List<String> jobs = parseStringList(item['userJobs']);
    final String userJobs = jobs.join(', ');
    final String userWorkTypes = (item['userWorkTypes'] ?? '').toString();
    final String? userImage = item['userImage']?.toString();
    final bool isLiked = item['isLiked'] == true;
    // 유저가 기업에 지원했는지 여부 (hasApplied 필드 사용)
    final bool hasUserApplied = item['hasApplied'] == true;

    final borderRadius = BorderRadius.circular(28);
    final textShadows = [
      Shadow(
        color: Colors.black.withOpacity(0.42),
        offset: const Offset(0, 1),
        blurRadius: 6,
      ),
      Shadow(
        color: Colors.black.withOpacity(0.24),
        offset: const Offset(0, 2),
        blurRadius: 11,
      ),
    ];

    final List<String> infoTexts = [];
    final String displayAge = age.isNotEmpty ? age : birthdate;
    if (displayAge.trim().isNotEmpty) infoTexts.add('나이: $displayAge');
    if (region.trim().isNotEmpty) infoTexts.add('지역: $region');
    if (userWorkTypes.trim().isNotEmpty) {
      infoTexts.add('근로 형태: $userWorkTypes');
    }

    final bool hasCareerFlag = career.trim().isNotEmpty || careerCount != null;
    final bool isExperienced = (careerCount != null && careerCount > 0) ||
        career.contains('있') ||
        career.contains('유');
    if (hasCareerFlag) {
      infoTexts.add('경력: ${isExperienced ? '있음' : '없음'}');
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _UserCardBackground(
                imageUrl: userImage, hasUserApplied: hasUserApplied),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.0),
                    Colors.black.withOpacity(0.15),
                    Colors.black.withOpacity(0.3),
                  ],
                ),
              ),
            ),
            if (isLiked)
              Positioned(
                top: 24.w,
                right: 24.w,
                child: Icon(
                  Icons.favorite,
                  color: Colors.red,
                  size: 32.sp,
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            Positioned(
              left: 24.w,
              right: 24.w,
              bottom: 32.h,
              child: hasUserApplied
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          userName.isEmpty ? '이름' : userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 30.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFamily: 'NotoSansKR',
                            shadows: textShadows,
                          ),
                        ),
                        if (infoTexts.isNotEmpty) ...[
                          SizedBox(height: 16.h),
                          ...infoTexts.map(
                            (text) => Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                  fontFamily: 'NotoSansKR',
                                  shadows: textShadows,
                                ),
                              ),
                            ),
                          ),
                        ],
                        SizedBox(height: 26.h),
                        Row(
                          children: [
                            Expanded(
                              child: _PrimaryActionChip(
                                icon: Icons.work_outline,
                                label: userJobs.trim().isNotEmpty
                                    ? userJobs
                                    : '정보 없음',
                              ),
                            ),
                            SizedBox(width: 20.w),
                            const _MagnifierButton(),
                          ],
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          userName.isEmpty ? '이름' : userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 30.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFamily: 'NotoSansKR',
                            shadows: textShadows,
                          ),
                        ),
                        if (infoTexts.isNotEmpty) ...[
                          SizedBox(height: 16.h),
                          ...infoTexts.map(
                            (text) => Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                  fontFamily: 'NotoSansKR',
                                  shadows: textShadows,
                                ),
                              ),
                            ),
                          ),
                        ],
                        SizedBox(height: 26.h),
                        Row(
                          children: [
                            Expanded(
                              child: _PrimaryActionChip(
                                icon: Icons.work_outline,
                                label: userJobs.trim().isNotEmpty
                                    ? userJobs
                                    : '정보 없음',
                              ),
                            ),
                            SizedBox(width: 20.w),
                            const _MagnifierButton(),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CareerBadge extends StatelessWidget {
  const _CareerBadge({required this.label, required this.isPositive});

  final String label;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    final Color baseColor =
        isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(999.r),
        border: Border.all(color: baseColor.withValues(alpha: 0.6), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          fontFamily: 'NotoSansKR',
        ),
      ),
    );
  }
}

class _UserCardBackground extends StatelessWidget {
  const _UserCardBackground(
      {required this.imageUrl, required this.hasUserApplied});

  final String? imageUrl;
  final bool hasUserApplied;

  @override
  Widget build(BuildContext context) {
    // 이미지가 없는 경우 기본 이미지 표시
    if (imageUrl == null || imageUrl!.isEmpty) {
      return Image.asset(
        'assets/icon_img/match/no_img_user.webp',
        fit: BoxFit.cover,
      );
    }

    // 유저가 지원한 경우 이미지 그대로 표시
    if (hasUserApplied) {
      return WatermarkedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: Container(color: Colors.black12),
        errorWidget: Image.asset(
          'assets/icon_img/match/no_img_user.webp',
          fit: BoxFit.cover,
        ),
      );
    }

    // 유저가 지원하지 않은 경우 블러 처리 + 안내 문구
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: WatermarkedNetworkImage(
            imageUrl: imageUrl!,
            fit: BoxFit.cover,
            placeholder: Container(color: Colors.black12),
            errorWidget: Image.asset(
              'assets/icon_img/match/no_img_user.webp',
              fit: BoxFit.cover,
            ),
          ),
        ),
        // 안내 문구 (이미지 1/3 위치)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: 0,
          child: Align(
            alignment: const Alignment(0, -0.33),
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 24.w),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                '해당 지원자는 아직 지원하지 않았습니다.\n지원 후 사진이 공개됩니다.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MatchCardCarousel extends StatefulWidget {
  const _MatchCardCarousel({
    required this.items,
    required this.itemBuilder,
  });

  final List<Map<String, dynamic>> items;
  final Widget Function(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
  ) itemBuilder;

  @override
  State<_MatchCardCarousel> createState() => _MatchCardCarouselState();
}

class _MatchCardCarouselState extends State<_MatchCardCarousel> {
  late final PageController _controller;
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.88);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(int index) {
    if (index < 0 || index >= widget.items.length) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: widget.items.length,
          onPageChanged: (index) => setState(() => _current = index),
          itemBuilder: (context, index) {
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: widget.itemBuilder(context, widget.items[index], index),
            );
          },
        ),
        if (widget.items.length > 1)
          Positioned(
            left: 0,
            child: _CarouselArrow(
              icon: Icons.chevron_left,
              enabled: _current > 0,
              onTap: () => _animateTo(_current - 1),
            ),
          ),
        if (widget.items.length > 1)
          Positioned(
            right: 0,
            child: _CarouselArrow(
              icon: Icons.chevron_right,
              enabled: _current < widget.items.length - 1,
              onTap: () => _animateTo(_current + 1),
            ),
          ),
      ],
    );
  }
}

class _CarouselArrow extends StatelessWidget {
  const _CarouselArrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 0.85 : 0.3,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
          decoration: enabled
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color.fromARGB(60, 0, 0, 0),
                      blurRadius: 8.r,
                      offset: Offset(0, 2),
                    ),
                  ],
                )
              : const BoxDecoration(),
          child: Icon(icon, color: Colors.white70, size: 30.sp),
        ),
      ),
    );
  }
}

class _PrimaryActionChip extends StatelessWidget {
  const _PrimaryActionChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(80, 0, 0, 0),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 20.sp,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MagnifierButton extends StatelessWidget {
  const _MagnifierButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color.fromARGB(77, 0, 0, 0),
            blurRadius: 20,
            offset: Offset(0, 0),
          ),
        ],
      ),
      child: Icon(
        Icons.search,
        color: Colors.white,
        size: 32.sp,
      ),
    );
  }
}

// ✅ 다음 카드 추천까지 남은 시간 타이머
class _NextRefreshTimerCorp extends StatefulWidget {
  const _NextRefreshTimerCorp({required this.cacheTime});

  final DateTime? cacheTime;

  @override
  State<_NextRefreshTimerCorp> createState() => _NextRefreshTimerCorpState();
}

class _NextRefreshTimerCorpState extends State<_NextRefreshTimerCorp> {
  late Stream<int> _timerStream;

  @override
  void initState() {
    super.initState();
    _timerStream = Stream.periodic(const Duration(minutes: 1), (i) => i);
  }

  String _formatRemainingTime() {
    if (widget.cacheTime == null) return '새로고침 대기중';

    final expireTime = widget.cacheTime!.add(kCacheDuration);
    final remaining = expireTime.difference(DateTime.now());

    if (remaining.isNegative) return '새로운 추천 준비됨';

    final hours = remaining.inHours;
    final minutes = remaining.inMinutes % 60;

    if (hours > 0) {
      return '$hours시간 ${minutes}분 후 새로운 추천';
    } else if (minutes > 0) {
      return '$minutes분 후 새로운 추천';
    } else {
      return '곧 새로운 추천';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _timerStream,
      builder: (context, snapshot) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.access_time_rounded,
              size: 11.sp,
              color: Colors.grey[500],
            ),
            SizedBox(width: 4.w),
            Text(
              _formatRemainingTime(),
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w400,
                color: Colors.grey[500],
                fontFamily: 'NotoSansKR',
              ),
            ),
          ],
        );
      },
    );
  }
}

// ✅ 카드 섞기 아이콘 버튼 (레인보우 하이라이트 효과)
class _ShuffleIconButtonCorp extends StatefulWidget {
  const _ShuffleIconButtonCorp({
    required this.isShuffling,
    required this.onTap,
    this.isLarge = false,
  });

  final bool isShuffling;
  final VoidCallback onTap;
  final bool isLarge; // ✅ 2배 크기 옵션

  @override
  State<_ShuffleIconButtonCorp> createState() => _ShuffleIconButtonCorpState();
}

class _ShuffleIconButtonCorpState extends State<_ShuffleIconButtonCorp>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();

    _rotationAnimation =
        Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ✅ isLarge일 때 크기 조정 (높이 줄임)
    final horizontalPadding = widget.isLarge ? 32.w : 16.w;
    final verticalPadding = widget.isLarge ? 8.h : 5.h;
    final fontSize = widget.isLarge ? 16.sp : 11.sp;
    final borderRadius = widget.isLarge ? 14.r : 12.r;
    final borderWidth = widget.isLarge ? 2.0 : 1.5;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // ✅ 흰색 하이라이트 (깜빡임 효과)
        final highlightOpacity = (0.3 +
            0.4 * ((math.sin(_rotationAnimation.value * math.pi * 2) + 1) / 2));

        return GestureDetector(
          onTap: widget.isShuffling ? null : widget.onTap,
          child: Container(
            width: widget.isLarge ? 180.w : null,
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: verticalPadding,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              color: Colors.white,
              border: widget.isShuffling
                  ? null
                  : Border.all(
                      color:
                          const Color(0xFFEAB349).withOpacity(highlightOpacity),
                      width: borderWidth,
                    ),
              boxShadow: widget.isShuffling
                  ? null
                  : [
                      BoxShadow(
                        color: const Color(0xFFEAB349)
                            .withOpacity(highlightOpacity * 0.5),
                        blurRadius: widget.isLarge ? 10 : 6,
                        spreadRadius: widget.isLarge ? 1 : 0,
                      ),
                    ],
            ),
            child: Text(
              '다시 뽑기!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFEAB349),
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 점선 테두리를 그리는 CustomPainter (Corp용)
class _DashedBorderPainterCorp extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double borderRadius;
  final double dashWidth;
  final double dashSpace;

  _DashedBorderPainterCorp({
    required this.color,
    required this.strokeWidth,
    required this.borderRadius,
    required this.dashWidth,
    required this.dashSpace,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path();
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(borderRadius),
    );

    path.addRRect(rect);

    final dashPath = _createDashedPath(path, dashWidth, dashSpace);
    canvas.drawPath(dashPath, paint);
  }

  Path _createDashedPath(Path source, double dashWidth, double dashSpace) {
    final Path dest = Path();
    for (final metric in source.computeMetrics()) {
      double distance = 0.0;
      bool draw = true;
      while (distance < metric.length) {
        final double length = draw ? dashWidth : dashSpace;
        if (distance + length > metric.length) {
          if (draw) {
            dest.addPath(
              metric.extractPath(distance, metric.length),
              Offset.zero,
            );
          }
          break;
        }
        if (draw) {
          dest.addPath(
            metric.extractPath(distance, distance + length),
            Offset.zero,
          );
        }
        distance += length;
        draw = !draw;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// ✅ 한 줄씩 노출되는 인트로 텍스트 애니메이션 (Corp용)
class _AnimatedIntroTextCorp extends StatefulWidget {
  const _AnimatedIntroTextCorp();

  @override
  State<_AnimatedIntroTextCorp> createState() => _AnimatedIntroTextCorpState();
}

class _AnimatedIntroTextCorpState extends State<_AnimatedIntroTextCorp>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _firstLineAnimation;
  late Animation<double> _secondLineAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    // 첫 번째 줄 애니메이션
    _firstLineAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    // 두 번째 줄 애니메이션 (첫 번째 줄 이후 시작)
    _secondLineAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
    );

    _controller.forward();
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
        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 0.h),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.25),
                    Colors.white.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Opacity(
                    opacity: _firstLineAnimation.value,
                    child: Transform.translate(
                      offset: Offset(0, 10 * (1 - _firstLineAnimation.value)),
                      child: Text(
                        '마음에 드는 채용건이 없으시다면,',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                          fontFamily: 'NotoSansKR',
                          shadows: [
                            Shadow(
                              color: Colors.white.withOpacity(0.8),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Opacity(
                    opacity: _secondLineAnimation.value,
                    child: Transform.translate(
                      offset: Offset(0, 10 * (1 - _secondLineAnimation.value)),
                      child: Text(
                        '아래 기능을 통해 직접 찾아보세요!',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                          fontFamily: 'NotoSansKR',
                          shadows: [
                            Shadow(
                              color: Colors.white.withOpacity(0.8),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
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
        );
      },
    );
  }
}

/// ✅ 리퀴드 글래스 디자인 버튼 (Corp용)
class _LiquidGlassButtonCorp extends StatelessWidget {
  final VoidCallback onTap;
  final List<Color> gradientColors;
  final double height;
  final Widget icon;
  final String label;

  const _LiquidGlassButtonCorp({
    required this.onTap,
    required this.gradientColors,
    required this.height,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final buttonWidth = constraints.maxWidth;
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: buttonWidth,
              height: height,
              child: Stack(
                children: [
                  // 배경 그라데이션 (전체 영역 채우기)
                  Container(
                    width: buttonWidth,
                    height: height,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: gradientColors,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  // 리퀴드 글래스 효과 (전체 영역 채우기)
                  Container(
                    width: buttonWidth,
                    height: height,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        width: buttonWidth,
                        height: height,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withOpacity(0.25),
                              Colors.white.withOpacity(0.1),
                              Colors.white.withOpacity(0.05),
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.4),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // 콘텐츠 (아이콘 + 텍스트)
                  Container(
                    width: buttonWidth,
                    height: height,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          height: height * 0.45,
                          child: icon,
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            fontFamily: 'NotoSansKR',
                            shadows: [
                              Shadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
