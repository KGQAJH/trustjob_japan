import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/components/top_navigation_bar_nomal_form_main.dart';
import 'package:trustjob/components/popup/msgbox.dart';
import 'package:flutter_svg/flutter_svg.dart'; // flutter_svg 패키지 import
import 'package:intl/intl.dart';
import 'dart:ui';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

// ───────────────────────────────────────────────────────────────────────────────
class SubscriptionPageUser extends StatefulWidget {
  final String userId;
  final String corpId;
  final String currentUserType;
  final int? initialCoin; // ✅ MyInfoPage의 coin을 전달받아 초기 노출

  const SubscriptionPageUser({
    super.key,
    required this.userId,
    required this.corpId,
    required this.currentUserType,
    this.initialCoin, // ✅ 선택 인자
  });

  @override
  State<SubscriptionPageUser> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPageUser>
    with TickerProviderStateMixin {
  final _iap = InAppPurchase.instance;
  late StreamSubscription<List<PurchaseDetails>> _sub;

  List<ProductDetails> _products = [];
  bool _loading = true;
  late String? _userId;
  bool isAPurchased = false;
  bool isBPurchased = false;
  bool isCPurchased = false;
  bool isDPurchased = false;
  bool isEPurchased = false;
  bool isFPurchased = false;
  bool isSearchAPurchased = false;
  bool isSearchBPurchased = false;
  bool isSearchCPurchased = false;
  bool isSearchDPurchased = false;
  bool isSearchEPurchased = false;
  bool isSearchFPurchased = false;

  // 🔒 이미 다른 유저가 사용 중인지
  bool isALocked = false;
  bool isBLocked = false;
  bool isCLocked = false;
  bool isDLocked = false;
  bool isELocked = false;
  bool isFLocked = false;
  bool isSearchALocked = false;
  bool isSearchBLocked = false;
  bool isSearchCLocked = false;
  bool isSearchDLocked = false;
  bool isSearchELocked = false;
  bool isSearchFLocked = false;

  // ⏱️ 다른 유저가 점유 중인 광고의 만료 시간
  DateTime? _lockedAExpiresAt;
  DateTime? _lockedBExpiresAt;
  DateTime? _lockedCExpiresAt;
  DateTime? _lockedDExpiresAt;
  DateTime? _lockedEExpiresAt;
  DateTime? _lockedFExpiresAt;
  DateTime? _lockedSearchAExpiresAt;
  DateTime? _lockedSearchBExpiresAt;
  DateTime? _lockedSearchCExpiresAt;
  DateTime? _lockedSearchDExpiresAt;
  DateTime? _lockedSearchEExpiresAt;
  DateTime? _lockedSearchFExpiresAt;

  int userCoin = 0; // 보유 씨앗 (서버에서 가져옴)
  final userId = "123"; // 예제 user_id

  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  // 🔐 중복 클릭 방지: 현재 처리 중인 상품 ID
  String? _processingItemId;

  // 🔄 구매 정리 중 플래그
  bool _isCleaningPurchase = false;

  // 💳 결제 진행 중 플래그 (로딩 오버레이용)
  bool _isPurchasing = false;

  // ⏱️ 만료 시간 (카운트다운용)
  DateTime? _mainAdExpiresAt; // 메인 광고 만료 시간
  DateTime? _searchAdExpiresAt; // 검색 광고 만료 시간
  Timer? _countdownTimer; // 카운트다운 타이머

  // 탭 컨트롤러
  late TabController _tabController;

  // 광고 등록 섹션 상태
  String? _selectedDailyGrade; // 'premium', 'prime', 'classic'
  String? _selectedSearchGrade; // 'premium', 'prime', 'classic'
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
      'name': '탑 쇼케이스A(1일)',
      'icon': Icons.star,
      'desc':
          '"오늘의 주인공, 바로 나!"\n\n🔹 메인 최상단 1번 슬롯\n🔹 급한 취업! 빠른 매칭!\n🔹 즉시 기업 시선 확보\n🔹 최고 노출 효과',
      'cost': 700,
      'product_id': 'user_ad_A',
    },
    {
      'name': '탑 쇼케이스B(1일)',
      'icon': Icons.star,
      'desc':
          '"오늘의 주인공, 바로 나!"\n\n🔹 메인 최상단 2번 슬롯\n🔹 급한 취업! 빠른 매칭!\n🔹 즉시 기업 시선 확보\n🔹 최고 노출 효과',
      'cost': 700,
      'product_id': 'user_ad_B',
    },
    {
      'name': '쇼케이스C(1일)',
      'icon': Icons.star,
      'desc':
          '"기회는 준비된 사람에게 옵니다"\n\n🔹 메인 중간 3번 슬롯\n🔹 안정적인 노출 효과\n🔹 경쟁률 대비 효율적\n🔹 부담 없는 가격',
      'cost': 400,
      'product_id': 'user_ad_C',
    },
    {
      'name': '쇼케이스D(1일)',
      'icon': Icons.star,
      'desc':
          '"기회는 준비된 사람에게 옵니다"\n\n🔹 메인 중간 4번 슬롯\n🔹 안정적인 노출 효과\n🔹 경쟁률 대비 효율적\n🔹 부담 없는 가격',
      'cost': 400,
      'product_id': 'user_ad_D',
    },
    {
      'name': '라이트 쇼케이스E(1일)',
      'icon': Icons.star,
      'desc':
          '"한 번쯤 나도 주목받아볼까?"\n\n🔹 메인 하단 5번 슬롯\n🔹 입문자 추천 상품\n🔹 가벼운 시작 가능\n🔹 최소 비용 광고',
      'cost': 200,
      'product_id': 'user_ad_E',
    },
    {
      'name': '라이트 쇼케이스F(1일)',
      'icon': Icons.star,
      'desc':
          '"한 번쯤 나도 주목받아볼까?"\n\n🔹 메인 하단 6번 슬롯\n🔹 입문자 추천 상품\n🔹 가벼운 시작 가능\n🔹 최소 비용 광고',
      'cost': 200,
      'product_id': 'user_ad_F',
    },
    {
      'name': '검색 프리미어A(1일)',
      'icon': Icons.search,
      'desc':
          '"검색 최상단의 주인공 자리"\n\n🔹 검색 페이지 최상단 1번 슬롯\n🔹 기업이 가장 먼저 보는 프로필\n🔹 당일 지원/연락률 극대화\n🔹 프리미엄 검색 광고',
      'cost': 350,
      'product_id': 'user_ad_search_a',
    },
    {
      'name': '검색 프리미어B(1일)',
      'icon': Icons.search,
      'desc':
          '"검색 최상단의 주인공 자리"\n\n🔹 검색 페이지 최상단 2번 슬롯\n🔹 기업이 가장 먼저 보는 프로필\n🔹 당일 지원/연락률 극대화\n🔹 프리미엄 검색 광고',
      'cost': 350,
      'product_id': 'user_ad_search_b',
    },
    {
      'name': '검색 부스터C(1일)',
      'icon': Icons.search,
      'desc':
          '"경쟁자보다 앞서서 노출!"\n\n🔹 검색 페이지 중간 3번 슬롯\n🔹 안정적 노출 확보\n🔹 클릭률 우수\n🔹 가격 대비 효율 최고',
      'cost': 200,
      'product_id': 'user_ad_search_c',
    },
    {
      'name': '검색 부스터D(1일)',
      'icon': Icons.search,
      'desc':
          '"경쟁자보다 앞서서 노출!"\n\n🔹 검색 페이지 중간 4번 슬롯\n🔹 안정적 노출 확보\n🔹 클릭률 우수\n🔹 가격 대비 효율 최고',
      'cost': 200,
      'product_id': 'user_ad_search_d',
    },
    {
      'name': '검색 추천E(1일)',
      'icon': Icons.search,
      'desc':
          '"발견 확률을 자연스럽게 올린다"\n\n🔹 검색 페이지 하단 5번 슬롯\n🔹 합리적인 가격\n🔹 기본 노출 보장\n🔹 가벼운 시작 가능',
      'cost': 100,
      'product_id': 'user_ad_search_e',
    },
    {
      'name': '검색 추천F(1일)',
      'icon': Icons.search,
      'desc':
          '"발견 확률을 자연스럽게 올린다"\n\n🔹 검색 페이지 하단 6번 슬롯\n🔹 합리적인 가격\n🔹 기본 노출 보장\n🔹 가벼운 시작 가능',
      'cost': 100,
      'product_id': 'user_ad_search_f',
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

  // ✅ 초기 데이터 로딩 완료 여부
  bool _isDataLoaded = false;

  // ────────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _scrollController.addListener(_handleScroll);

    // 광고 등록 Lottie 애니메이션 컨트롤러 초기화 (0.5배 속도)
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
      // 1. userId 로드
      await _loadUserId();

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
      // 데일리: 프리미엄 자동 선택
      if (!isALocked && !isAPurchased) {
        _selectedDailyGrade = 'premium';
        _playDailyLottieAnimation();
      } else if (!isCLocked && !isCPurchased) {
        _selectedDailyGrade = 'prime';
        _playDailyLottieAnimation();
      } else if (!isELocked && !isEPurchased) {
        _selectedDailyGrade = 'classic';
        _playDailyLottieAnimation();
      }

      // 서치: 프리미엄 자동 선택
      if (!isSearchALocked && !isSearchAPurchased) {
        _selectedSearchGrade = 'premium';
        _playSearchLottieAnimation();
      } else if (!isSearchCLocked && !isSearchCPurchased) {
        _selectedSearchGrade = 'prime';
        _playSearchLottieAnimation();
      } else if (!isSearchELocked && !isSearchEPurchased) {
        _selectedSearchGrade = 'classic';
        _playSearchLottieAnimation();
      }
    });
  }

  /// ⏱️ 만료 시간 로드
  Future<void> _loadExpirationTimes() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) return;

    try {
      // 메인 광고 만료 시간 조회
      final mainRes = await http.get(Uri.parse(
          '${AppConfig.apiBaseUrl}/ads_user/my_active?user_id=$userId&group=MAIN'));
      if (mainRes.statusCode == 200) {
        final data = jsonDecode(mainRes.body);
        if (data['expires_at'] != null) {
          _mainAdExpiresAt = DateTime.parse(data['expires_at']);
        }
      }

      // 검색 광고 만료 시간 조회
      final searchRes = await http.get(Uri.parse(
          '${AppConfig.apiBaseUrl}/ads_user/my_active?user_id=$userId&group=SEARCH'));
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

      // ✅ 잠금된 광고 만료 체크 (다른 유저의 광고가 만료되면 구매 가능)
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
      if (_lockedDExpiresAt != null && _lockedDExpiresAt!.isBefore(now)) {
        _lockedDExpiresAt = null;
        needsRefresh = true;
      }
      if (_lockedEExpiresAt != null && _lockedEExpiresAt!.isBefore(now)) {
        _lockedEExpiresAt = null;
        needsRefresh = true;
      }
      if (_lockedFExpiresAt != null && _lockedFExpiresAt!.isBefore(now)) {
        _lockedFExpiresAt = null;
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
      if (_lockedSearchDExpiresAt != null &&
          _lockedSearchDExpiresAt!.isBefore(now)) {
        _lockedSearchDExpiresAt = null;
        needsRefresh = true;
      }
      if (_lockedSearchEExpiresAt != null &&
          _lockedSearchEExpiresAt!.isBefore(now)) {
        _lockedSearchEExpiresAt = null;
        needsRefresh = true;
      }
      if (_lockedSearchFExpiresAt != null &&
          _lockedSearchFExpiresAt!.isBefore(now)) {
        _lockedSearchFExpiresAt = null;
        needsRefresh = true;
      }

      // 만료된 항목이 있으면 상태 갱신
      if (needsRefresh) {
        _loadPurchaseStatus();
        _checkGlobalLocks();
      }

      // UI 갱신 (카운트다운 업데이트)
      setState(() {});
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
    final userId = prefs.getString('userId');
    if (userId == null) return;

    try {
      final resultA = await checkAPurchased(userId);
      final resultB = await checkBPurchased(userId);
      final resultC = await checkCPurchased(userId);
      final resultD = await checkDPurchased(userId);
      final resultE = await checkEPurchased(userId);
      final resultF = await checkFPurchased(userId);
      final resultSearchA = await checkSearchAdPurchased(userId, 'SEARCH_A');
      final resultSearchB = await checkSearchAdPurchased(userId, 'SEARCH_B');
      final resultSearchC = await checkSearchAdPurchased(userId, 'SEARCH_C');
      final resultSearchD = await checkSearchAdPurchased(userId, 'SEARCH_D');
      final resultSearchE = await checkSearchAdPurchased(userId, 'SEARCH_E');
      final resultSearchF = await checkSearchAdPurchased(userId, 'SEARCH_F');
      setState(() {
        isAPurchased = resultA;
        isBPurchased = resultB;
        isCPurchased = resultC;
        isDPurchased = resultD;
        isEPurchased = resultE;
        isFPurchased = resultF;
        isSearchAPurchased = resultSearchA;
        isSearchBPurchased = resultSearchB;
        isSearchCPurchased = resultSearchC;
        isSearchDPurchased = resultSearchD;
        isSearchEPurchased = resultSearchE;
        isSearchFPurchased = resultSearchF;
      });
    } catch (e) {
      print("❌ 광고 구매 여부 로딩 실패: $e");
    }
  }

  Future<void> _loadUserId() async {
    // ✅ 유저 구독 페이지: 반드시 userId를 사용해야 함 (기존 bug: corpId 사용)
    _userId = widget.userId;
    // (선택) 위젯에 값이 비어 있으면 SharedPreferences에서 보조로 읽기
    if (_userId == null || _userId!.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      _userId = prefs.getString('userId');
    }
    debugPrint("✅ userId 불러옴(위젯/Prefs): $_userId");
  }

  /// 서버에서 보유 씨앗 가져오기
  Future<void> _fetchUserCoin() async {
    if (_userId == null || _userId!.isEmpty) {
      debugPrint("⚠️ [COIN] userId가 null 또는 비어있음");
      return;
    }

    debugPrint("💰 [COIN] 씨앗 조회 시작: userId=$_userId");

    try {
      final url = Uri.parse(
          '${AppConfig.apiBaseUrl}/purchase/user/total_balance?user_id=$_userId');
      final res = await http.get(url);

      debugPrint("💰 [COIN] 서버 응답: ${res.statusCode}");

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final newBalance = int.tryParse(data['balance'].toString()) ?? 0;
        debugPrint("💰 [COIN] 응답 데이터: $data");
        debugPrint("💰 [COIN] 새 잔액: $newBalance");
        setState(() {
          userCoin = newBalance;
        });
      } else {
        debugPrint("❌ [COIN] 보유 씨앗 가져오기 실패 ${res.statusCode}: ${res.body}");
      }
    } catch (e) {
      debugPrint("❌ [COIN] 보유 씨앗 가져오기 오류 $e");
    }
  }

  // ───────── 다른 유저가 활성화한 광고 존재 여부 및 만료 시간 ─────────
  Future<void> _checkGlobalLocks() async {
    final prefs = await SharedPreferences.getInstance();
    final myUserId = prefs.getString('userId') ?? '';

    // 잠금 여부와 만료 시간을 함께 반환
    Future<Map<String, dynamic>> checkLock(String type) async {
      final url = Uri.parse(
          '${AppConfig.apiBaseUrl}/ads_user/lock_info?ad_type=$type&user_id=$myUserId');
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
      checkLock('D'),
      checkLock('E'),
      checkLock('F'),
      checkLock('SEARCH_A'),
      checkLock('SEARCH_B'),
      checkLock('SEARCH_C'),
      checkLock('SEARCH_D'),
      checkLock('SEARCH_E'),
      checkLock('SEARCH_F'),
    ]);
    if (!mounted) return;
    setState(() {
      isALocked = results[0]['locked'];
      isBLocked = results[1]['locked'];
      isCLocked = results[2]['locked'];
      isDLocked = results[3]['locked'];
      isELocked = results[4]['locked'];
      isFLocked = results[5]['locked'];
      isSearchALocked = results[6]['locked'];
      isSearchBLocked = results[7]['locked'];
      isSearchCLocked = results[8]['locked'];
      isSearchDLocked = results[9]['locked'];
      isSearchELocked = results[10]['locked'];
      isSearchFLocked = results[11]['locked'];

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
      _lockedDExpiresAt = results[3]['expires_at'] != null
          ? DateTime.parse(results[3]['expires_at'])
          : null;
      _lockedEExpiresAt = results[4]['expires_at'] != null
          ? DateTime.parse(results[4]['expires_at'])
          : null;
      _lockedFExpiresAt = results[5]['expires_at'] != null
          ? DateTime.parse(results[5]['expires_at'])
          : null;
      _lockedSearchAExpiresAt = results[6]['expires_at'] != null
          ? DateTime.parse(results[6]['expires_at'])
          : null;
      _lockedSearchBExpiresAt = results[7]['expires_at'] != null
          ? DateTime.parse(results[7]['expires_at'])
          : null;
      _lockedSearchCExpiresAt = results[8]['expires_at'] != null
          ? DateTime.parse(results[8]['expires_at'])
          : null;
      _lockedSearchDExpiresAt = results[9]['expires_at'] != null
          ? DateTime.parse(results[9]['expires_at'])
          : null;
      _lockedSearchEExpiresAt = results[10]['expires_at'] != null
          ? DateTime.parse(results[10]['expires_at'])
          : null;
      _lockedSearchFExpiresAt = results[11]['expires_at'] != null
          ? DateTime.parse(results[11]['expires_at'])
          : null;
    });
  }

  /// 상품 구매 처리 (씨앗 차감)
  Future<void> _buyItem(Map<String, dynamic> item) async {
    // 🔒 중복 클릭 방지: 이미 다른 구매가 진행 중이면 무시
    if (_processingItemId != null) {
      if (mounted) {
        msgbox(context, '알림', '처리 중입니다. 잠시만 기다려주세요...', true, () {});
      }
      return;
    }

    final String productId = item['product_id'];

    // ✅ 묶음별 활성화 상태 확인
    // 메인 광고 (탑 쇼케이스 + 쇼케이스 + 라이트 쇼케이스) = 1묶음
    final bool hasActiveMainAd = isAPurchased ||
        isBPurchased ||
        isCPurchased ||
        isDPurchased ||
        isEPurchased ||
        isFPurchased;
    // 검색 광고 (검색 프리미어 + 검색 부스터 + 검색 추천) = 1묶음
    final bool hasActiveSearchAd = isSearchAPurchased ||
        isSearchBPurchased ||
        isSearchCPurchased ||
        isSearchDPurchased ||
        isSearchEPurchased ||
        isSearchFPurchased;

    // ✅ 광고 타입 분류
    final bool isMainAd = [
      'user_ad_A',
      'user_ad_B',
      'user_ad_C',
      'user_ad_D',
      'user_ad_E',
      'user_ad_F'
    ].contains(productId);
    final bool isSearchAd = [
      'user_ad_search_a',
      'user_ad_search_b',
      'user_ad_search_c',
      'user_ad_search_d',
      'user_ad_search_e',
      'user_ad_search_f'
    ].contains(productId);

    // ✅ 해당 광고가 잠겨있는지 확인 (다른 유저가 점유)
    bool isThisLocked = false;
    if (productId == 'user_ad_A')
      isThisLocked = isALocked;
    else if (productId == 'user_ad_B')
      isThisLocked = isBLocked;
    else if (productId == 'user_ad_C')
      isThisLocked = isCLocked;
    else if (productId == 'user_ad_D')
      isThisLocked = isDLocked;
    else if (productId == 'user_ad_E')
      isThisLocked = isELocked;
    else if (productId == 'user_ad_F')
      isThisLocked = isFLocked;
    else if (productId == 'user_ad_search_a')
      isThisLocked = isSearchALocked;
    else if (productId == 'user_ad_search_b')
      isThisLocked = isSearchBLocked;
    else if (productId == 'user_ad_search_c')
      isThisLocked = isSearchCLocked;
    else if (productId == 'user_ad_search_d')
      isThisLocked = isSearchDLocked;
    else if (productId == 'user_ad_search_e')
      isThisLocked = isSearchELocked;
    else if (productId == 'user_ad_search_f') isThisLocked = isSearchFLocked;

    // ✅ 중복 구매 방지: 해당 광고가 잠겨있거나, 같은 묶음의 다른 광고가 이미 활성화된 경우
    final bool isAlreadyPurchasedOrLocked = isThisLocked ||
        (isMainAd && hasActiveMainAd) ||
        (isSearchAd && hasActiveSearchAd);

    if (isAlreadyPurchasedOrLocked) {
      String message = isThisLocked
          ? '다른 유저가 사용 중인 광고입니다.'
          : '이미 다른 광고를 사용 중입니다. (묶음당 1개만 가능)';
      msgbox(context, '알림', message, true, () {});
      return;
    }

    final cost = item['cost'] as int;
    if (userCoin < cost) {
      msgbox(context, '알림', '씨앗이 부족합니다.', true, () {});
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) return;

    // 🔒 처리 시작 - 잠금 설정
    setState(() {
      _processingItemId = productId;
    });

    final orderId = DateTime.now().millisecondsSinceEpoch.toString();
    /* ad_type·usage_type 매핑 ------------------------------ */
    const adMap = {
      'user_ad_A': 'A',
      'user_ad_B': 'B',
      'user_ad_C': 'C',
      'user_ad_D': 'D',
      'user_ad_E': 'E',
      'user_ad_F': 'F',
      'user_ad_search_a': 'SEARCH_A',
      'user_ad_search_b': 'SEARCH_B',
      'user_ad_search_c': 'SEARCH_C',
      'user_ad_search_d': 'SEARCH_D',
      'user_ad_search_e': 'SEARCH_E',
      'user_ad_search_f': 'SEARCH_F',
    };
    final String adType = adMap[item['product_id']] ?? '';

    String usageType = '';
    if (adType.startsWith('SEARCH_')) {
      usageType = '서치${adType.substring(7)}광고'; // SEARCH_A -> 서치A광고
    } else {
      usageType = '$adType광고';
    }

    final body = {
      'user_id': userId,
      'product_id': item['product_id'],
      'use_quantity': cost,
      'usage_type': usageType, // A광고 ~ F광고, 서치광고
      'order_id': orderId,
      'receipt': 'manual-$orderId',
    };

    try {
      // ⏱️ 구매 API 호출 (15초 타임아웃)
      final res = await http
          .post(
        Uri.parse('${AppConfig.apiBaseUrl}/purchase/user/use'),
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
        // ⏱️ 광고 활성화 요청 (10초 타임아웃 - 중요하지 않음, 백엔드에서 재처리 가능)
        try {
          await http
              .post(
                Uri.parse('${AppConfig.apiBaseUrl}/ads_user/activate'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'user_id': userId,
                  'ad_type': adType,
                }),
              )
              .timeout(const Duration(seconds: 10));
        } catch (activationError) {
          debugPrint('광고 활성화 API 실패 (무시 가능): $activationError');
          // 활성화 실패는 무시 - 구매는 이미 완료됨
        }

        setState(() {
          userCoin -= cost;
          if (item['product_id'] == 'user_ad_A') isAPurchased = true;
          if (item['product_id'] == 'user_ad_B') isBPurchased = true;
          if (item['product_id'] == 'user_ad_C') isCPurchased = true;
          if (item['product_id'] == 'user_ad_D') isDPurchased = true;
          if (item['product_id'] == 'user_ad_E') isEPurchased = true;
          if (item['product_id'] == 'user_ad_F') isFPurchased = true;
          if (item['product_id'] == 'user_ad_search_a')
            isSearchAPurchased = true;
          if (item['product_id'] == 'user_ad_search_b')
            isSearchBPurchased = true;
          if (item['product_id'] == 'user_ad_search_c')
            isSearchCPurchased = true;
          if (item['product_id'] == 'user_ad_search_d')
            isSearchDPurchased = true;
          if (item['product_id'] == 'user_ad_search_e')
            isSearchEPurchased = true;
          if (item['product_id'] == 'user_ad_search_f')
            isSearchFPurchased = true;
        });

        // 2️⃣ 서버 기준 최신 잔액 동기화
        await _fetchUserCoin();

        // 3️⃣ 잠금/구매 상태 즉시 갱신
        await _checkGlobalLocks();
        await _loadPurchaseStatus();
        await _loadExpirationTimes(); // ⏱️ 만료 시간 즉시 갱신

        // 4️⃣ A광고 구매 후처리
        if (item['product_id'] == 'user_ad_A') {
          await _handleAdPurchase(userId);
        }

        if (mounted) {
          msgbox(context, '구매 완료', '${item['name']} 구매가 완료되었습니다.', true, () {});
        }
      } else {
        // 🚨 실패 원인별 상세 메시지
        String message = '구매 실패: ${data['message']}';
        if (data['message'] == 'ad_type_taken') {
          message = '다른 유저가 먼저 구매했습니다. 다른 광고를 선택해주세요.';
        } else if (data['message'] == 'active_ad_exists') {
          message = '이미 다른 광고를 사용 중입니다.';
        } else if (data['message'] == 'insufficient_balance') {
          message = '씨앗이 부족합니다.';
        }

        if (mounted) {
          msgbox(context, '구매 실패', message, true, () {});
        }
      }
    } catch (e) {
      debugPrint('서버 요청 실패: $e');
      String errorMessage = '서버 요청 실패';

      // 🌐 네트워크 오류 상세 분류
      if (e.toString().contains('TimeoutException') ||
          e.toString().contains('초과')) {
        errorMessage = '네트워크 연결이 불안정합니다. 잠시 후 다시 시도해주세요.';
      } else if (e.toString().contains('SocketException') ||
          e.toString().contains('Failed host lookup')) {
        errorMessage = '인터넷 연결을 확인해주세요.';
      }

      if (mounted) {
        msgbox(context, '오류', errorMessage, true, () {});
      }
    } finally {
      // 🔓 처리 완료 - 잠금 해제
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
      debugPrint('[RESTORE] 🔄 구매 복원 시작...');

      // ✅ 구매 복원 (Android/iOS 모두 지원)
      await _iap.restorePurchases();
      debugPrint('[RESTORE] 구매 복원 요청 완료 - purchaseStream을 통해 처리됨');

      // restorePurchases()는 복원된 구매를 purchaseStream으로 전달하므로
      // _onPurchaseUpdated()에서 자동으로 처리됩니다.

      // 복원 완료될 때까지 잠시 대기
      await Future.delayed(const Duration(milliseconds: 1500));
      debugPrint('[RESTORE] ✅ 구매 복원 완료');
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

    setState(() {
      _products = response.productDetails;
      _loading = false;
    });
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
    setState(() {
      _isPurchasing = true;
    });

    final param = PurchaseParam(productDetails: pd);

    try {
      _iap.buyConsumable(purchaseParam: param, autoConsume: false);
      debugPrint('💰 [BUY] buyConsumable 호출 완료 - Google Play 화면으로 이동 대기 중');
    } catch (e) {
      debugPrint('❌ [BUY] buyConsumable 호출 실패: $e');
      _processingItemId = null; // 실패 시 초기화
      setState(() {
        _isPurchasing = false; // 실패 시 로딩 해제
      });
      if (mounted) {
        msgbox(context, '오류', '구매 시작 실패: $e', true, () {});
      }
    }
  }

  // ✅ 소모성 판별: 씨앗류만 소모 처리
  bool _isConsumable(String productId) {
    return productId.startsWith('seed_');
  }

  // ✅ 기존에 소유한 구매 정리 (itemAlreadyOwned 에러 해결)
  Future<void> _consumeOwnedPurchase(String? productId) async {
    // 이미 정리 중이면 중복 실행 방지
    if (_isCleaningPurchase) {
      debugPrint('⚠️ [CONSUME] 이미 구매 정리 중입니다. 스킵.');
      if (mounted) {
        msgbox(context, '알림', '구매 정리 중입니다. 잠시만 기다려주세요...', true, () {});
      }
      return;
    }

    _isCleaningPurchase = true;

    try {
      final targetProduct = productId ?? 'unknown';
      debugPrint('🔄 [CONSUME] 기존 구매 정리 시작: $targetProduct');

      // restorePurchases 호출 - pending 구매들이 purchaseStream으로 전달됨
      // purchaseStream에서 자동으로 consume됨
      await _iap.restorePurchases();
      debugPrint('🔄 [CONSUME] restorePurchases() 호출 완료');

      // 복원된 구매가 purchaseStream으로 들어와서 처리될 때까지 대기
      await Future.delayed(const Duration(seconds: 3));

      debugPrint('✅ [CONSUME] 구매 정리 완료');

      // 사용자에게 안내
      if (mounted) {
        msgbox(context, '완료', '구매 정리가 완료되었습니다.\n5초 후 다시 시도해주세요.', true, () {});
      }
    } catch (e) {
      debugPrint('❌ [CONSUME] 구매 정리 실패: $e');
      if (mounted) {
        msgbox(
            context, '오류', '구매 정리 중 오류가 발생했습니다.\n잠시 후 다시 시도해주세요.', true, () {});
      }
    } finally {
      _isCleaningPurchase = false;
    }
  }

  // ───────────────────────── 구매 콜백 ─────────────────────────────────────────
  Future<void> _onPurchaseUpdated(List<PurchaseDetails> details) async {
    debugPrint('🎯 [IAP] _onPurchaseUpdated 호출됨, 구매 건수: ${details.length}');

    for (final p in details) {
      debugPrint('🎯 [IAP] 구매 상태: ${p.status}, 상품ID: ${p.productID}');

      if (p.status == PurchaseStatus.error) {
        final errorCode = p.error?.code ?? '';
        final errorMessage = p.error?.message ?? '';
        debugPrint('❌ [IAP] 구매 실패');
        debugPrint('   - 메시지: $errorMessage');
        debugPrint('   - 코드: $errorCode');
        debugPrint('   - 상품ID: ${p.productID}');
        debugPrint('   - _processingItemId: $_processingItemId');

        // itemAlreadyOwned 에러 처리: 메시지에 'itemAlreadyOwned' 또는 'Already owned' 포함
        if (errorMessage.contains('itemAlreadyOwned') ||
            errorMessage.contains('Already owned') ||
            errorCode.contains('itemAlreadyOwned')) {
          debugPrint('🔄 [IAP] itemAlreadyOwned 감지 - pending 구매 정리 시도');

          // productID가 비어있으면 _processingItemId 사용
          final productToConsume =
              p.productID.isNotEmpty ? p.productID : _processingItemId;

          if (productToConsume != null && _isConsumable(productToConsume)) {
            debugPrint('🔥 [IAP] 기존 구매 consume 시도: $productToConsume');
            await _consumeOwnedPurchase(productToConsume);
          } else {
            debugPrint('⚠️ [IAP] productToConsume이 null이거나 consumable이 아님');
          }
        }

        if (mounted) {
          setState(() {
            _isPurchasing = false; // 💳 에러 시 로딩 해제
          });
          msgbox(context, '구매 실패', '${p.error?.message ?? '알 수 없는 오류'}', true,
              () {});
        }
        if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        _processingItemId = null; // 에러 시 초기화
        continue;
      }

      if (p.status == PurchaseStatus.pending) {
        debugPrint('⏳ [IAP] 구매 대기 중...');
        // pending은 나중에 다시 처리될 수 있으므로 초기화하지 않음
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
        _processingItemId = null; // 취소 시 초기화
        continue;
      }

      // ✅ purchased 또는 restored 상태만 처리
      if (p.status != PurchaseStatus.purchased &&
          p.status != PurchaseStatus.restored) {
        debugPrint('⚠️ [IAP] 알 수 없는 구매 상태: ${p.status}');
        continue;
      }

      final isRestored = p.status == PurchaseStatus.restored;
      debugPrint('✅ [IAP] 구매 ${isRestored ? "복원" : "완료"}! 상품: ${p.productID}');
      debugPrint(
          '📝 [IAP] 영수증 길이: ${p.verificationData.serverVerificationData.length}');
      debugPrint('📝 [IAP] 구매 ID: ${p.purchaseID}');

      // 서버 기록 (중복 구매는 서버에서 자동으로 필터링됨)
      await _sendPurchaseToServer(widget.userId, p);

      // 최신 씨앗 잔액 반영
      await _fetchUserCoin();
      debugPrint('💰 [IAP] 씨앗 갱신 완료, 현재 잔액: $userCoin');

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

      // 구매 완료 후 _processingItemId 초기화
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

  // ───────────────────────────────────────────── A광고 후처리 ───────────────
  Future<void> _handleAdPurchase(String userId) async {
    try {
      // ① 서버에 A광고 활성화 요청
      await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/ads_user/activate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId, 'ad_type': 'A'}),
      );

      // ② 로컬 플래그 저장 (선택)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('ad_purchased_$userId', true);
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
    final userId = prefs.getString('userId');
    final isUser = userId != null && userId.isNotEmpty;

    debugPrint('📤 [IAP] isUser: $isUser, userId: $userId, uid: $uid');

    // 상품별 지급 씨앗 수량 (productCoinMap은 클래스 상단에 이미 존재)
    final coinAmount = productCoinMap[p.productID] ?? 1;

    debugPrint('💰 [IAP] 상품ID: ${p.productID}, 씨앗 수량: $coinAmount');

    final body = {
      'user_id': isUser ? userId : uid,
      'product_id': p.productID,
      'order_id': orderId,
      'receipt': p.verificationData.serverVerificationData,
      'quantity': coinAmount,
    };

    // ✅ 유저는 user API로 보내야 함
    final url = '${AppConfig.apiBaseUrl}/purchase/user';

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

  Future<bool> checkAPurchased(String userId) async {
    final response = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/user/check_purchase?user_id=$userId&usage_type=A광고'));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['purchased'] == true;
    } else {
      throw Exception("A상품 구매 여부 확인 실패");
    }
  }

  Future<bool> checkBPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/user/check_purchase?user_id=$userId&usage_type=B광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkCPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/user/check_purchase?user_id=$userId&usage_type=C광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkDPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/user/check_purchase?user_id=$userId&usage_type=D광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkEPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/user/check_purchase?user_id=$userId&usage_type=E광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkFPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/user/check_purchase?user_id=$userId&usage_type=F광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkSearchAdPurchased(String userId, String adType) async {
    String usageType = '';
    if (adType == 'SEARCH_A')
      usageType = '서치A광고';
    else if (adType == 'SEARCH_B')
      usageType = '서치B광고';
    else if (adType == 'SEARCH_C')
      usageType = '서치C광고';
    else if (adType == 'SEARCH_D')
      usageType = '서치D광고';
    else if (adType == 'SEARCH_E')
      usageType = '서치E광고';
    else
      usageType = '서치F광고';

    final res = await http.get(Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/user/check_purchase?user_id=$userId&usage_type=$usageType'));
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
                            // 데일리 광고 등록
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                '광고(데일리)',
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
                                '광고(서치)',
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
                          const SizedBox(width: 8),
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
      padding: const EdgeInsets.only(left: 16, right: 16), // top padding X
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
                    color: Colors.grey.withOpacity(0.1),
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

  // 데일리 광고 등록 섹션
  Widget _buildDailyAdSection() {
    // ✅ 메인 그룹(A~F) 중 하나라도 내가 구매했는지 확인
    final bool hasActiveMainAd = isAPurchased ||
        isBPurchased ||
        isCPurchased ||
        isDPurchased ||
        isEPurchased ||
        isFPurchased;

    // 선택된 상품 정보 가져오기 (잠금/구매 상태에 따라 우선순위 적용)
    Map<String, dynamic>? selectedItem;
    bool isLocked = false;
    DateTime? lockedExpiresAt;

    if (_selectedDailyGrade != null) {
      String? productId;
      if (_selectedDailyGrade == 'premium') {
        // A가 잠겨있거나 구매 중이면 B, 둘 다 가능하면 A (우선순위)
        if (isALocked || isAPurchased) {
          productId = 'user_ad_B';
          isLocked = isBLocked;
          lockedExpiresAt = _lockedBExpiresAt;
        } else {
          productId = 'user_ad_A';
          isLocked = isALocked;
          lockedExpiresAt = _lockedAExpiresAt;
        }
      } else if (_selectedDailyGrade == 'prime') {
        // C가 잠겨있거나 구매 중이면 D, 둘 다 가능하면 C (우선순위)
        if (isCLocked || isCPurchased) {
          productId = 'user_ad_D';
          isLocked = isDLocked;
          lockedExpiresAt = _lockedDExpiresAt;
        } else {
          productId = 'user_ad_C';
          isLocked = isCLocked;
          lockedExpiresAt = _lockedCExpiresAt;
        }
      } else if (_selectedDailyGrade == 'classic') {
        // E가 잠겨있거나 구매 중이면 F, 둘 다 가능하면 E (우선순위)
        if (isELocked || isEPurchased) {
          productId = 'user_ad_F';
          isLocked = isFLocked;
          lockedExpiresAt = _lockedFExpiresAt;
        } else {
          productId = 'user_ad_E';
          isLocked = isELocked;
          lockedExpiresAt = _lockedEExpiresAt;
        }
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
    // ✅ 메인 그룹 중 하나라도 내가 구매했으면 "광고 진행중" 표시
    if (hasActiveMainAd) {
      statusMessage = '광고 진행중';
      statusColor = const Color(0xFF4CAF50); // 초록색
    } else if (isLocked) {
      if (lockedExpiresAt != null) {
        final remaining = lockedExpiresAt.difference(DateTime.now());
        if (remaining.isNegative) {
          statusMessage = '곧 구매 가능';
        } else {
          final hours = remaining.inHours;
          statusMessage = '잔여 ${hours}시간 후 구매 가능';
        }
      } else {
        statusMessage = '다른 유저 사용중';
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
          // 광고 등급 탭메뉴 (프리미엄, 프라임, 클래식)
          Row(
            children: [
              _buildTextTabButton(
                '프리미엄',
                _selectedDailyGrade == 'premium',
                onTap: () {
                  setState(() {
                    // ✅ 두 번 클릭해도 선택 해제되지 않음
                    if (_selectedDailyGrade != 'premium') {
                      _selectedDailyGrade = 'premium';
                      _playDailyLottieAnimation();
                    }
                  });
                },
              ),
              const SizedBox(width: 16),
              _buildTextTabButton(
                '프라임',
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
                '클래식',
                _selectedDailyGrade == 'classic',
                onTap: () {
                  setState(() {
                    // ✅ 두 번 클릭해도 선택 해제되지 않음
                    if (_selectedDailyGrade != 'classic') {
                      _selectedDailyGrade = 'classic';
                      _playDailyLottieAnimation();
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
              } else if (_selectedDailyGrade != null) {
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
                                              if (hasActiveMainAd &&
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
                                      !(statusMessage != null &&
                                          hasActiveMainAd))
                                    Text(
                                      statusMessage != null
                                          ? '*다른 유저가 사용중인 광고입니다.'
                                          : '*해당 상품은 구매 시점부터 1일간 사용 가능합니다.',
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
    // ✅ 서치 그룹(SEARCH_A~F) 중 하나라도 내가 구매했는지 확인
    final bool hasActiveSearchAd = isSearchAPurchased ||
        isSearchBPurchased ||
        isSearchCPurchased ||
        isSearchDPurchased ||
        isSearchEPurchased ||
        isSearchFPurchased;

    // 선택된 상품 정보 가져오기 (잠금/구매 상태에 따라 우선순위 적용)
    Map<String, dynamic>? selectedItem;
    bool isLocked = false;
    DateTime? lockedExpiresAt;

    if (_selectedSearchGrade != null) {
      String? productId;
      if (_selectedSearchGrade == 'premium') {
        // search_a가 잠겨있거나 구매 중이면 search_b, 둘 다 가능하면 search_a (우선순위)
        if (isSearchALocked || isSearchAPurchased) {
          productId = 'user_ad_search_b';
          isLocked = isSearchBLocked;
          lockedExpiresAt = _lockedSearchBExpiresAt;
        } else {
          productId = 'user_ad_search_a';
          isLocked = isSearchALocked;
          lockedExpiresAt = _lockedSearchAExpiresAt;
        }
      } else if (_selectedSearchGrade == 'prime') {
        // search_c가 잠겨있거나 구매 중이면 search_d, 둘 다 가능하면 search_c (우선순위)
        if (isSearchCLocked || isSearchCPurchased) {
          productId = 'user_ad_search_d';
          isLocked = isSearchDLocked;
          lockedExpiresAt = _lockedSearchDExpiresAt;
        } else {
          productId = 'user_ad_search_c';
          isLocked = isSearchCLocked;
          lockedExpiresAt = _lockedSearchCExpiresAt;
        }
      } else if (_selectedSearchGrade == 'classic') {
        // search_e가 잠겨있거나 구매 중이면 search_f, 둘 다 가능하면 search_e (우선순위)
        if (isSearchELocked || isSearchEPurchased) {
          productId = 'user_ad_search_f';
          isLocked = isSearchFLocked;
          lockedExpiresAt = _lockedSearchFExpiresAt;
        } else {
          productId = 'user_ad_search_e';
          isLocked = isSearchELocked;
          lockedExpiresAt = _lockedSearchEExpiresAt;
        }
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
    // ✅ 서치 그룹 중 하나라도 내가 구매했으면 "광고 진행중" 표시
    if (hasActiveSearchAd) {
      statusMessage = '광고 진행중';
      statusColor = const Color(0xFF4CAF50); // 초록색
    } else if (isLocked) {
      if (lockedExpiresAt != null) {
        final remaining = lockedExpiresAt.difference(DateTime.now());
        if (remaining.isNegative) {
          statusMessage = '곧 구매 가능';
        } else {
          final hours = remaining.inHours;
          statusMessage = '잔여 ${hours}시간 후 구매 가능';
        }
      } else {
        statusMessage = '다른 유저 사용중';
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
          // 광고 등급 탭메뉴 (프리미엄, 프라임, 클래식)
          Row(
            children: [
              _buildTextTabButton(
                '프리미엄',
                _selectedSearchGrade == 'premium',
                onTap: () {
                  setState(() {
                    // ✅ 두 번 클릭해도 선택 해제되지 않음
                    if (_selectedSearchGrade != 'premium') {
                      _selectedSearchGrade = 'premium';
                      _playSearchLottieAnimation();
                    }
                  });
                },
              ),
              const SizedBox(width: 16),
              _buildTextTabButton(
                '스페셜',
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
                '클래식',
                _selectedSearchGrade == 'classic',
                onTap: () {
                  setState(() {
                    // ✅ 두 번 클릭해도 선택 해제되지 않음
                    if (_selectedSearchGrade != 'classic') {
                      _selectedSearchGrade = 'classic';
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
                                              if (hasActiveSearchAd &&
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
                                      !(statusMessage != null &&
                                          hasActiveSearchAd))
                                    Text(
                                      statusMessage != null
                                          ? '*다른 유저가 사용중인 광고입니다.'
                                          : '*해당 상품은 구매 시점부터 1일간 사용 가능합니다.',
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
          color: isSelected ? const Color(0xFFEAB349) : Colors.grey.shade500,
        ),
      ),
    );
  }

  /// 광고 상품의 타입 추출 (daily, search)
  String? _getAdType(String productId) {
    if (productId.startsWith('user_ad_search_')) {
      return 'search';
    } else if (productId.startsWith('user_ad_')) {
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
    setState(() {
      _cartItems.clear();
    });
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
                // 장바구니 아이템 리스트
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
                          Text(
                            item['category'] ?? '상품',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(width: 8),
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

  /// 씨앗 구매 버튼
  Widget _buildGridButtons(List<String> items, Function(String) onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.5,
        children: items
            .map(
              (text) => ElevatedButton(
                onPressed: () => onTap(text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey[50],
                  foregroundColor: Colors.black,
                ),
                child: Text(text),
              ),
            )
            .toList(),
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

          // ✅ 묶음별 활성화 상태 확인
          // 메인 광고 (탑 쇼케이스 + 쇼케이스 + 라이트 쇼케이스) = 1묶음
          final hasActiveMainAd = isAPurchased ||
              isBPurchased ||
              isCPurchased ||
              isDPurchased ||
              isEPurchased ||
              isFPurchased;
          // 검색 광고 (검색 프리미어 + 검색 부스터 + 검색 추천) = 1묶음
          final hasActiveSearchAd = isSearchAPurchased ||
              isSearchBPurchased ||
              isSearchCPurchased ||
              isSearchDPurchased ||
              isSearchEPurchased ||
              isSearchFPurchased;

          // ✅ 광고 타입 구분
          final isMainAd = [
            'user_ad_A',
            'user_ad_B',
            'user_ad_C',
            'user_ad_D',
            'user_ad_E',
            'user_ad_F'
          ].contains(productId);
          final isSearchAd = [
            'user_ad_search_a',
            'user_ad_search_b',
            'user_ad_search_c',
            'user_ad_search_d',
            'user_ad_search_e',
            'user_ad_search_f'
          ].contains(productId);

          // 현재 아이템의 구매/잠김 상태
          bool isThisPurchased = false;
          bool isThisLocked = false;

          if (productId == 'user_ad_A') {
            isThisPurchased = isAPurchased;
            isThisLocked = isALocked;
          } else if (productId == 'user_ad_B') {
            isThisPurchased = isBPurchased;
            isThisLocked = isBLocked;
          } else if (productId == 'user_ad_C') {
            isThisPurchased = isCPurchased;
            isThisLocked = isCLocked;
          } else if (productId == 'user_ad_D') {
            isThisPurchased = isDPurchased;
            isThisLocked = isDLocked;
          } else if (productId == 'user_ad_E') {
            isThisPurchased = isEPurchased;
            isThisLocked = isELocked;
          } else if (productId == 'user_ad_F') {
            isThisPurchased = isFPurchased;
            isThisLocked = isFLocked;
          } else if (productId == 'user_ad_search_a') {
            isThisPurchased = isSearchAPurchased;
            isThisLocked = isSearchALocked;
          } else if (productId == 'user_ad_search_b') {
            isThisPurchased = isSearchBPurchased;
            isThisLocked = isSearchBLocked;
          } else if (productId == 'user_ad_search_c') {
            isThisPurchased = isSearchCPurchased;
            isThisLocked = isSearchCLocked;
          } else if (productId == 'user_ad_search_d') {
            isThisPurchased = isSearchDPurchased;
            isThisLocked = isSearchDLocked;
          } else if (productId == 'user_ad_search_e') {
            isThisPurchased = isSearchEPurchased;
            isThisLocked = isSearchELocked;
          } else if (productId == 'user_ad_search_f') {
            isThisPurchased = isSearchFPurchased;
            isThisLocked = isSearchFLocked;
          }

          // ✅ 비활성화 조건 (묶음별)
          final bool isDisabled =
              // 메인 광고 묶음: 다른 메인 광고가 활성화되어 있으면 비활성화
              (isMainAd &&
                      (isThisLocked ||
                          (hasActiveMainAd && !isThisPurchased))) ||
                  // 검색 광고 묶음: 다른 검색 광고가 활성화되어 있으면 비활성화
                  (isSearchAd &&
                      (isThisLocked ||
                          (hasActiveSearchAd && !isThisPurchased)));

          // 광고 등급별 색상 설정
          Color bgColor = Colors.white;
          Color accentColor = Colors.grey;
          LinearGradient? gradient;

          if (isDisabled) {
            bgColor = Colors.grey.shade200;
            accentColor = Colors.grey.shade400;
          } else if (productId == 'user_ad_A' || productId == 'user_ad_B') {
            // 탑 쇼케이스 - 골드 그라데이션
            gradient = LinearGradient(
              colors: [Colors.red.shade50, Colors.orange.shade50],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
            accentColor = Colors.red.shade600;
          } else if (productId == 'user_ad_C' || productId == 'user_ad_D') {
            // 쇼케이스 - 블루 그라데이션
            gradient = LinearGradient(
              colors: [Colors.blue.shade50, Colors.cyan.shade50],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
            accentColor = Colors.blue.shade600;
          } else if (productId == 'user_ad_E' || productId == 'user_ad_F') {
            // 라이트 쇼케이스 - 그린 그라데이션
            gradient = LinearGradient(
              colors: [Colors.green.shade50, Colors.lime.shade50],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
            accentColor = Colors.green.shade600;
          } else if (productId == 'user_ad_search_a' ||
              productId == 'user_ad_search_b') {
            // 검색 프리미어 - 퍼플 그라데이션
            gradient = LinearGradient(
              colors: [Colors.purple.shade50, Colors.deepPurple.shade50],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
            accentColor = Colors.purple.shade700;
          } else if (productId == 'user_ad_search_c' ||
              productId == 'user_ad_search_d') {
            // 검색 부스터 - 인디고 그라데이션
            gradient = LinearGradient(
              colors: [Colors.indigo.shade50, Colors.blue.shade50],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
            accentColor = Colors.indigo.shade600;
          } else {
            // 검색 추천 - 틸 그라데이션
            gradient = LinearGradient(
              colors: [Colors.teal.shade50, Colors.cyan.shade50],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
            accentColor = Colors.teal.shade600;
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
                          color: accentColor.withOpacity(0.15),
                          spreadRadius: 1,
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                border: Border.all(
                  color: isDisabled
                      ? Colors.grey.shade300
                      : accentColor.withOpacity(0.3),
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
                                : accentColor.withOpacity(0.15),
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
                            item['name'] ?? '',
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
                                : accentColor.withOpacity(0.15),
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
                      item['desc'] ?? '',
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
                                ? '다른 유저가 점유 중'
                                : (isMainAd && hasActiveMainAd)
                                    ? '다른 쇼케이스 광고 사용 중'
                                    : (isSearchAd && hasActiveSearchAd)
                                        ? '다른 검색 광고 사용 중'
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
                            if (productId == 'user_ad_A')
                              lockedExpiresAt = _lockedAExpiresAt;
                            else if (productId == 'user_ad_B')
                              lockedExpiresAt = _lockedBExpiresAt;
                            else if (productId == 'user_ad_C')
                              lockedExpiresAt = _lockedCExpiresAt;
                            else if (productId == 'user_ad_D')
                              lockedExpiresAt = _lockedDExpiresAt;
                            else if (productId == 'user_ad_E')
                              lockedExpiresAt = _lockedEExpiresAt;
                            else if (productId == 'user_ad_F')
                              lockedExpiresAt = _lockedFExpiresAt;
                            else if (productId == 'user_ad_search_a')
                              lockedExpiresAt = _lockedSearchAExpiresAt;
                            else if (productId == 'user_ad_search_b')
                              lockedExpiresAt = _lockedSearchBExpiresAt;
                            else if (productId == 'user_ad_search_c')
                              lockedExpiresAt = _lockedSearchCExpiresAt;
                            else if (productId == 'user_ad_search_d')
                              lockedExpiresAt = _lockedSearchDExpiresAt;
                            else if (productId == 'user_ad_search_e')
                              lockedExpiresAt = _lockedSearchEExpiresAt;
                            else if (productId == 'user_ad_search_f')
                              lockedExpiresAt = _lockedSearchFExpiresAt;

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
