import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form_main.dart';
import 'package:trustjob/components/popup/msgbox.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

// ───────────────────────────────────────────────────────────────────────────────
class SubscriptionPage extends StatefulWidget {
  final String userId;
  final String corpId;
  final String currentUserType;
  final int? initialCoin; // ✅ MyInfoPage의 coin을 전달받아 초기 노출

  const SubscriptionPage({
    super.key,
    required this.userId,
    required this.corpId,
    required this.currentUserType,
    this.initialCoin, // ✅ 선택 인자
  });

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage>
    with TickerProviderStateMixin {
  final _iap = InAppPurchase.instance;
  late StreamSubscription<List<PurchaseDetails>> _sub;

  List<ProductDetails> _products = [];
  bool _loading = true;
  late String? _corpId;
  bool isAPurchased = false;
  bool isBPurchased = false;
  bool isCPurchased = false;
  bool isSearchPurchased = false; // ✅ 검색 열기 활성 여부
  bool isSearchAPurchased = false; // ✅ 서치A 광고
  bool isSearchBPurchased = false; // ✅ 서치B 광고
  bool isSearchCPurchased = false; // ✅ 서치C 광고

  // ✅ 같은 그룹 내 하나라도 구매했는지 (그룹 단위 비활성화용)
  bool get isAnyMainAdPurchased => isAPurchased || isBPurchased || isCPurchased;
  bool get isAnySearchAdPurchased =>
      isSearchAPurchased || isSearchBPurchased || isSearchCPurchased;

  // 🔒 이미 다른 기업이 사용 중인지
  bool isALocked = false;
  bool isBLocked = false;
  bool isCLocked = false;
  bool isSearchALocked = false;
  bool isSearchBLocked = false;
  bool isSearchCLocked = false;

  // ⏱️ 다른 기업이 점유 중인 광고의 만료 시간
  DateTime? _lockedAExpiresAt;
  DateTime? _lockedBExpiresAt;
  DateTime? _lockedCExpiresAt;
  DateTime? _lockedSearchAExpiresAt;
  DateTime? _lockedSearchBExpiresAt;
  DateTime? _lockedSearchCExpiresAt;

  int userCoin = 0; // 보유 씨앗 (서버에서 가져옴)
  final userId = "123"; // 예제 user_id

  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  // 🔐 중복 클릭 방지: 현재 처리 중인 상품 ID
  String? _processingItemId;

  // ✅ 초기 데이터 로딩 완료 여부
  bool _isDataLoaded = false;

  // 💳 결제 진행 중 플래그 (로딩 오버레이용)
  bool _isPurchasing = false;

  // ⏱️ 만료 시간 (카운트다운용)
  DateTime? _mainAdExpiresAt; // 메인 광고 만료 시간
  DateTime? _searchAdExpiresAt; // 검색 광고 만료 시간
  Timer? _countdownTimer; // 카운트다운 타이머

  // 탭 컨트롤러
  late TabController _tabController;

  // 광고 섹션 확장 상태 (사용 안 함 - 광고 등록 섹션으로 통합됨)
  // bool _isDailyAdExpanded = false;
  // bool _isSearchAdExpanded = false;

  // 검색 섹션 그라데이션 애니메이션
  AnimationController? _searchGradientController;
  Animation<double>? _searchGradientAnimation;
  bool _isSearchSelected = false;

  // 광고 등록 섹션 상태
  String? _selectedDailyGrade; // 'frontier', 'prime', 'basic'
  String? _selectedSearchGrade; // 'frontier', 'prime', 'basic'
  AnimationController? _dailyLottieController;
  AnimationController? _searchLottieController;
  int _dailyRepeatCount = 0;
  int _searchRepeatCount = 0;

  // 담기 버튼 애니메이션
  AnimationController? _dailyAddButtonController;
  AnimationController? _searchAddButtonController;

  // EVENT 텍스트 애니메이션
  AnimationController? _eventTextController;

  // 장바구니 상태
  List<Map<String, dynamic>> _cartItems = []; // 장바구니 아이템 리스트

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

  final coinProducts = [
    {'name': '150씨앗', 'productId': 'seed_1200'},
    {'name': '300씨앗', 'productId': 'seed_2200'},
    {'name': '700씨앗', 'productId': 'seed_4900'},
    {'name': '1,500씨앗', 'productId': 'seed_9900'},
    {'name': '3,500씨앗', 'productId': 'seed_19900'},
    {'name': '8,000씨앗', 'productId': 'seed_49000'},
  ];
  final purchasableItems = [
    {
      'name': '검색 열기',
      'icon': Icons.lock_open,
      'desc':
          '"필요한 인재를 직접 찾아보세요"\n\n🔹 유저 검색 기능 활성화\n🔹 7일간 무제한 검색\n🔹 조건별 필터링 가능\n🔹 적극적 채용에 필수',
      'cost': 3500,
      'product_id': 'search_unlock',
    },
    {
      'name': '프론티어(7일)',
      'icon': Icons.star,
      'desc':
          '"오늘의 첫 만남을 독점하세요"\n\n🔹 메인 첫 화면 최상단 노출\n🔹 자동 슬라이드로 높은 주목도 확보\n🔹 업종 무관, 지원자 유입 극대화\n🔹 최고의 프리미엄 광고',
      'cost': 7000,
      'product_id': 'corp_ad_A',
    },
    {
      'name': '프라임(7일)',
      'icon': Icons.star,
      'desc':
          '“눈에 띄는 자리가 곧 기회입니다”\n\n🔹 메인 슬라이드 2번째 위치\n🔹 적정 노출 + 안정적인 지원 흐름\n🔹 예산 대비 가장 효율적\n🔹 노출 순위 고정 보장',
      'cost': 4000,
      'product_id': 'corp_ad_B',
    },
    {
      'name': '베이직(7일)',
      'icon': Icons.star,
      'desc':
          '“가장 합리적인 메인 노출”\n\n🔹 슬라이드 3번째 위치\n🔹 가성비 최고의 광고 상품\n🔹 구직자 경험 고려된 노출 주기',
      'cost': 2000,
      'product_id': 'corp_ad_C',
    },
    {
      'name': '핫스팟(7일)',
      'icon': Icons.search,
      'desc':
          '"바로 이 업종의 핵심 인재와 연결"\n\n🔹 검색 페이지 최상단 노출\n🔹 업종별 타겟팅 최적화\n🔹 메인 대비 50% 특가\n🔹 지원 직결 유입 극대화',
      'cost': 3500,
      'product_id': 'corp_ad_search_a',
    },
    {
      'name': '노멀 스팟(7일)',
      'icon': Icons.search,
      'desc':
          '"필요한 사람에게 정확히 도달하세요"\n\n🔹 검색 페이지 2번째 노출\n🔹 안정적인 지원자 유입\n🔹 메인 대비 50% 특가\n🔹 효율형 광고의 정석',
      'cost': 2000,
      'product_id': 'corp_ad_search_b',
    },
    {
      'name': '라이트 스팟(7일)',
      'icon': Icons.search,
      'desc':
          '"작은 시작이 큰 채용을 만듭니다"\n\n🔹 검색 페이지 3번째 노출\n🔹 최소 비용 최대 효율\n🔹 메인 대비 50% 특가\n🔹 합리적 가격의 검색 광고',
      'cost': 1000,
      'product_id': 'corp_ad_search_c',
    },
  ];

  final Map<String, int> productCoinMap = {
    'seed_1200': 150,
    'seed_2200': 300,
    'seed_4900': 700,
    'seed_9900': 1500,
    'seed_19900': 3500,
    'seed_49000': 8000,
  };

  final Map<String, String> productNameMap = {
    'seed_1200': '150씨앗',
    'seed_2200': '300씨앗',
    'seed_4900': '700씨앗',
    'seed_9900': '1,500씨앗',
    'seed_19900': '3,500씨앗',
    'seed_49000': '8,000씨앗',
  };

  // ────────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _scrollController.addListener(_handleScroll);

    // 검색 섹션 그라데이션 애니메이션 초기화
    _searchGradientController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _searchGradientAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _searchGradientController!,
        curve: Curves.easeInOut,
      ),
    );

    // 광고 등록 Lottie 애니메이션 컨트롤러 초기화
    _dailyLottieController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );
    _searchLottieController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );

    // 담기 버튼 애니메이션 컨트롤러 초기화 (상시 반복)
    _dailyAddButtonController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _searchAddButtonController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    // EVENT 텍스트 애니메이션 컨트롤러 초기화 (반복)
    _eventTextController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);

    debugPrint('[00] initState 호출');
    userCoin = widget.initialCoin ?? 0;
    _initializeAll(); // ✅ 모든 초기화를 순차적으로 실행
  }

  /// ✅ 모든 초기 데이터 로딩을 완료한 후 화면 표시
  Future<void> _initializeAll() async {
    try {
      // 1. corpId 로드
      await _loadCorpId();

      // 2. 동시에 실행 가능한 작업들을 병렬로 처리
      await Future.wait([
        _fetchUserCoin(),
        _loadPurchaseStatus(),
        _checkGlobalLocks(),
        _loadExpirationTimes(), // ⏱️ 만료 시간 로드
      ]);

      // 3. IAP 준비 (상품 정보 로딩)
      await _prepareIAP();

      // 4. ⏱️ 카운트다운 타이머 시작
      _startCountdownTimer();
    } catch (e) {
      debugPrint('❌ 초기화 실패: $e');
    } finally {
      // ✅ 모든 로딩 완료
      if (mounted) {
        setState(() {
          _isDataLoaded = true;
        });
        // 초기 선택: 데일리 탭 + 잔여 수량이 있는 가격이 높은 상품
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _setInitialSelection();
          }
        });
      }
    }
  }

  /// 탭 변경 시 데이터 리로드
  void _onTabChanged() {
    if (!_tabController.indexIsChanging) return;

    // 상품 탭(index 0)으로 이동 시 광고 상태 리로드
    if (_tabController.index == 0) {
      debugPrint('[TAB] 상품 탭으로 전환 - 광고 상태 리로드');
      _reloadAdStatus();
    }
  }

  /// 광고 상태 리로드
  Future<void> _reloadAdStatus() async {
    await Future.wait([
      _loadPurchaseStatus(),
      _checkGlobalLocks(),
    ]);
    if (mounted) setState(() {});
  }

  /// 초기 선택 설정: 데일리 탭 + 잔여 수량이 있는 가격이 높은 상품
  void _setInitialSelection() {
    if (!mounted) return;

    setState(() {
      // 데일리: 프론티어 자동 선택 (구매 가능한 상품 우선, 없으면 첫 번째 탭 선택)
      if (!isALocked && !isAPurchased) {
        _selectedDailyGrade = 'frontier';
        _playDailyLottieAnimation();
      } else if (!isBLocked && !isBPurchased) {
        _selectedDailyGrade = 'prime';
        _playDailyLottieAnimation();
      } else if (!isCLocked && !isCPurchased) {
        _selectedDailyGrade = 'basic';
        _playDailyLottieAnimation();
      } else {
        // 모든 슬롯이 잠금/구매 상태일 때도 첫 번째 탭 선택
        _selectedDailyGrade = 'frontier';
        _playDailyLottieAnimation();
      }

      // 서치: 프론티어 자동 선택 (구매 가능한 상품 우선, 없으면 첫 번째 탭 선택)
      if (!isSearchALocked && !isSearchAPurchased) {
        _selectedSearchGrade = 'frontier';
        _playSearchLottieAnimation();
      } else if (!isSearchBLocked && !isSearchBPurchased) {
        _selectedSearchGrade = 'prime';
        _playSearchLottieAnimation();
      } else if (!isSearchCLocked && !isSearchCPurchased) {
        _selectedSearchGrade = 'basic';
        _playSearchLottieAnimation();
      } else {
        // 모든 슬롯이 잠금/구매 상태일 때도 첫 번째 탭 선택
        _selectedSearchGrade = 'frontier';
        _playSearchLottieAnimation();
      }
    });
  }

  /// ⏱️ 만료 시간 로드
  Future<void> _loadExpirationTimes() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null) return;

    try {
      // 메인 광고 만료 시간 조회
      final mainRes = await http.get(Uri.parse(
          '${AppConfig.apiBaseUrl}/ads/my_active?corp_id=$corpId&group=MAIN'));
      if (mainRes.statusCode == 200) {
        final data = jsonDecode(mainRes.body);
        if (data['expires_at'] != null) {
          _mainAdExpiresAt = DateTime.parse(data['expires_at']);
        }
      }

      // 검색 광고 만료 시간 조회
      final searchRes = await http.get(Uri.parse(
          '${AppConfig.apiBaseUrl}/ads/my_active?corp_id=$corpId&group=SEARCH'));
      if (searchRes.statusCode == 200) {
        final data = jsonDecode(searchRes.body);
        if (data['expires_at'] != null) {
          _searchAdExpiresAt = DateTime.parse(data['expires_at']);
        }
      }
    } catch (e) {
      debugPrint('⏱️ 만료 시간 로드 실패: $e');
    }
  }

  /// ⏱️ 카운트다운 타이머 시작
  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // 만료 체크
      final now = DateTime.now();
      bool needsRefresh = false;

      // 내 광고 만료 체크
      if (_mainAdExpiresAt != null && _mainAdExpiresAt!.isBefore(now)) {
        _mainAdExpiresAt = null;
        needsRefresh = true;
      }
      if (_searchAdExpiresAt != null && _searchAdExpiresAt!.isBefore(now)) {
        _searchAdExpiresAt = null;
        needsRefresh = true;
      }

      // ✅ 다른 기업 점유 광고 만료 체크 (자동 새로고침)
      if (_lockedAExpiresAt != null && _lockedAExpiresAt!.isBefore(now)) {
        _lockedAExpiresAt = null;
        needsRefresh = true;
      }
      if (_lockedBExpiresAt != null && _lockedBExpiresAt!.isBefore(now)) {
        _lockedBExpiresAt = null;
        needsRefresh = true;
      }
      if (_lockedCExpiresAt != null && _lockedCExpiresAt!.isBefore(now)) {
        _lockedCExpiresAt = null;
        needsRefresh = true;
      }
      if (_lockedSearchAExpiresAt != null &&
          _lockedSearchAExpiresAt!.isBefore(now)) {
        _lockedSearchAExpiresAt = null;
        needsRefresh = true;
      }
      if (_lockedSearchBExpiresAt != null &&
          _lockedSearchBExpiresAt!.isBefore(now)) {
        _lockedSearchBExpiresAt = null;
        needsRefresh = true;
      }
      if (_lockedSearchCExpiresAt != null &&
          _lockedSearchCExpiresAt!.isBefore(now)) {
        _lockedSearchCExpiresAt = null;
        needsRefresh = true;
      }

      // 만료된 항목이 있으면 상태 갱신
      if (needsRefresh) {
        _loadPurchaseStatus();
        _checkGlobalLocks();
      }

      if (mounted) setState(() {});
    });
  }

  /// ⏱️ 남은 시간 포맷팅
  String _formatRemainingTime(DateTime expiresAt) {
    final now = DateTime.now();
    final diff = expiresAt.difference(now);
    if (diff.isNegative) return '만료됨';

    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;
    final seconds = diff.inSeconds % 60;

    if (hours > 0) {
      return '${hours}시간 ${minutes}분 ${seconds}초';
    } else if (minutes > 0) {
      return '${minutes}분 ${seconds}초';
    } else {
      return '${seconds}초';
    }
  }

  Future<void> _loadPurchaseStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null) return;

    try {
      final resultA = await checkAPurchased(corpId);
      final resultB = await checkBPurchased(corpId);
      final resultC = await checkCPurchased(corpId);
      final resultSearch = await checkSearchPurchased(corpId);
      final resultSearchA = await checkSearchAdPurchased(corpId, 'SEARCH_A');
      final resultSearchB = await checkSearchAdPurchased(corpId, 'SEARCH_B');
      final resultSearchC = await checkSearchAdPurchased(corpId, 'SEARCH_C');
      if (mounted) {
        setState(() {
          isAPurchased = resultA;
          isBPurchased = resultB;
          isCPurchased = resultC;
          isSearchPurchased = resultSearch;
          isSearchAPurchased = resultSearchA;
          isSearchBPurchased = resultSearchB;
          isSearchCPurchased = resultSearchC;
        });
      }
    } catch (e) {
      print("❌ 광고 구매 여부 로딩 실패: $e");
    }
  }

  Future<bool> checkSearchPurchased(String corpId) async {
    final res = await http.get(Uri.parse(
      '${AppConfig.apiBaseUrl}/purchase/corp/check_purchase?corp_id=$corpId&usage_type=검색 열기',
    ));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkSearchAdPurchased(String corpId, String adType) async {
    final usageType = adType == 'SEARCH_A'
        ? '서치A광고'
        : adType == 'SEARCH_B'
            ? '서치B광고'
            : '서치C광고';
    final res = await http.get(Uri.parse(
      '${AppConfig.apiBaseUrl}/purchase/corp/check_purchase?corp_id=$corpId&usage_type=$usageType',
    ));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<void> _loadCorpId() async {
    // ✅ 이미 생성자에서 corpId를 필수로 받으므로 그대로 사용
    _corpId = widget.corpId;
    debugPrint("✅ corpId 불러옴(위젯): $_corpId");
  }

  /// 서버에서 보유 씨앗 가져오기
  Future<void> _fetchUserCoin() async {
    if (_corpId == null) return; // 회사 ID 없으면 실행 안함

    try {
      final url = Uri.parse(
          '${AppConfig.apiBaseUrl}/purchase/corp/total_balance?corp_id=$_corpId');
      final res = await http.get(url);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            userCoin = int.tryParse(data['balance'].toString()) ??
                0; // ← 여기서 문자열을 int로 변환
          });
        }
      } else {
        debugPrint("보유 씨앗 가져오기 실패 ${res.statusCode}");
      }
    } catch (e) {
      debugPrint("보유 씨앗 가져오기 오류 $e");
    }
  }

  // ───────── 다른 기업이 활성화한 광고 존재 여부 및 만료 시간 ─────────
  Future<void> _checkGlobalLocks() async {
    final prefs = await SharedPreferences.getInstance();
    final myCorpId = prefs.getString('corpId') ?? '';

    // 잠금 여부와 만료 시간을 함께 반환
    Future<Map<String, dynamic>> checkLock(String type) async {
      final url = Uri.parse(
          '${AppConfig.apiBaseUrl}/ads/lock_info?ad_type=$type&corp_id=$myCorpId');
      final res = await http.get(url);
      if (res.statusCode != 200) return {'locked': false, 'expires_at': null};
      final data = jsonDecode(res.body);
      return {
        'locked': data['locked'] == true,
        'expires_at': data['expires_at'],
      };
    }

    final results = await Future.wait([
      checkLock('A'),
      checkLock('B'),
      checkLock('C'),
      checkLock('SEARCH_A'),
      checkLock('SEARCH_B'),
      checkLock('SEARCH_C'),
    ]);
    if (!mounted) return;
    setState(() {
      isALocked = results[0]['locked'];
      isBLocked = results[1]['locked'];
      isCLocked = results[2]['locked'];
      isSearchALocked = results[3]['locked'];
      isSearchBLocked = results[4]['locked'];
      isSearchCLocked = results[5]['locked'];

      // 만료 시간 저장
      _lockedAExpiresAt = results[0]['expires_at'] != null
          ? DateTime.parse(results[0]['expires_at'])
          : null;
      _lockedBExpiresAt = results[1]['expires_at'] != null
          ? DateTime.parse(results[1]['expires_at'])
          : null;
      _lockedCExpiresAt = results[2]['expires_at'] != null
          ? DateTime.parse(results[2]['expires_at'])
          : null;
      _lockedSearchAExpiresAt = results[3]['expires_at'] != null
          ? DateTime.parse(results[3]['expires_at'])
          : null;
      _lockedSearchBExpiresAt = results[4]['expires_at'] != null
          ? DateTime.parse(results[4]['expires_at'])
          : null;
      _lockedSearchCExpiresAt = results[5]['expires_at'] != null
          ? DateTime.parse(results[5]['expires_at'])
          : null;
    });
  }

  /// 상품 구매 처리 (씨앗 차감)
  Future<void> _buyItem(Map<String, dynamic> item) async {
    final String productId = item['product_id'];

    // 🔐 중복 클릭 방지: 이미 처리 중이면 무시
    if (_processingItemId != null) {
      msgbox(context, '알림', '처리 중입니다. 잠시만 기다려주세요...', true, () {});
      return;
    }

    // ✅ 중복 구매 방지: 같은 그룹 내 이미 구매했거나 해당 슬롯이 잠긴 경우
    final bool isMainAdProduct = productId == 'corp_ad_A' ||
        productId == 'corp_ad_B' ||
        productId == 'corp_ad_C';
    final bool isSearchAdProduct = productId == 'corp_ad_search_a' ||
        productId == 'corp_ad_search_b' ||
        productId == 'corp_ad_search_c';

    final bool isAlreadyPurchasedOrLocked =
        (productId == 'search_unlock' && isSearchPurchased) ||
            // 메인 광고: 같은 그룹 내 하나라도 구매했으면 전체 비활성화
            (productId == 'corp_ad_A' && (isAnyMainAdPurchased || isALocked)) ||
            (productId == 'corp_ad_B' && (isAnyMainAdPurchased || isBLocked)) ||
            (productId == 'corp_ad_C' && (isAnyMainAdPurchased || isCLocked)) ||
            // 서치 광고: 같은 그룹 내 하나라도 구매했으면 전체 비활성화
            (productId == 'corp_ad_search_a' &&
                (isAnySearchAdPurchased || isSearchALocked)) ||
            (productId == 'corp_ad_search_b' &&
                (isAnySearchAdPurchased || isSearchBLocked)) ||
            (productId == 'corp_ad_search_c' &&
                (isAnySearchAdPurchased || isSearchCLocked));

    if (isAlreadyPurchasedOrLocked) {
      msgbox(context, '알림', '이미 구매했거나 다른 기업이 사용 중인 광고입니다.', true, () {});
      return;
    }

    final cost = item['cost'] as int;
    if (userCoin < cost) {
      msgbox(context, '알림', '씨앗이 부족합니다.', true, () {});
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null) return;

    // 🔐 처리 시작 - 중복 클릭 차단
    if (!mounted) return;
    setState(() {
      _processingItemId = productId;
    });

    final orderId = DateTime.now().millisecondsSinceEpoch.toString();
    String usageType = '';
    if (item['product_id'] == 'search_unlock') {
      usageType = '검색 열기';
    } else if (item['product_id'] == 'corp_ad_search_a') {
      usageType = '서치A광고';
    } else if (item['product_id'] == 'corp_ad_search_b') {
      usageType = '서치B광고';
    } else if (item['product_id'] == 'corp_ad_search_c') {
      usageType = '서치C광고';
    } else if (item['product_id'] == 'corp_ad_A') {
      usageType = 'A광고';
    } else if (item['product_id'] == 'corp_ad_B') {
      usageType = 'B광고';
    } else {
      usageType = 'C광고';
    }

    final body = {
      'corp_id': corpId,
      'product_id': item['product_id'],
      'use_quantity': cost,
      'usage_type': usageType,
      'order_id': orderId,
      'receipt': 'manual-$orderId',
    };

    try {
      // ⏱️ 타임아웃 설정: 15초
      final res = await http
          .post(
        Uri.parse('${AppConfig.apiBaseUrl}/purchase/corp/use'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      )
          .timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('요청 시간이 초과되었습니다. 네트워크를 확인해주세요.');
        },
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        // 광고 활성화 요청
        if (item['product_id'] != 'search_unlock') {
          String adType = '';
          if (item['product_id'] == 'corp_ad_A')
            adType = 'A';
          else if (item['product_id'] == 'corp_ad_B')
            adType = 'B';
          else if (item['product_id'] == 'corp_ad_C')
            adType = 'C';
          else if (item['product_id'] == 'corp_ad_search_a')
            adType = 'SEARCH_A';
          else if (item['product_id'] == 'corp_ad_search_b')
            adType = 'SEARCH_B';
          else if (item['product_id'] == 'corp_ad_search_c')
            adType = 'SEARCH_C';

          if (adType.isNotEmpty) {
            await http
                .post(
              Uri.parse('${AppConfig.apiBaseUrl}/ads/activate'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'corp_id': corpId,
                'ad_type': adType,
              }),
            )
                .timeout(
              const Duration(seconds: 10),
              onTimeout: () {
                // 광고 활성화 실패해도 계속 진행 (구매는 완료됨)
                debugPrint('광고 활성화 타임아웃 - 구매는 완료됨');
                return http.Response('{"success": false}', 408);
              },
            );
          }
        }

        if (mounted) {
          setState(() {
            userCoin -= cost;
            // 그룹 단위로 구매 상태 설정 (메인 광고 하나 구매 시 전체 비활성화)
            if (item['product_id'] == 'corp_ad_A' ||
                item['product_id'] == 'corp_ad_B' ||
                item['product_id'] == 'corp_ad_C') {
              isAPurchased = true;
              isBPurchased = true;
              isCPurchased = true;
            }
            // 서치 광고 하나 구매 시 서치 그룹 전체 비활성화
            if (item['product_id'] == 'corp_ad_search_a' ||
                item['product_id'] == 'corp_ad_search_b' ||
                item['product_id'] == 'corp_ad_search_c') {
              isSearchAPurchased = true;
              isSearchBPurchased = true;
              isSearchCPurchased = true;
            }
          });
        }

        // 2️⃣ 서버 기준 최신 잔액 동기화
        await _fetchUserCoin();

        // 3️⃣ 잠금/구매 상태 즉시 갱신
        await _checkGlobalLocks();
        await _loadPurchaseStatus();

        // 4️⃣ A광고 구매 후처리
        if (item['product_id'] == 'corp_ad_A') {
          await _handleAdPurchase(corpId);
        }

        if (mounted) {
          msgbox(context, '구매 완료', '${item['name']} 구매가 완료되었습니다.', true, () {});
        }
      } else {
        if (mounted) {
          // 경합 조건 실패 시 명확한 메시지
          String message = '구매 실패';
          if (data['message'] == 'ad_type_taken') {
            message = '다른 기업이 먼저 구매했습니다. 다른 광고를 선택해주세요.';
          } else if (data['message'] == 'active_ad_exists') {
            message = '이미 다른 광고를 사용 중입니다.';
          } else if (data['message'] != null) {
            message = '구매 실패: ${data['message']}';
          }

          msgbox(context, '구매 실패', message, true, () {});
        }

        // 실패 시 즉시 상태 갱신하여 UI 동기화
        await _checkGlobalLocks();
        await _loadPurchaseStatus();
      }
    } on Exception catch (e) {
      debugPrint('네트워크 오류: $e');
      if (mounted) {
        final errorMsg = e.toString().contains('시간이 초과')
            ? '네트워크가 불안정합니다. 다시 시도해주세요.'
            : '네트워크 연결을 확인해주세요.';
        msgbox(context, '오류', errorMsg, true, () {});
      }
    } catch (e) {
      debugPrint('서버 요청 실패: $e');
      if (mounted) {
        msgbox(context, '오류', '서버 요청 실패. 잠시 후 다시 시도해주세요.', true, () {});
      }
    } finally {
      // 🔓 처리 완료 - 중복 클릭 차단 해제
      if (mounted) {
        setState(() {
          _processingItemId = null;
        });
      }
    }
  }

  @override
  void dispose() {
    debugPrint('[99] dispose – purchaseStream 구독 해제');
    _countdownTimer?.cancel(); // ⏱️ 카운트다운 타이머 해제
    _searchGradientController?.dispose(); // 검색 섹션 그라데이션 애니메이션 해제
    _dailyLottieController?.dispose(); // 데일리 광고 Lottie 애니메이션 해제
    _searchLottieController?.dispose(); // 서치 광고 Lottie 애니메이션 해제
    _dailyAddButtonController?.dispose(); // 데일리 담기 버튼 애니메이션 해제
    _searchAddButtonController?.dispose(); // 서치 담기 버튼 애니메이션 해제
    _eventTextController?.dispose(); // EVENT 텍스트 애니메이션 해제
    _tabController.removeListener(_onTabChanged); // 탭 리스너 해제
    _tabController.dispose();
    _scrollController.dispose();
    _sub.cancel();
    super.dispose();
  }

  // ────────────────────────────────────────────────────────────────────────────
  Future<void> _prepareIAP() async {
    debugPrint('[01] _prepareIAP 시작');

    bool available = false;
    try {
      available = await _iap.isAvailable();
      debugPrint('[02] isAvailable → $available');
    } on PlatformException catch (e) {
      debugPrint('[02-E] isAvailable 예외 → $e');
    }

    if (!mounted) return;

    if (!available) {
      debugPrint('[03] 스토어 사용 불가 → 로딩 중지');
      setState(() => _loading = false);
      return;
    }

    debugPrint('[04] purchaseStream 구독 시작');
    _sub = _iap.purchaseStream.listen(
      _onPurchaseUpdated,
      onError: (e) => debugPrint('[04-E] 스트림 오류 → $e'),
    );

    // ✅ 미완료 구매 처리
    debugPrint('[04-1] 미완료 구매 확인 중...');
    await _restorePendingPurchases();

    await _loadProducts();
  }

  // ✅ 미완료 구매 복원 및 처리
  Future<void> _restorePendingPurchases() async {
    try {
      // ✅ 구매 복원 (Android/iOS 모두 지원)
      await _iap.restorePurchases();
      debugPrint('[RESTORE] 구매 복원 요청 완료 - purchaseStream을 통해 처리됨');

      // restorePurchases()는 복원된 구매를 purchaseStream으로 전달하므로
      // _onPurchaseUpdated()에서 자동으로 처리됩니다.
    } catch (e) {
      debugPrint('[RESTORE-E] 구매 복원 실패: $e');
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  Future<void> _loadProducts() async {
    debugPrint('📦 [PRODUCTS] 상품 정보 로딩 시작');
    debugPrint('[05] _loadProducts 호출');

    final ids = {
      'seed_1200',
      'seed_2200',
      'seed_4900',
      'seed_9900',
      'seed_19900',
      'seed_49000'
    };
    debugPrint('📦 [PRODUCTS] 요청할 상품 ID: $ids');

    final response = await _iap.queryProductDetails(ids);

    debugPrint('[06] queryProductDetails 결과'
        ' found=${response.productDetails.map((e) => e.id).toList()}'
        ' notFound=${response.notFoundIDs.toList()}');

    if (response.productDetails.isEmpty) {
      debugPrint('⚠️ [PRODUCTS] 경고: 로딩된 상품이 없습니다!');
      debugPrint('⚠️ [PRODUCTS] 에뮬레이터에서는 정상 동작하지 않습니다.');
      debugPrint('⚠️ [PRODUCTS] 실제 기기 또는 TestFlight에서 테스트하세요.');
    } else {
      debugPrint('✅ [PRODUCTS] ${response.productDetails.length}개 상품 로딩 성공');
      for (var p in response.productDetails) {
        debugPrint('  - ${p.id}: ${p.title} (${p.price})');
      }
    }

    if (mounted) {
      setState(() {
        _products = response.productDetails;
        _loading = false;
      });
    }
    debugPrint('📦 [PRODUCTS] 상품 로딩 완료 (_products.length=${_products.length})');
  }

  void _buy(ProductDetails pd) {
    debugPrint('💰 [BUY] 구매 시도 시작');
    debugPrint('[07] _buy → ${pd.id}');
    debugPrint('  - 상품명: ${pd.title}');
    debugPrint('  - 가격: ${pd.price}');
    debugPrint('  - 설명: ${pd.description}');
    debugPrint('  - 소모성 여부: ${_isConsumable(pd.id)}');

    // 현재 구매 중인 상품 ID 저장 (에러 처리용)
    _processingItemId = pd.id;

    // 💳 결제 진행 중 플래그 설정 (로딩 오버레이 표시)
    if (mounted) {
      setState(() {
        _isPurchasing = true;
      });
    }

    final param = PurchaseParam(productDetails: pd);

    try {
      _iap.buyConsumable(purchaseParam: param, autoConsume: false);
      debugPrint('💰 [BUY] buyConsumable 호출 완료 - Google Play 화면으로 이동 대기 중');
    } catch (e) {
      debugPrint('❌ [BUY] buyConsumable 호출 실패: $e');
      _processingItemId = null;
      if (mounted) {
        setState(() {
          _isPurchasing = false; // 실패 시 로딩 해제
        });
        msgbox(context, '오류', '구매 시작 실패: $e', true, () {});
      }
    }
  }

  // ───────────────────────── 구매 콜백 ─────────────────────────────────────────
  Future<void> _onPurchaseUpdated(List<PurchaseDetails> details) async {
    debugPrint('🎯 [IAP] _onPurchaseUpdated 호출됨, 구매 건수: ${details.length}');

    for (final p in details) {
      debugPrint('🎯 [IAP] 구매 상태: ${p.status}, 상품ID: ${p.productID}');

      if (p.status == PurchaseStatus.error) {
        debugPrint('❌ [IAP] 구매 실패: ${p.error?.message}');
        if (mounted) {
          setState(() {
            _isPurchasing = false; // 💳 에러 시 로딩 해제
          });
          msgbox(context, '구매 실패', '${p.error?.message ?? '알 수 없는 오류'}', true,
              () {});
        }
        if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        _processingItemId = null;
        continue;
      }

      if (p.status == PurchaseStatus.pending) {
        debugPrint('⏳ [IAP] 구매 대기 중...');
        continue;
      }

      if (p.status == PurchaseStatus.canceled) {
        debugPrint('🚫 [IAP] 구매 취소됨: ${p.productID}');
        if (mounted) {
          setState(() {
            _isPurchasing = false; // 💳 취소 시 로딩 해제
          });
          msgbox(context, '알림', '구매가 취소되었습니다.', true, () {});
        }
        if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        _processingItemId = null;
        continue;
      }

      if (p.status != PurchaseStatus.purchased) {
        debugPrint('⚠️ [IAP] 알 수 없는 구매 상태: ${p.status}');
        continue;
      }

      debugPrint('✅ [IAP] 구매 완료! 상품: ${p.productID}');
      debugPrint(
          '📝 [IAP] 영수증 길이: ${p.verificationData.serverVerificationData.length}');

      // 서버 기록
      await _sendPurchaseToServer(widget.userId, p);

      // 최신 씨앗 잔액 반영
      await _fetchUserCoin();
      debugPrint('💰 [IAP] 씨앗 갱신 완료, 현재 잔액: $userCoin');

      // ✅ '검색 열기' 구매였다면 활성 상태 재조회
      if (p.productID == 'search_unlock') {
        final prefs = await SharedPreferences.getInstance();
        final corpId = _corpId ?? prefs.getString('corpId');
        if (corpId != null) {
          final ok = await checkSearchPurchased(corpId);
          if (mounted) setState(() => isSearchPurchased = ok);
        } else {
          debugPrint(
              '[WARN] corpId is null; cannot refresh search unlock status.');
        }
      }

      // ✅ 소모성 상품만 consume (completePurchase 전에 해야 함!)
      if (Platform.isAndroid &&
          p is GooglePlayPurchaseDetails &&
          _isConsumable(p.productID)) {
        debugPrint('🔥 [IAP] 소모성 상품 consume 시작: ${p.productID}');
        final androidAdd =
            _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
        try {
          await androidAdd.consumePurchase(p);
          debugPrint('✅ [IAP] consume 완료');
        } catch (e) {
          debugPrint('❌ [IAP] consume 실패: $e');
        }
      }

      // 플랫폼별 구매 완료 처리
      if (p.pendingCompletePurchase) {
        await _iap.completePurchase(p);
        debugPrint('✅ [IAP] completePurchase 완료');
      }

      // 구매 완료 후 초기화
      _processingItemId = null;

      if (mounted) {
        setState(() {
          _isPurchasing = false; // 💳 구매 완료 시 로딩 해제
        });
        final productName = productNameMap[p.productID] ?? p.productID;
        msgbox(context, '구매 완료', '$productName 구매가 완료되었습니다.', true, () {});
      }
    }
  }

  // ✅ 소모성 판별: 씨앗류만 소모 처리 (필요시 목록 확장)
  bool _isConsumable(String productId) {
    return productId.startsWith('seed_');
  }

  // ───────────────────────────────────────────── A광고 후처리 ───────────────
  Future<void> _handleAdPurchase(String corpId) async {
    try {
      // ① 서버에 A광고 활성화 요청
      await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/ads/activate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'corp_id': corpId, 'ad_type': 'A'}),
      );

      // ② 로컬 플래그 저장 (선택)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('ad_purchased_$corpId', true);
    } catch (e) {
      debugPrint('A광고 후처리 실패: $e');
    }
  }

// ───────────────────────────────────────────── IAP 구매 서버 기록 ──────────
  Future<void> _sendPurchaseToServer(String uid, PurchaseDetails p) async {
    debugPrint('📤 [IAP] _sendPurchaseToServer 시작');

    final orderId =
        p.purchaseID ?? p.transactionDate ?? DateTime.now().toIso8601String();
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    final isCorp = corpId != null && corpId.isNotEmpty;

    debugPrint('📤 [IAP] isCorp: $isCorp, corpId: $corpId, userId: $uid');

    // 상품별 지급 씨앗 수량 (productCoinMap은 클래스 상단에 이미 존재)
    final coinAmount = productCoinMap[p.productID] ?? 1;

    debugPrint('💰 [IAP] 상품ID: ${p.productID}, 씨앗 수량: $coinAmount');

    final body = {
      if (isCorp) 'corp_id': corpId else 'user_id': uid,
      'product_id': p.productID,
      'order_id': orderId,
      'receipt': p.verificationData.serverVerificationData,
      'quantity': coinAmount,
    };

    final url = isCorp
        ? '${AppConfig.apiBaseUrl}/purchase/corp'
        : '${AppConfig.apiBaseUrl}/purchase/user';

    debugPrint('📤 [IAP] 서버 URL: $url');
    debugPrint('📤 [IAP] Body: ${jsonEncode(body).substring(0, 200)}...');

    try {
      final response = await http.post(Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body));

      debugPrint('✅ [IAP] 서버 응답: ${response.statusCode}');
      debugPrint('✅ [IAP] 응답 Body: ${response.body}');

      if (response.statusCode != 200) {
        debugPrint('❌ [IAP] 서버 에러: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ [IAP] 서버 전송 실패: $e');
    }
  }

  Future<bool> checkAPurchased(String corpId) async {
    final response = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/corp/check_purchase?corp_id=$corpId&usage_type=A광고'));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['purchased'] == true;
    } else {
      throw Exception("A상품 구매 여부 확인 실패");
    }
  }

  Future<bool> checkBPurchased(String corpId) async {
    final res = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/corp/check_purchase?corp_id=$corpId&usage_type=B광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkCPurchased(String corpId) async {
    final res = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/corp/check_purchase?corp_id=$corpId&usage_type=C광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  // ───────────────────────── UI ───────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding +
        40.h +
        30.h; // dynamicTopPadding + title area + tab area

    // ✅ 데이터 로딩 중이면 로딩 화면 표시
    if (!_isDataLoaded) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            // 로딩 인디케이터
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 100,
                    height: 100,
                    child: Lottie.asset(
                      'assets/lottie/loading_ui.json',
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
            // 네비게이션 바
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: TopNavigationBarNomalFormMain(
                title: "상점",
                currentUserType: widget.currentUserType,
                isScrolled: false,
                onBack: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 스크롤 컨텐츠
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // 상품 탭
                      SingleChildScrollView(
                        controller: _scrollController,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),
                            // 콘텐츠 기능 구매 헤더
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                '콘텐츠 열기',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // 검색 기능 해제
                            _buildSearchUnlockSection(),
                            const SizedBox(height: 16),
                            // 데일리 광고 등록
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                '데일리 광고 등록',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            _buildDailyAdSection(),
                            const SizedBox(height: 24),
                            // 서치 광고 등록
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                '서치 광고 등록',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            _buildSearchAdSection(),
                            const SizedBox(height: 30),
                          ],
                        ),
                      ),
                      // 씨앗 탭
                      SingleChildScrollView(
                        controller: _scrollController,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),
                            _buildListCoinButtons(coinProducts),
                            const SizedBox(height: 30),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // 하단 장바구니 영역
                _buildCartSection(),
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
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFEAB349).withValues(alpha: 0.15),
                        Colors.white.withValues(alpha: 0.0),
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
              title: "상점",
              currentUserType: widget.currentUserType,
              isScrolled: _isScrolled,
              tabs: const [
                Tab(text: '상품'),
                Tab(text: '씨앗'),
              ],
              tabController: _tabController,
              onBack: () => Navigator.pop(context),
            ),
          ),

          // 💳 결제 진행 중 로딩 오버레이
          if (_isPurchasing)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 100,
                        height: 100,
                        child: Lottie.asset(
                          'assets/lottie/loading_ui.json',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '결제 처리 중...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 검색 기능 해제 섹션
  Widget _buildSearchUnlockSection() {
    final searchUnlockItem = purchasableItems.firstWhere(
      (item) => item['product_id'] == 'search_unlock',
    );

    final bool isDisabled = isSearchPurchased;

    // 구매 완료 상태면 그라데이션 효과 제거
    if (isDisabled && _isSearchSelected && _searchGradientController != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _searchGradientController != null) {
          setState(() {
            _isSearchSelected = false; // 그라데이션 효과 제거
          });
          _searchGradientController!.reset();
        }
      });
    } else if (!isDisabled &&
        _isSearchSelected &&
        _searchGradientController != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _searchGradientController != null) {
          setState(() {
            _isSearchSelected = false;
          });
          _searchGradientController!.reset();
        }
      });
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: isDisabled || _searchGradientController == null
            ? null
            : () {
                // 클릭 시 장바구니에 추가
                _addToCart(searchUnlockItem, category: '콘텐츠 열기');
                // 클릭 시 애니메이션 시작
                _searchGradientController!.forward().then((_) {
                  if (mounted &&
                      _isSearchSelected &&
                      _searchGradientController != null) {
                    // 선택된 상태: 무한 재생
                    _searchGradientController!.repeat();
                  }
                });
                setState(() {
                  _isSearchSelected = true;
                });
              },
        child: Opacity(
          opacity: isDisabled ? 0.6 : 1.0,
          child: Container(
            height: 300, // 전체 높이 설정
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(0),
                topRight: Radius.circular(0),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              child: Stack(
                children: [
                  // 상단 절반: Lottie 애니메이션 (그라데이션 효과 없음)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 150, // 높이의 절반
                    child: IgnorePointer(
                      child: Lottie.asset(
                        'assets/lottie/search_item.json',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  // 클릭 시 그라데이션 애니메이션 효과 (구매 완료 시 제거)
                  if (_searchGradientAnimation != null &&
                      !isDisabled &&
                      _isSearchSelected)
                    AnimatedBuilder(
                      animation: _searchGradientAnimation!,
                      builder: (context, child) {
                        return Positioned.fill(
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    const Color(0xFFEAB349).withValues(
                                        alpha: 0.0 +
                                            (_searchGradientAnimation!.value *
                                                0.3)),
                                    const Color(0xFFEAB349).withValues(
                                        alpha: 0.0 +
                                            (_searchGradientAnimation!.value *
                                                0.2)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  // 하단 절반: 설명 프레임 (흰색 반투명 + 블러)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 150, // 높이의 절반
                    child: ClipRRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.5),
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(16),
                              bottomRight: Radius.circular(16),
                            ),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Title과 Price (같은 행)
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    '일잘러 직접 찾기!',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  // 구매 완료 시 유효기간 표시, 미구매 시 가격 표시
                                  isDisabled && _searchAdExpiresAt != null
                                      ? Text(
                                          '구매 완료 (${_formatRemainingTime(_searchAdExpiresAt!)})',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        )
                                      : Text(
                                          '3,500 씨앗',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: const Color.fromARGB(
                                                255, 255, 179, 37),
                                            shadows: [
                                              Shadow(
                                                color: const Color(0xFFEAB349),
                                                offset: const Offset(0, 0),
                                                blurRadius: 20,
                                              ),
                                            ],
                                          ),
                                        ),
                                ],
                              ),
                              // Sub 설명
                              const Text(
                                '서치 탭의 검색 기능을 통해 우리 회사에 꼭 필요한 인재에게 직접 제의해보세요!',
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.4,
                                  color: Colors.black87,
                                ),
                              ),
                              // Summary
                              Text(
                                '*해당 상품은 구매 시점부터 7일간 사용 가능합니다.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 데일리 광고 등록 섹션
  Widget _buildDailyAdSection() {
    // 선택된 상품 정보 가져오기 (잠금/구매 상태에 따라 우선순위 적용)
    Map<String, dynamic>? selectedItem;
    bool isLocked = false;
    bool isPurchased = false;
    DateTime? lockedExpiresAt;

    if (_selectedDailyGrade != null) {
      String? productId;
      if (_selectedDailyGrade == 'frontier') {
        productId = 'corp_ad_A';
        isLocked = isALocked;
        isPurchased = isAPurchased;
        lockedExpiresAt = _lockedAExpiresAt;
      } else if (_selectedDailyGrade == 'prime') {
        productId = 'corp_ad_B';
        isLocked = isBLocked;
        isPurchased = isBPurchased;
        lockedExpiresAt = _lockedBExpiresAt;
      } else if (_selectedDailyGrade == 'basic') {
        productId = 'corp_ad_C';
        isLocked = isCLocked;
        isPurchased = isCPurchased;
        lockedExpiresAt = _lockedCExpiresAt;
      }

      if (productId != null && productId.isNotEmpty) {
        try {
          selectedItem = purchasableItems.firstWhere(
            (item) => item['product_id'] == productId,
          );
        } catch (e) {
          selectedItem = null;
        }
      }
    }

    // 상태 메시지 및 색상 결정
    String? statusMessage;
    Color? statusColor;
    if (isPurchased) {
      statusMessage = '광고 진행중';
      statusColor = const Color(0xFF4CAF50); // 초록색
    } else if (isLocked) {
      if (lockedExpiresAt != null) {
        final remaining = lockedExpiresAt.difference(DateTime.now());
        if (remaining.isNegative) {
          statusMessage = '곧 구매 가능';
        } else {
          final days = remaining.inDays;
          final hours = remaining.inHours % 24;
          statusMessage = '잔여 ${days > 0 ? '${days}일 ' : ''}${hours}시간 후 구매 가능';
        }
      } else {
        statusMessage = '다른 기업 사용중';
      }
      statusColor = const Color(0xFFFF9800); // 주황색
    }

    // Lottie 애니메이션 파일 경로
    const lottiePath = 'assets/lottie/daily_ads.json';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 3),
          // 광고 등급 탭메뉴 (프론티어, 프라임, 베이직)
          Row(
            children: [
              _buildTextTabButton(
                '프리미엄',
                _selectedDailyGrade == 'frontier',
                onTap: () {
                  setState(() {
                    // ✅ 두 번 클릭해도 선택 해제되지 않음
                    if (_selectedDailyGrade != 'frontier') {
                      _selectedDailyGrade = 'frontier';
                      _playDailyLottieAnimation();
                    }
                  });
                },
              ),
              const SizedBox(width: 16),
              _buildTextTabButton(
                '스페셜',
                _selectedDailyGrade == 'prime',
                onTap: () {
                  setState(() {
                    // ✅ 두 번 클릭해도 선택 해제되지 않음
                    if (_selectedDailyGrade != 'prime') {
                      _selectedDailyGrade = 'prime';
                      _playDailyLottieAnimation();
                    }
                  });
                },
              ),
              const SizedBox(width: 16),
              _buildTextTabButton(
                '베이직',
                _selectedDailyGrade == 'basic',
                onTap: () {
                  setState(() {
                    // ✅ 두 번 클릭해도 선택 해제되지 않음
                    if (_selectedDailyGrade != 'basic') {
                      _selectedDailyGrade = 'basic';
                      _playDailyLottieAnimation();
                    }
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 3),
          // Lottie 애니메이션과 설명 프레임 (일잘러 직접 찾기와 동일한 구조)
          // 동적 높이 계산
          Builder(
            builder: (context) {
              // 하단 설명 프레임의 높이를 계산
              double bottomHeight = 150; // 기본 높이
              if (selectedItem != null) {
                // 상품 선택 시: 탭 메뉴 + 상품명 + 설명 + Summary
                bottomHeight = 250; // 더 많은 공간 필요 (28px 오버플로우 해결)
              } else if (_selectedDailyGrade != null) {
                // 탭만 선택 시: 탭 메뉴만
                bottomHeight = 150;
              }

              return Container(
                height: 150 + bottomHeight, // Lottie 높이 + 하단 프레임 높이
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(0),
                    topRight: Radius.circular(0),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  child: Stack(
                    children: [
                      // 상단: Lottie 애니메이션
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 150, // Lottie 높이 고정
                        child: IgnorePointer(
                          child: _dailyLottieController != null &&
                                  _selectedDailyGrade != null
                              ? Lottie.asset(
                                  lottiePath,
                                  controller: _dailyLottieController,
                                  fit: BoxFit.cover,
                                  repeat: false,
                                )
                              : Container(
                                  color: Colors.grey.shade100,
                                ),
                        ),
                      ),
                      // 하단: 설명 프레임 (흰색 반투명 + 블러) - 동적 높이
                      Positioned(
                        top: 150, // Lottie 높이 아래부터 시작
                        left: 0,
                        right: 0,
                        bottom: 0, // 하단까지 확장
                        child: ClipRRect(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.5),
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(16),
                                  bottomRight: Radius.circular(16),
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  // 상품명, 가격, 담기 버튼
                                  if (selectedItem != null) ...[
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        // 상품명
                                        Expanded(
                                          child: Text(
                                            selectedItem['name'] as String,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                        // 가격 (seed.svg + 가격)
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SvgPicture.asset(
                                              'assets/icon_img/cash/seed.svg',
                                              width: 16,
                                              height: 16,
                                              fit: BoxFit.contain,
                                              placeholderBuilder: (context) =>
                                                  Container(
                                                width: 16,
                                                height: 16,
                                                color: Colors.grey[200],
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              "${selectedItem['cost']} 개",
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 12),
                                        // 담기 버튼 또는 상태 표시
                                        if (statusMessage != null)
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: statusColor
                                                      ?.withValues(alpha: 0.15),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  statusMessage,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: statusColor,
                                                  ),
                                                ),
                                              ),
                                              // 내 광고일 경우 남은 시간 표시
                                              if (isPurchased &&
                                                  _mainAdExpiresAt != null) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  '남은 시간: ${_formatRemainingTime(_mainAdExpiresAt!)}',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.red,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          )
                                        else
                                          _buildAddToCartButton(
                                            selectedItem,
                                            '데일리 광고 등록',
                                            _dailyAddButtonController,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  // Sub 설명 (선택된 상품이 있을 때만) - 일잘러 직접 찾기와 동일한 스타일
                                  if (selectedItem != null)
                                    Text(
                                      selectedItem['desc'] as String,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        height: 1.4,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  // Summary (선택된 상품이 있을 때만) - 일잘러 직접 찾기와 동일한 스타일
                                  if (selectedItem != null &&
                                      !(statusMessage != null && isPurchased))
                                    Text(
                                      statusMessage != null
                                          ? '*다른 기업이 사용중인 광고입니다.'
                                          : '*해당 상품은 구매 시점부터 7일간 사용 가능합니다.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: statusMessage != null
                                            ? statusColor
                                            : Colors.grey.shade700,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                ],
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
          ),
        ],
      ),
    );
  }

  // 서치 광고 등록 섹션
  Widget _buildSearchAdSection() {
    // 선택된 상품 정보 가져오기 (잠금/구매 상태에 따라 우선순위 적용)
    Map<String, dynamic>? selectedItem;
    bool isLocked = false;
    bool isPurchased = false;
    DateTime? lockedExpiresAt;

    if (_selectedSearchGrade != null) {
      String? productId;
      if (_selectedSearchGrade == 'frontier') {
        productId = 'corp_ad_search_a';
        isLocked = isSearchALocked;
        isPurchased = isSearchAPurchased;
        lockedExpiresAt = _lockedSearchAExpiresAt;
      } else if (_selectedSearchGrade == 'prime') {
        productId = 'corp_ad_search_b';
        isLocked = isSearchBLocked;
        isPurchased = isSearchBPurchased;
        lockedExpiresAt = _lockedSearchBExpiresAt;
      } else if (_selectedSearchGrade == 'basic') {
        productId = 'corp_ad_search_c';
        isLocked = isSearchCLocked;
        isPurchased = isSearchCPurchased;
        lockedExpiresAt = _lockedSearchCExpiresAt;
      }

      if (productId != null && productId.isNotEmpty) {
        try {
          selectedItem = purchasableItems.firstWhere(
            (item) => item['product_id'] == productId,
          );
        } catch (e) {
          selectedItem = null;
        }
      }
    }

    // 상태 메시지 및 색상 결정
    String? statusMessage;
    Color? statusColor;
    if (isPurchased) {
      statusMessage = '광고 진행중';
      statusColor = const Color(0xFF4CAF50); // 초록색
    } else if (isLocked) {
      if (lockedExpiresAt != null) {
        final remaining = lockedExpiresAt.difference(DateTime.now());
        if (remaining.isNegative) {
          statusMessage = '곧 구매 가능';
        } else {
          final days = remaining.inDays;
          final hours = remaining.inHours % 24;
          statusMessage = '잔여 ${days > 0 ? '${days}일 ' : ''}${hours}시간 후 구매 가능';
        }
      } else {
        statusMessage = '다른 기업 사용중';
      }
      statusColor = const Color(0xFFFF9800); // 주황색
    }

    // Lottie 애니메이션 파일 경로
    const lottiePath = 'assets/lottie/search_ads.json';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 3),
          // 광고 등급 탭메뉴 (프론티어, 프라임, 베이직)
          Row(
            children: [
              _buildTextTabButton(
                '프론티어',
                _selectedSearchGrade == 'frontier',
                onTap: () {
                  setState(() {
                    // ✅ 두 번 클릭해도 선택 해제되지 않음
                    if (_selectedSearchGrade != 'frontier') {
                      _selectedSearchGrade = 'frontier';
                      _playSearchLottieAnimation();
                    }
                  });
                },
              ),
              const SizedBox(width: 16),
              _buildTextTabButton(
                '프라임',
                _selectedSearchGrade == 'prime',
                onTap: () {
                  setState(() {
                    // ✅ 두 번 클릭해도 선택 해제되지 않음
                    if (_selectedSearchGrade != 'prime') {
                      _selectedSearchGrade = 'prime';
                      _playSearchLottieAnimation();
                    }
                  });
                },
              ),
              const SizedBox(width: 16),
              _buildTextTabButton(
                '베이직',
                _selectedSearchGrade == 'basic',
                onTap: () {
                  setState(() {
                    // ✅ 두 번 클릭해도 선택 해제되지 않음
                    if (_selectedSearchGrade != 'basic') {
                      _selectedSearchGrade = 'basic';
                      _playSearchLottieAnimation();
                    }
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 3),
          // Lottie 애니메이션과 설명 프레임
          Builder(
            builder: (context) {
              double bottomHeight = 150;
              if (selectedItem != null) {
                bottomHeight = 250;
              } else if (_selectedSearchGrade != null) {
                bottomHeight = 150;
              }

              return Container(
                height: 150 + bottomHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(0),
                    topRight: Radius.circular(0),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  child: Stack(
                    children: [
                      // 상단: Lottie 애니메이션
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 150,
                        child: IgnorePointer(
                          child: _searchLottieController != null &&
                                  _selectedSearchGrade != null
                              ? Lottie.asset(
                                  lottiePath,
                                  controller: _searchLottieController,
                                  fit: BoxFit.cover,
                                  repeat: false,
                                )
                              : Container(
                                  color: Colors.grey.shade100,
                                ),
                        ),
                      ),
                      // 하단: 설명 프레임
                      Positioned(
                        top: 150,
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: ClipRRect(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.5),
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(16),
                                  bottomRight: Radius.circular(16),
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  // 상품명, 가격, 담기 버튼
                                  if (selectedItem != null) ...[
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        // 상품명
                                        Expanded(
                                          child: Text(
                                            selectedItem['name'] as String,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                        // 가격 (seed.svg + 가격)
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SvgPicture.asset(
                                              'assets/icon_img/cash/seed.svg',
                                              width: 16,
                                              height: 16,
                                              fit: BoxFit.contain,
                                              placeholderBuilder: (context) =>
                                                  Container(
                                                width: 16,
                                                height: 16,
                                                color: Colors.grey[200],
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              "${selectedItem['cost']} 개",
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 12),
                                        // 담기 버튼 또는 상태 표시
                                        if (statusMessage != null)
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: statusColor
                                                      ?.withValues(alpha: 0.15),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  statusMessage,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: statusColor,
                                                  ),
                                                ),
                                              ),
                                              // 내 광고일 경우 남은 시간 표시
                                              if (isPurchased &&
                                                  _searchAdExpiresAt !=
                                                      null) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  '남은 시간: ${_formatRemainingTime(_searchAdExpiresAt!)}',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.red,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          )
                                        else
                                          _buildAddToCartButton(
                                            selectedItem,
                                            '서치 광고 등록',
                                            _searchAddButtonController,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  // Sub 설명
                                  if (selectedItem != null)
                                    Text(
                                      selectedItem['desc'] as String,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        height: 1.4,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  // Summary
                                  if (selectedItem != null &&
                                      !(statusMessage != null && isPurchased))
                                    Text(
                                      statusMessage != null
                                          ? '*다른 기업이 사용중인 광고입니다.'
                                          : '*해당 상품은 구매 시점부터 7일간 사용 가능합니다.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: statusMessage != null
                                            ? statusColor
                                            : Colors.grey.shade700,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                ],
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
          ),
        ],
      ),
    );
  }

  /// 데일리 Lottie 애니메이션 재생 (3회 반복 후 마지막 프레임에서 멈춤)
  void _playDailyLottieAnimation() {
    if (_dailyLottieController == null) return;
    _dailyRepeatCount = 0;
    _dailyLottieController!.reset();
    _repeatDailyAnimation();
  }

  void _repeatDailyAnimation() {
    if (_dailyLottieController == null) return;
    _dailyLottieController!.forward().then((_) {
      _dailyRepeatCount++;
      if (_dailyRepeatCount < 3) {
        _dailyLottieController!.reset();
        _repeatDailyAnimation();
      } else {
        // 3회 반복 후 마지막 프레임에서 멈춤
        _dailyLottieController!.value = 1.0;
      }
    });
  }

  /// 서치 Lottie 애니메이션 재생 (3회 반복 후 마지막 프레임에서 멈춤)
  void _playSearchLottieAnimation() {
    if (_searchLottieController == null) return;
    _searchRepeatCount = 0;
    _searchLottieController!.reset();
    _repeatSearchAnimation();
  }

  void _repeatSearchAnimation() {
    if (_searchLottieController == null) return;
    _searchLottieController!.forward().then((_) {
      _searchRepeatCount++;
      if (_searchRepeatCount < 3) {
        _searchLottieController!.reset();
        _repeatSearchAnimation();
      } else {
        // 3회 반복 후 마지막 프레임에서 멈춤
        _searchLottieController!.value = 1.0;
      }
    });
  }

  /// 담기 버튼 빌더 (반짝이는 효과)
  Widget _buildAddToCartButton(
    Map<String, dynamic> item,
    String category,
    AnimationController? controller,
  ) {
    return GestureDetector(
      onTap: () {
        _addToCart(item, category: category);
      },
      child: AnimatedBuilder(
        animation: controller ?? const AlwaysStoppedAnimation(0.0),
        builder: (context, child) {
          final animationValue = controller?.value ?? 0.0;
          // 텍스트 색상 (주황색 ~ 금색 사이에서 반짝임, 항상 보임)
          final textColor = Color.lerp(
            const Color(0xFFFF9500), // 주황색
            const Color(0xFFFFD700), // 금색
            animationValue,
          )!;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              '담기',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          );
        },
      ),
    );
  }

  // 탭 버튼 빌더 (프레임 없이 텍스트만)
  Widget _buildTextTabButton(String label, bool isSelected,
      {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: isSelected
              ? const Color(0xFFEAB349) // 노란색 폰트
              : Colors.grey.shade500,
        ),
      ),
    );
  }

  // 씨앗 상품을 1개씩 세로로 배치
  Widget _buildListCoinButtons(List<Map<String, String>> items) {
    // 기본/추가 갯수 매핑
    final Map<String, Map<String, int>> seedDetailMap = {
      'seed_2200': {'base': 250, 'bonus': 50},
      'seed_4900': {'base': 600, 'bonus': 100},
      'seed_9900': {'base': 1300, 'bonus': 200},
      'seed_19900': {'base': 2700, 'bonus': 800},
      'seed_49000': {'base': 6500, 'bonus': 1500},
    };

    // productId → 가격 매핑
    final priceMap = {
      'seed_1200': '1,200원',
      'seed_2200': '2,200원',
      'seed_4900': '4,900원',
      'seed_9900': '9,900원',
      'seed_19900': '19,900원',
      'seed_49000': '49,900원',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: items
            .where((item) =>
                item['productId'] != 'seed_1200' &&
                item['productId'] != 'seed_49000')
            .map((item) {
          final matched = _products.where((p) => p.id == item['productId']);
          final pd = matched.isNotEmpty ? matched.first : null;
          final name = item['name'] ?? '';
          final productId = item['productId'] ?? '';
          final totalCoins = productCoinMap[productId] ?? 0;
          final seedDetail = seedDetailMap[productId];
          final price = priceMap[productId] ?? '₩0';

          return GestureDetector(
            onTap: pd != null
                ? () {
                    debugPrint('🔵 [CLICK] 씨앗 버튼 클릭: $name ($productId)');
                    _buy(pd);
                  }
                : () {
                    debugPrint('🔴 [CLICK] 씨앗 버튼 클릭 실패: 상품 정보 없음 ($productId)');
                  },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        offset: const Offset(0, 0),
                        blurRadius: 5,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 씨앗 갯수와 SVG (같은 행)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              // SVG 아이콘
                              SvgPicture.asset(
                                'assets/icon_img/cash/seed.svg',
                                width: 24,
                                height: 24,
                                fit: BoxFit.contain,
                                placeholderBuilder: (context) => Container(
                                  width: 24,
                                  height: 24,
                                  color: Colors.grey[200],
                                  child: const Icon(Icons.image,
                                      color: Colors.grey, size: 16),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 씨앗 갯수 (큰 글씨)
                              Text(
                                '$totalCoins 씨앗',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: pd != null
                                      ? Colors.black87
                                      : Colors.black,
                                ),
                              ),
                            ],
                          ),
                          // EVENT 텍스트 (애니메이션)
                          AnimatedBuilder(
                            animation: _eventTextController ??
                                const AlwaysStoppedAnimation(0.0),
                            builder: (context, child) {
                              final scale = 1.0 +
                                  (_eventTextController?.value ?? 0.0) * 0.2;
                              return Transform.scale(
                                scale: scale,
                                child: const Text(
                                  'EVENT',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFEAB349), // 노란색
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // 기본 갯수 + 추가 갯수
                      if (seedDetail != null)
                        RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 14,
                              color: pd != null
                                  ? Colors.grey[700]
                                  : Colors.grey[600],
                            ),
                            children: [
                              TextSpan(
                                text:
                                    '${NumberFormat('#,###').format(seedDetail['base'])}개 ',
                              ),
                              TextSpan(
                                text:
                                    '+ ${NumberFormat('#,###').format(seedDetail['bonus'])}개',
                                style: TextStyle(
                                  color: Colors.red, // 빨간색
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 14,
                            color: pd != null
                                ? Colors.grey[700]
                                : Colors.grey[600],
                          ),
                        ),
                      const SizedBox(height: 4),
                      // 기간과 가격 (같은 줄, 가격 우측 정렬)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // 기간
                          Expanded(
                            child: Text(
                              '~ 26. 01. 07 까지 보너스 지급',
                              style: TextStyle(
                                fontSize: 12,
                                color: pd != null
                                    ? Colors.grey[600]
                                    : Colors.grey[500],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: 8),
                          // 가격 (우측 정렬)
                          Text(
                            price,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: pd != null
                                  ? Colors.orange[800]
                                  : Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGridCoinButtons(List<Map<String, String>> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
        children: items.map((item) {
          final matched = _products.where((p) => p.id == item['productId']);
          final pd = matched.isNotEmpty ? matched.first : null;
          final name = item['name'] ?? '';
          final productId = item['productId'] ?? '';

          // productId → 파일명 매핑
          final pngMap = {
            'seed_1200': 'assets/icon_img/level1.png',
            'seed_2200': 'assets/icon_img/level2.png',
            'seed_4900': 'assets/icon_img/level3.png',
            'seed_9900': 'assets/icon_img/level4.png',
            'seed_19900': 'assets/icon_img/level5.png',
            'seed_49000': 'assets/icon_img/level6.png',
          };

          // productId → 가격 매핑
          final priceMap = {
            'seed_1200': '₩1,200',
            'seed_2200': '₩2,200',
            'seed_4900': '₩4,900',
            'seed_9900': '₩9,900',
            'seed_19900': '₩19,900',
            'seed_49000': '₩49,000',
          };

          final imagePath = pngMap[productId] ?? 'assets/images/default.png';
          final price = priceMap[productId] ?? '₩0';

          return GestureDetector(
            onTap: pd != null
                ? () {
                    debugPrint('🔵 [CLICK] 씨앗 버튼 클릭: $name ($productId)');
                    _buy(pd);
                  }
                : () {
                    debugPrint('🔴 [CLICK] 씨앗 버튼 클릭 실패: 상품 정보 없음 ($productId)');
                  },
            child: Container(
              decoration: BoxDecoration(
                color: pd != null ? Colors.orange[50] : Colors.grey[300],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.orange.shade100),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.1),
                    spreadRadius: 1,
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: pd != null ? Colors.black87 : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Image.asset(
                      imagePath,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    price,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: pd != null ? Colors.orange[800] : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// 보유 씨앗 표시
  Widget _buildCoinStatus() {
    return Center(
      child: Column(
        children: [
          const Text(
            "보유 씨앗",
            style: TextStyle(fontSize: 16, color: Colors.black),
          ),
          Text(
            "$userCoin 개",
            style: const TextStyle(
                fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue),
          ),
        ],
      ),
    );
  }

  /// 광고 상품의 등급 추출 (프론티어, 프라임, 베이직)
  String? _getAdGrade(String productId) {
    if (productId == 'corp_ad_A' || productId == 'corp_ad_search_a') {
      return 'frontier';
    } else if (productId == 'corp_ad_B' || productId == 'corp_ad_search_b') {
      return 'prime';
    } else if (productId == 'corp_ad_C' || productId == 'corp_ad_search_c') {
      return 'basic';
    }
    return null;
  }

  /// 광고 상품의 타입 추출 (daily, search)
  String? _getAdType(String productId) {
    if (productId.startsWith('corp_ad_search_')) {
      return 'search';
    } else if (productId == 'corp_ad_A' ||
        productId == 'corp_ad_B' ||
        productId == 'corp_ad_C') {
      return 'daily';
    }
    return null;
  }

  /// 장바구니에 상품 추가
  void _addToCart(Map<String, dynamic> item, {String? category}) {
    final productId = item['product_id'] as String;

    // 이미 장바구니에 있는지 확인
    final existingIndex = _cartItems.indexWhere(
      (cartItem) => cartItem['product_id'] == productId,
    );

    if (existingIndex != -1) {
      // 이미 장바구니에 있으면 추가하지 않음
      return;
    }

    // 광고 상품인 경우 중복 체크
    final adType = _getAdType(productId);

    if (adType != null) {
      // 같은 타입(데일리/서치)의 광고가 이미 장바구니에 있는지 확인
      final hasSameType = _cartItems.any((cartItem) {
        final cartProductId = cartItem['product_id'] as String;
        final cartAdType = _getAdType(cartProductId);
        return cartAdType == adType;
      });

      if (hasSameType) {
        msgbox(
            context,
            '알림',
            '${adType == 'daily' ? '데일리' : '서치'} 위치에는 이미 상품이 장바구니에 있습니다.',
            true,
            () {});
        return;
      }
    }

    // 장바구니에 추가
    setState(() {
      _cartItems.add({
        'product_id': productId,
        'name': item['name'],
        'cost': item['cost'],
        'category': category ?? '상품',
      });
    });
  }

  /// 장바구니에서 상품 제거
  void _removeFromCart(String productId) {
    setState(() {
      _cartItems.removeWhere((item) => item['product_id'] == productId);
    });
  }

  /// 장바구니 총 가격 계산
  int _getCartTotalPrice() {
    return _cartItems.fold(0, (sum, item) => sum + (item['cost'] as int));
  }

  /// 장바구니 구매하기
  Future<void> _purchaseCartItems() async {
    if (_cartItems.isEmpty) {
      msgbox(context, '알림', '장바구니가 비어있습니다.', true, () {});
      return;
    }

    final totalPrice = _getCartTotalPrice();
    if (userCoin < totalPrice) {
      msgbox(context, '알림', '씨앗이 부족합니다.', true, () {});
      return;
    }

    // 장바구니의 모든 상품 구매
    for (var item in List.from(_cartItems)) {
      final productItem = purchasableItems.firstWhere(
        (p) => p['product_id'] == item['product_id'],
        orElse: () => item,
      );
      await _buyItem(productItem);
    }

    // 장바구니 비우기
    if (mounted) {
      setState(() {
        _cartItems.clear();
      });
    }
  }

  /// 장바구니 섹션 빌드
  Widget _buildCartSection() {
    final totalPrice = _getCartTotalPrice();
    final remainingCoin = userCoin - totalPrice;
    final isCartEmpty = _cartItems.isEmpty;
    final canPurchase = !isCartEmpty && remainingCoin >= 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 상단 하이라이트 바 (바텀 네비게이션 스타일)
        Container(
          height: 1,
          color: const Color(0xFFEAB349).withOpacity(0.5),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 장바구니 아이템 리스트 (비어있을 때는 표시하지 않음)
                if (!isCartEmpty) ...[
                  ..._cartItems.map((item) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          // 카테고리
                          Text(
                            item['category'] ?? '상품',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // 상품명
                          Expanded(
                            child: Text(
                              item['name'] ?? '',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // 가격
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SvgPicture.asset(
                                'assets/icon_img/cash/seed.svg',
                                width: 14,
                                height: 14,
                                fit: BoxFit.contain,
                                placeholderBuilder: (context) => Container(
                                  width: 14,
                                  height: 14,
                                  color: Colors.grey[200],
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "${item['cost']} 개",
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          // 삭제 버튼
                          GestureDetector(
                            onTap: () => _removeFromCart(item['product_id']),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  const Divider(
                      height: 16, color: Color.fromARGB(255, 197, 197, 197)),
                  // 총 상품 금액
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '총 상품 금액',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(
                            'assets/icon_img/cash/seed.svg',
                            width: 16,
                            height: 16,
                            fit: BoxFit.contain,
                            placeholderBuilder: (context) => Container(
                              width: 16,
                              height: 16,
                              color: Colors.grey[200],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "$totalPrice 개",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                // 보유 씨앗
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '보유 씨앗',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SvgPicture.asset(
                                'assets/icon_img/cash/seed.svg',
                                width: 14,
                                height: 14,
                                fit: BoxFit.contain,
                                placeholderBuilder: (context) => Container(
                                  width: 14,
                                  height: 14,
                                  color: Colors.grey[200],
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "$userCoin",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: isCartEmpty
                                      ? Colors.black87
                                      : (remainingCoin >= 0
                                          ? Colors.green
                                          : Colors.red),
                                ),
                              ),
                            ],
                          ),
                          if (!isCartEmpty && remainingCoin >= 0) ...[
                            Text(
                              ' → $remainingCoin',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // 구매하기 버튼
                ElevatedButton(
                  onPressed: canPurchase ? _purchaseCartItems : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canPurchase
                        ? const Color(0xFFEAB349)
                        : Colors.grey.shade300,
                    foregroundColor:
                        canPurchase ? Colors.white : Colors.grey.shade600,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    disabledBackgroundColor: Colors.grey.shade300,
                    disabledForegroundColor: Colors.grey.shade600,
                  ),
                  child: const Text(
                    '구매하기',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 단일 상품 카드 빌드
  Widget _buildSingleItemCard(
      Map<String, dynamic> item, Function(Map<String, dynamic>) onTap,
      {double? backgroundOpacity}) {
    final String productId = item['product_id'];

    // 현재 활성화된 광고가 있는지 확인
    final hasActiveMainAd = isAPurchased || isBPurchased || isCPurchased;
    final hasActiveSearchAd =
        isSearchAPurchased || isSearchBPurchased || isSearchCPurchased;

    // 광고 타입 구분
    final isMainAd =
        ['corp_ad_A', 'corp_ad_B', 'corp_ad_C'].contains(productId);
    final isSearchAd = [
      'corp_ad_search_a',
      'corp_ad_search_b',
      'corp_ad_search_c'
    ].contains(productId);

    // 현재 아이템의 구매/잠김 상태
    bool isThisPurchased = false;
    bool isThisLocked = false;

    if (productId == 'corp_ad_A') {
      isThisPurchased = isAPurchased;
      isThisLocked = isALocked;
    } else if (productId == 'corp_ad_B') {
      isThisPurchased = isBPurchased;
      isThisLocked = isBLocked;
    } else if (productId == 'corp_ad_C') {
      isThisPurchased = isCPurchased;
      isThisLocked = isCLocked;
    } else if (productId == 'corp_ad_search_a') {
      isThisPurchased = isSearchAPurchased;
      isThisLocked = isSearchALocked;
    } else if (productId == 'corp_ad_search_b') {
      isThisPurchased = isSearchBPurchased;
      isThisLocked = isSearchBLocked;
    } else if (productId == 'corp_ad_search_c') {
      isThisPurchased = isSearchCPurchased;
      isThisLocked = isSearchCLocked;
    }

    // 비활성화 조건 - 그룹 단위 (내가 구매했어도 비활성화)
    final bool isDisabled =
        (productId == 'search_unlock' && isSearchPurchased) ||
            // 메인 광고: 같은 그룹 내 하나라도 구매했거나 다른 기업이 잠금
            (isMainAd && (isThisLocked || hasActiveMainAd)) ||
            // 서치 광고: 같은 그룹 내 하나라도 구매했거나 다른 기업이 잠금
            (isSearchAd && (isThisLocked || hasActiveSearchAd));

    // 광고 등급별 색상 설정
    Color bgColor = Colors.white;
    Color accentColor = Colors.grey;
    LinearGradient? gradient;

    if (isDisabled) {
      bgColor = Colors.grey.shade200;
      accentColor = Colors.grey.shade400;
    } else if (productId == 'search_unlock') {
      bgColor = Colors.purple.shade50;
      accentColor = Colors.purple.shade600;
    } else if (productId == 'corp_ad_A') {
      // 프론티어 - 골드 그라데이션
      gradient = LinearGradient(
        colors: [Colors.amber.shade100, Colors.orange.shade50],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
      accentColor = Colors.orange.shade700;
    } else if (productId == 'corp_ad_B') {
      // 프라임 - 실버 그라데이션
      gradient = LinearGradient(
        colors: [Colors.blue.shade50, Colors.indigo.shade50],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
      accentColor = Colors.indigo.shade600;
    } else if (productId == 'corp_ad_C') {
      // 베이직 - 그린 그라데이션
      gradient = LinearGradient(
        colors: [Colors.green.shade50, Colors.teal.shade50],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
      accentColor = Colors.teal.shade600;
    } else {
      // 검색 광고 - 블루 계열
      bgColor = Colors.lightBlue.shade50;
      accentColor = Colors.lightBlue.shade700;
    }

    // 배경 투명도 적용
    final opacity = backgroundOpacity ?? 1.0;
    LinearGradient? finalGradient;
    Color? finalBgColor;

    if (gradient != null) {
      finalGradient = LinearGradient(
        colors:
            gradient.colors.map((c) => c.withValues(alpha: opacity)).toList(),
        begin: gradient.begin,
        end: gradient.end,
      );
    } else {
      finalBgColor = bgColor.withValues(alpha: opacity);
    }

    return GestureDetector(
      onTap: isDisabled ? null : () => onTap(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          gradient: finalGradient,
          color: finalBgColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDisabled
              ? []
              : [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.15),
                    spreadRadius: 1,
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
          border: Border.all(
            color: isDisabled
                ? Colors.grey.shade300
                : accentColor.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 상단: 아이콘 + 이름 + 가격
              Row(
                children: [
                  // 아이콘 (원형 배경)
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isDisabled
                          ? Colors.grey.shade300
                          : accentColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      item['icon'],
                      size: 28,
                      color: isDisabled ? Colors.grey.shade500 : accentColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // 상품명
                  Expanded(
                    child: Text(
                      item['name'],
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color:
                            isDisabled ? Colors.grey.shade600 : Colors.black87,
                      ),
                    ),
                  ),
                  // 가격 (강조)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDisabled
                          ? Colors.grey.shade300
                          : accentColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "${item['cost']} 씨앗",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isDisabled ? Colors.grey.shade600 : accentColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // 설명 (여러 줄 지원)
              Text(
                item['desc'],
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: isDisabled ? Colors.grey.shade600 : Colors.black87,
                ),
              ),
              // 구매 불가 메시지 또는 카운트다운
              if (isDisabled) ...[
                const SizedBox(height: 8),
                // ⏱️ 구매 완료된 아이템: 카운트다운 표시
                if (isThisPurchased) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade400,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      '✓ 구매 완료 - 활성화 중',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  // ⏱️ 카운트다운 표시
                  if ((isMainAd && _mainAdExpiresAt != null) ||
                      (isSearchAd && _searchAdExpiresAt != null)) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAB349),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.timer,
                              size: 12, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            '남은 시간: ${_formatRemainingTime(isMainAd ? _mainAdExpiresAt! : _searchAdExpiresAt!)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ] else ...[
                  // 구매 불가 메시지
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isThisLocked
                          ? '다른 기업이 점유 중'
                          : isMainAd && hasActiveMainAd
                              ? '다른 광고 사용 중 (1개만 가능)'
                              : isSearchAd && hasActiveSearchAd
                                  ? '다른 검색 광고 사용 중 (1개만 가능)'
                                  : productId == 'search_unlock'
                                      ? '이미 구매함'
                                      : '구매 불가',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  // ⏱️ 잠금된 광고의 카운트다운 표시
                  if (isThisLocked) ...[
                    Builder(builder: (context) {
                      // 해당 광고의 잠금 만료 시간 가져오기
                      DateTime? lockedExpiresAt;
                      if (productId == 'corp_ad_A')
                        lockedExpiresAt = _lockedAExpiresAt;
                      else if (productId == 'corp_ad_B')
                        lockedExpiresAt = _lockedBExpiresAt;
                      else if (productId == 'corp_ad_C')
                        lockedExpiresAt = _lockedCExpiresAt;
                      else if (productId == 'corp_ad_search_a')
                        lockedExpiresAt = _lockedSearchAExpiresAt;
                      else if (productId == 'corp_ad_search_b')
                        lockedExpiresAt = _lockedSearchBExpiresAt;
                      else if (productId == 'corp_ad_search_c')
                        lockedExpiresAt = _lockedSearchCExpiresAt;

                      if (lockedExpiresAt == null)
                        return const SizedBox.shrink();

                      return Column(
                        children: [
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade400,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer,
                                    size: 12, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  '해제까지: ${_formatRemainingTime(lockedExpiresAt)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// 상품 구매 버튼 - 카드 기반 모던 디자인
  Widget _buildItemGridButtons(
      List<Map<String, dynamic>> items, Function(Map<String, dynamic>) onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: items.map((item) {
          final String productId = item['product_id'];

          // 현재 활성화된 광고가 있는지 확인
          final hasActiveMainAd = isAPurchased || isBPurchased || isCPurchased;
          final hasActiveSearchAd =
              isSearchAPurchased || isSearchBPurchased || isSearchCPurchased;

          // 광고 타입 구분
          final isMainAd =
              ['corp_ad_A', 'corp_ad_B', 'corp_ad_C'].contains(productId);
          final isSearchAd = [
            'corp_ad_search_a',
            'corp_ad_search_b',
            'corp_ad_search_c'
          ].contains(productId);

          // 현재 아이템의 구매/잠김 상태
          bool isThisPurchased = false;
          bool isThisLocked = false;

          if (productId == 'corp_ad_A') {
            isThisPurchased = isAPurchased;
            isThisLocked = isALocked;
          } else if (productId == 'corp_ad_B') {
            isThisPurchased = isBPurchased;
            isThisLocked = isBLocked;
          } else if (productId == 'corp_ad_C') {
            isThisPurchased = isCPurchased;
            isThisLocked = isCLocked;
          } else if (productId == 'corp_ad_search_a') {
            isThisPurchased = isSearchAPurchased;
            isThisLocked = isSearchALocked;
          } else if (productId == 'corp_ad_search_b') {
            isThisPurchased = isSearchBPurchased;
            isThisLocked = isSearchBLocked;
          } else if (productId == 'corp_ad_search_c') {
            isThisPurchased = isSearchCPurchased;
            isThisLocked = isSearchCLocked;
          }

          // 비활성화 조건 - 그룹 단위 (내가 구매했어도 비활성화)
          final bool isDisabled =
              (productId == 'search_unlock' && isSearchPurchased) ||
                  // 메인 광고: 같은 그룹 내 하나라도 구매했거나 다른 기업이 잠금
                  (isMainAd && (isThisLocked || hasActiveMainAd)) ||
                  // 서치 광고: 같은 그룹 내 하나라도 구매했거나 다른 기업이 잠금
                  (isSearchAd && (isThisLocked || hasActiveSearchAd));

          // 광고 등급별 색상 설정
          Color bgColor = Colors.white;
          Color accentColor = Colors.grey;
          LinearGradient? gradient;

          if (isDisabled) {
            bgColor = Colors.grey.shade200;
            accentColor = Colors.grey.shade400;
          } else if (productId == 'search_unlock') {
            bgColor = Colors.purple.shade50;
            accentColor = Colors.purple.shade600;
          } else if (productId == 'corp_ad_A') {
            // 프론티어 - 골드 그라데이션
            gradient = LinearGradient(
              colors: [Colors.amber.shade100, Colors.orange.shade50],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
            accentColor = Colors.orange.shade700;
          } else if (productId == 'corp_ad_B') {
            // 프라임 - 실버 그라데이션
            gradient = LinearGradient(
              colors: [Colors.blue.shade50, Colors.indigo.shade50],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
            accentColor = Colors.indigo.shade600;
          } else if (productId == 'corp_ad_C') {
            // 베이직 - 그린 그라데이션
            gradient = LinearGradient(
              colors: [Colors.green.shade50, Colors.teal.shade50],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
            accentColor = Colors.teal.shade600;
          } else {
            // 검색 광고 - 블루 계열
            bgColor = Colors.lightBlue.shade50;
            accentColor = Colors.lightBlue.shade700;
          }

          return GestureDetector(
            onTap: isDisabled ? null : () => onTap(item),
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                gradient: gradient,
                color: gradient == null ? bgColor : null,
                borderRadius: BorderRadius.circular(16),
                boxShadow: isDisabled
                    ? []
                    : [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.15),
                          spreadRadius: 1,
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                border: Border.all(
                  color: isDisabled
                      ? Colors.grey.shade300
                      : accentColor.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 상단: 아이콘 + 이름 + 가격
                    Row(
                      children: [
                        // 아이콘 (원형 배경)
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: isDisabled
                                ? Colors.grey.shade300
                                : accentColor.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            item['icon'],
                            size: 28,
                            color:
                                isDisabled ? Colors.grey.shade500 : accentColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        // 상품명
                        Expanded(
                          child: Text(
                            item['name'],
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: isDisabled
                                  ? Colors.grey.shade600
                                  : Colors.black87,
                            ),
                          ),
                        ),
                        // 가격 (강조)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isDisabled
                                ? Colors.grey.shade300
                                : accentColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "${item['cost']} 씨앗",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isDisabled
                                  ? Colors.grey.shade600
                                  : accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // 설명 (여러 줄 지원)
                    Text(
                      item['desc'],
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color:
                            isDisabled ? Colors.grey.shade600 : Colors.black87,
                      ),
                    ),
                    // 구매 불가 메시지 또는 카운트다운
                    if (isDisabled) ...[
                      const SizedBox(height: 8),
                      // ⏱️ 구매 완료된 아이템: 카운트다운 표시
                      if (isThisPurchased) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade400,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            '✓ 구매 완료 - 활성화 중',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        // ⏱️ 카운트다운 표시
                        if ((isMainAd && _mainAdExpiresAt != null) ||
                            (isSearchAd && _searchAdExpiresAt != null)) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAB349),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer,
                                    size: 12, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  '남은 시간: ${_formatRemainingTime(isMainAd ? _mainAdExpiresAt! : _searchAdExpiresAt!)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ] else ...[
                        // 구매 불가 메시지
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade400,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isThisLocked
                                ? '다른 기업이 점유 중'
                                : isMainAd && hasActiveMainAd
                                    ? '다른 광고 사용 중 (1개만 가능)'
                                    : isSearchAd && hasActiveSearchAd
                                        ? '다른 검색 광고 사용 중 (1개만 가능)'
                                        : productId == 'search_unlock'
                                            ? '이미 구매함'
                                            : '구매 불가',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        // ⏱️ 잠금된 광고의 카운트다운 표시
                        if (isThisLocked) ...[
                          Builder(builder: (context) {
                            // 해당 광고의 잠금 만료 시간 가져오기
                            DateTime? lockedExpiresAt;
                            if (productId == 'corp_ad_A')
                              lockedExpiresAt = _lockedAExpiresAt;
                            else if (productId == 'corp_ad_B')
                              lockedExpiresAt = _lockedBExpiresAt;
                            else if (productId == 'corp_ad_C')
                              lockedExpiresAt = _lockedCExpiresAt;
                            else if (productId == 'corp_ad_search_a')
                              lockedExpiresAt = _lockedSearchAExpiresAt;
                            else if (productId == 'corp_ad_search_b')
                              lockedExpiresAt = _lockedSearchBExpiresAt;
                            else if (productId == 'corp_ad_search_c')
                              lockedExpiresAt = _lockedSearchCExpiresAt;

                            if (lockedExpiresAt == null)
                              return const SizedBox.shrink();

                            return Column(
                              children: [
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade400,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.timer,
                                          size: 12, color: Colors.white),
                                      const SizedBox(width: 4),
                                      Text(
                                        '해제까지: ${_formatRemainingTime(lockedExpiresAt)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ],
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// 상단 고정 바 위젯 정의
