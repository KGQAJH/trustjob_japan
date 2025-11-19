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
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart';
import 'package:flutter_svg/flutter_svg.dart'; // flutter_svg 패키지 import
import 'package:trustjob/components/bottom_nv.dart';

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

class _SubscriptionPageState extends State<SubscriptionPageUser> {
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

  // 🔒 이미 다른 기업이 사용 중인지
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

  int userCoin = 0; // 보유 씨앗 (서버에서 가져옴)
  final userId = "123"; // 예제 user_id

  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  // 🔐 중복 클릭 방지: 현재 처리 중인 상품 ID
  String? _processingItemId;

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
      'name': '🔥 탑 쇼케이스A(1일)',
      'icon': Icons.star,
      'desc':
          '"오늘의 주인공, 바로 나!"\n\n🔹 메인 최상단 1번 슬롯\n🔹 급한 취업! 빠른 매칭!\n🔹 즉시 기업 시선 확보\n🔹 최고 노출 효과',
      'cost': 700,
      'product_id': 'user_ad_A',
    },
    {
      'name': '🔥 탑 쇼케이스B(1일)',
      'icon': Icons.star,
      'desc':
          '"오늘의 주인공, 바로 나!"\n\n🔹 메인 최상단 2번 슬롯\n🔹 급한 취업! 빠른 매칭!\n🔹 즉시 기업 시선 확보\n🔹 최고 노출 효과',
      'cost': 700,
      'product_id': 'user_ad_B',
    },
    {
      'name': '⭐ 쇼케이스C(1일)',
      'icon': Icons.star,
      'desc':
          '"기회는 준비된 사람에게 옵니다"\n\n🔹 메인 중간 3번 슬롯\n🔹 안정적인 노출 효과\n🔹 경쟁률 대비 효율적\n🔹 부담 없는 가격',
      'cost': 400,
      'product_id': 'user_ad_C',
    },
    {
      'name': '⭐ 쇼케이스D(1일)',
      'icon': Icons.star,
      'desc':
          '"기회는 준비된 사람에게 옵니다"\n\n🔹 메인 중간 4번 슬롯\n🔹 안정적인 노출 효과\n🔹 경쟁률 대비 효율적\n🔹 부담 없는 가격',
      'cost': 400,
      'product_id': 'user_ad_D',
    },
    {
      'name': '🌱 라이트 쇼케이스E(1일)',
      'icon': Icons.star,
      'desc':
          '"한 번쯤 나도 주목받아볼까?"\n\n🔹 메인 하단 5번 슬롯\n🔹 입문자 추천 상품\n🔹 가벼운 시작 가능\n🔹 최소 비용 광고',
      'cost': 200,
      'product_id': 'user_ad_E',
    },
    {
      'name': '🌱 라이트 쇼케이스F(1일)',
      'icon': Icons.star,
      'desc':
          '"한 번쯤 나도 주목받아볼까?"\n\n🔹 메인 하단 6번 슬롯\n🔹 입문자 추천 상품\n🔹 가벼운 시작 가능\n🔹 최소 비용 광고',
      'cost': 200,
      'product_id': 'user_ad_F',
    },
    {
      'name': '🥇검색 프리미어A(1일)',
      'icon': Icons.search,
      'desc':
          '"검색 최상단의 주인공 자리"\n\n🔹 검색 페이지 최상단 1번 슬롯\n🔹 기업이 가장 먼저 보는 프로필\n🔹 당일 지원/연락률 극대화\n🔹 프리미엄 검색 광고',
      'cost': 350,
      'product_id': 'user_ad_search_a',
    },
    {
      'name': '🥇검색 프리미어B(1일)',
      'icon': Icons.search,
      'desc':
          '"검색 최상단의 주인공 자리"\n\n🔹 검색 페이지 최상단 2번 슬롯\n🔹 기업이 가장 먼저 보는 프로필\n🔹 당일 지원/연락률 극대화\n🔹 프리미엄 검색 광고',
      'cost': 350,
      'product_id': 'user_ad_search_b',
    },
    {
      'name': '🎯 검색 부스터C(1일)',
      'icon': Icons.search,
      'desc':
          '"경쟁자보다 앞서서 노출!"\n\n🔹 검색 페이지 중간 3번 슬롯\n🔹 안정적 노출 확보\n🔹 클릭률 우수\n🔹 가격 대비 효율 최고',
      'cost': 200,
      'product_id': 'user_ad_search_c',
    },
    {
      'name': '🎯 검색 부스터D(1일)',
      'icon': Icons.search,
      'desc':
          '"경쟁자보다 앞서서 노출!"\n\n🔹 검색 페이지 중간 4번 슬롯\n🔹 안정적 노출 확보\n🔹 클릭률 우수\n🔹 가격 대비 효율 최고',
      'cost': 200,
      'product_id': 'user_ad_search_d',
    },
    {
      'name': '🔍 검색 추천E(1일)',
      'icon': Icons.search,
      'desc':
          '"발견 확률을 자연스럽게 올린다"\n\n🔹 검색 페이지 하단 5번 슬롯\n🔹 합리적인 가격\n🔹 기본 노출 보장\n🔹 가벼운 시작 가능',
      'cost': 100,
      'product_id': 'user_ad_search_e',
    },
    {
      'name': '🔍 검색 추천F(1일)',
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

  // ────────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    debugPrint('[00] initState 호출');
    userCoin = widget.initialCoin ?? 0;
    _loadPurchaseStatus();
    _initPage();
    _checkGlobalLocks(); // ← 다른 기업 사용 여부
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

  Future<void> _initPage() async {
    await _loadUserId(); // 반드시 먼저 userId 가져오기
    await _fetchUserCoin(); // 그 다음 → corpId가 있으니 씨앗 불러오기
    _prepareIAP(); // 인앱결제 준비는 userId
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
    if (_userId == null || _userId!.isEmpty) return;

    try {
      final url = Uri.parse(
          'https://api.itlab.io.kr/purchase/user/total_balance?user_id=$_userId');
      final res = await http.get(url);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          userCoin = int.tryParse(data['balance'].toString()) ??
              0; // ← 여기서 문자열을 int로 변환
        });
      } else {
        debugPrint("보유 씨앗 가져오기 실패 ${res.statusCode}");
      }
    } catch (e) {
      debugPrint("보유 씨앗 가져오기 오류 $e");
    }
  }

  // ───────── 다른 기업이 활성화한 광고 존재 여부 ─────────
  Future<void> _checkGlobalLocks() async {
    Future<bool> _exists(String type) async {
      final url =
          Uri.parse('https://api.itlab.io.kr/ads_user/active?ad_type=$type');
      final res = await http.get(url);
      if (res.statusCode != 200) return false;
      final data = jsonDecode(res.body);
      final list = (data['data'] ?? []) as List;
      return list.isNotEmpty;
    }

    final results = await Future.wait([
      _exists('A'),
      _exists('B'),
      _exists('C'),
      _exists('D'),
      _exists('E'),
      _exists('F'),
      _exists('SEARCH_A'),
      _exists('SEARCH_B'),
      _exists('SEARCH_C'),
      _exists('SEARCH_D'),
      _exists('SEARCH_E'),
      _exists('SEARCH_F'),
    ]);
    if (!mounted) return;
    setState(() {
      isALocked = results[0];
      isBLocked = results[1];
      isCLocked = results[2];
      isDLocked = results[3];
      isELocked = results[4];
      isFLocked = results[5];
      isSearchALocked = results[6];
      isSearchBLocked = results[7];
      isSearchCLocked = results[8];
      isSearchDLocked = results[9];
      isSearchELocked = results[10];
      isSearchFLocked = results[11];
    });
  }

  /// 상품 구매 처리 (씨앗 차감)
  Future<void> _buyItem(Map<String, dynamic> item) async {
    // 🔒 중복 클릭 방지: 이미 다른 구매가 진행 중이면 무시
    if (_processingItemId != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('처리 중입니다. 잠시만 기다려주세요...')),
        );
      }
      return;
    }

    final String productId = item['product_id'];

    // ✅ 중복 구매 방지: 이미 구매했거나 잠긴 광고인지 확인
    final bool isAlreadyPurchasedOrLocked =
        (productId == 'user_ad_A' && (isAPurchased || isALocked)) ||
            (productId == 'user_ad_B' && (isBPurchased || isBLocked)) ||
            (productId == 'user_ad_C' && (isCPurchased || isCLocked)) ||
            (productId == 'user_ad_D' && (isDPurchased || isDLocked)) ||
            (productId == 'user_ad_E' && (isEPurchased || isELocked)) ||
            (productId == 'user_ad_F' && (isFPurchased || isFLocked)) ||
            (productId == 'user_ad_search_a' &&
                (isSearchAPurchased || isSearchALocked)) ||
            (productId == 'user_ad_search_b' &&
                (isSearchBPurchased || isSearchBLocked)) ||
            (productId == 'user_ad_search_c' &&
                (isSearchCPurchased || isSearchCLocked)) ||
            (productId == 'user_ad_search_d' &&
                (isSearchDPurchased || isSearchDLocked)) ||
            (productId == 'user_ad_search_e' &&
                (isSearchEPurchased || isSearchELocked)) ||
            (productId == 'user_ad_search_f' &&
                (isSearchFPurchased || isSearchFLocked));

    if (isAlreadyPurchasedOrLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('이미 구매했거나 다른 유저가 사용 중인 광고입니다.')));
      return;
    }

    final cost = item['cost'] as int;
    if (userCoin < cost) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('씨앗이 부족합니다.')));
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
        Uri.parse('https://api.itlab.io.kr/purchase/user/use'),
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
                Uri.parse('https://api.itlab.io.kr/ads_user/activate'),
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

        // 4️⃣ A광고 구매 후처리
        if (item['product_id'] == 'user_ad_A') {
          await _handleAdPurchase(userId);
        }

        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('${item['name']} 구매 완료')));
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorMessage)));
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

    await _loadProducts();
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
    final param = PurchaseParam(productDetails: pd);
    _iap.buyConsumable(purchaseParam: param, autoConsume: false);
    debugPrint('💰 [BUY] buyConsumable 호출 완료');
  }

  // ───────────────────────── 구매 콜백 ─────────────────────────────────────────
  Future<void> _onPurchaseUpdated(List<PurchaseDetails> details) async {
    for (final p in details) {
      if (p.status != PurchaseStatus.purchased) continue;

      // 서버 기록
      await _sendPurchaseToServer(widget.userId, p);

      // 최신 씨앗 잔액 반영
      await _fetchUserCoin();

      // 플랫폼별 소비 처리
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
      if (Platform.isAndroid && p is GooglePlayPurchaseDetails) {
        final androidAdd =
            _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
        await androidAdd.consumePurchase(p);
      }

      if (mounted) {
        final productName = productNameMap[p.productID] ?? p.productID;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$productName 구매 완료')),
        );
      }
    }
  }

  // ───────────────────────────────────────────── A광고 후처리 ───────────────
  Future<void> _handleAdPurchase(String userId) async {
    try {
      // ① 서버에 A광고 활성화 요청
      await http.post(
        Uri.parse('https://api.itlab.io.kr/ads_user/activate'),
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
    final orderId =
        p.purchaseID ?? p.transactionDate ?? DateTime.now().toIso8601String();
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final isUser = userId != null && userId.isNotEmpty;

    // 상품별 지급 씨앗 수량 (productCoinMap은 클래스 상단에 이미 존재)
    final coinAmount = productCoinMap[p.productID] ?? 1;

    final body = {
      if (isUser) 'user_id': userId else 'user_id': uid,
      'product_id': p.productID,
      'order_id': orderId,
      'receipt': p.verificationData.serverVerificationData,
      'quantity': coinAmount,
    };

    final url = isUser
        ? 'https://api.itlab.io.kr/purchase/corp'
        : 'https://api.itlab.io.kr/purchase/user';

    try {
      await http.post(Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body));
    } catch (e) {
      debugPrint('서버 전송 실패: $e');
    }
  }

  // ───────────────────────── 서버 POST ────────────────────────────────────────
  Future<void> _sendPurchase(String uid, PurchaseDetails p) async {
    final orderId =
        p.purchaseID ?? p.transactionDate ?? DateTime.now().toIso8601String();
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    final isUser = userId != null && userId.isNotEmpty;

    // 🔥 상품 ID → 씨앗 수량 가져오기
    final coinAmount = productCoinMap[p.productID] ?? 1;

    final body = {
      if (isUser) 'user_id': userId else 'user_id': uid,
      'product_id': p.productID,
      'order_id': orderId,
      'receipt': p.verificationData.serverVerificationData,
      'quantity': coinAmount, // 씨앗 수량 적용
    };

    final url = isUser
        ? 'https://api.itlab.io.kr/purchase/corp'
        : 'https://api.itlab.io.kr/purchase/user';

    debugPrint('[11] 서버 전송 시작 → $body');
    try {
      final res = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      debugPrint('[11-OK] 응답 ${res.statusCode} ${res.body}');
    } catch (e) {
      debugPrint('[11-E] 서버 전송 실패 → $e');
    }
  }

  Future<bool> checkAPurchased(String userId) async {
    final response = await http.get(Uri.parse(
        'https://api.itlab.io.kr/purchase/user/check_purchase?user_id=$userId&usage_type=A광고'));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['purchased'] == true;
    } else {
      throw Exception("A상품 구매 여부 확인 실패");
    }
  }

  Future<bool> checkBPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        'https://api.itlab.io.kr/purchase/user/check_purchase?user_id=$userId&usage_type=B광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkCPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        'https://api.itlab.io.kr/purchase/user/check_purchase?user_id=$userId&usage_type=C광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkDPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        'https://api.itlab.io.kr/purchase/user/check_purchase?user_id=$userId&usage_type=D광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkEPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        'https://api.itlab.io.kr/purchase/user/check_purchase?user_id=$userId&usage_type=E광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkFPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        'https://api.itlab.io.kr/purchase/user/check_purchase?user_id=$userId&usage_type=F광고'));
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
        'https://api.itlab.io.kr/purchase/user/check_purchase?user_id=$userId&usage_type=$usageType'));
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
    final double navHeight =
        dynamicTopPadding + 40.h; // dynamicTopPadding + title area

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: 'MY',
        currentUserType: widget.currentUserType,
      ),
      body: Stack(
        children: [
          // 스크롤 컨텐츠
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        _buildCoinStatus(),
                        const Divider(height: 40, thickness: 2),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            '씨앗 상품',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black),
                          ),
                        ),
                        const SizedBox(height: 4),
                        _buildGridCoinButtons(coinProducts),
                        const Divider(height: 40, thickness: 2),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            '씨앗으로 구매 가능한 상품',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black),
                          ),
                        ),
                        _buildItemGridButtons(purchasableItems, _buyItem),
                        const SizedBox(height: 30),
                      ],
                    ),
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
                  height: 50,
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
            child: TopNavigationBarNomalForm(
              title: "씨앗 결제",
              onBack: () => Navigator.pop(context),
            ),
          ),
        ],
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

          // 현재 활성화된 광고가 있는지 확인
          final hasActiveMainAd = isAPurchased ||
              isBPurchased ||
              isCPurchased ||
              isDPurchased ||
              isEPurchased ||
              isFPurchased;
          final hasActiveSearchAd = isSearchAPurchased ||
              isSearchBPurchased ||
              isSearchCPurchased ||
              isSearchDPurchased ||
              isSearchEPurchased ||
              isSearchFPurchased;

          // 광고 타입 구분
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

          // 비활성화 조건
          final bool isDisabled =
              // 일반 광고: 다른 일반 광고가 활성화되어 있으면 비활성화
              (isMainAd &&
                      (isThisLocked ||
                          (hasActiveMainAd && !isThisPurchased))) ||
                  // 검색 광고: 다른 검색 광고가 활성화되어 있으면 비활성화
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
                    // 구매 불가 메시지
                    if (isDisabled) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isThisPurchased
                              ? Colors.green.shade400
                              : Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          isThisPurchased
                              ? '✓ 구매 완료 - 활성화 중'
                              : isThisLocked
                                  ? '다른 유저가 점유 중'
                                  : isMainAd && hasActiveMainAd
                                      ? '다른 광고 사용 중 (1개만 가능)'
                                      : isSearchAd && hasActiveSearchAd
                                          ? '다른 검색 광고 사용 중 (1개만 가능)'
                                          : '구매 불가',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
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
