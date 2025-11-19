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
import 'package:trustjob/components/bottom_nv.dart';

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

class _SubscriptionPageState extends State<SubscriptionPage> {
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

  // 🔒 이미 다른 기업이 사용 중인지
  bool isALocked = false;
  bool isBLocked = false;
  bool isCLocked = false;
  bool isSearchALocked = false;
  bool isSearchBLocked = false;
  bool isSearchCLocked = false;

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
      'name': '검색 열기',
      'icon': Icons.lock_open,
      'desc':
          '"필요한 인재를 직접 찾아보세요"\n\n🔹 유저 검색 기능 활성화\n🔹 7일간 무제한 검색\n🔹 조건별 필터링 가능\n🔹 적극적 채용에 필수',
      'cost': 3500,
      'product_id': 'search_unlock',
    },
    {
      'name': '🚀 프론티어 광고(7일)',
      'icon': Icons.star,
      'desc':
          '"오늘의 첫 만남을 독점하세요"\n\n🔹 메인 첫 화면 최상단 노출\n🔹 자동 슬라이드로 높은 주목도 확보\n🔹 업종 무관, 지원자 유입 극대화\n🔹 최고의 프리미엄 광고',
      'cost': 7000,
      'product_id': 'corp_ad_A',
    },
    {
      'name': '🌟 프라임 광고(7일)',
      'icon': Icons.star,
      'desc':
          '“눈에 띄는 자리가 곧 기회입니다”\n\n🔹 메인 슬라이드 2번째 위치\n🔹 적정 노출 + 안정적인 지원 흐름\n🔹 예산 대비 가장 효율적\n🔹 노출 순위 고정 보장',
      'cost': 4000,
      'product_id': 'corp_ad_B',
    },
    {
      'name': '🔹 베이직 광고(7일)',
      'icon': Icons.star,
      'desc':
          '“가장 합리적인 메인 노출”\n\n🔹 슬라이드 3번째 위치\n🔹 가성비 최고의 광고 상품\n🔹 구직자 경험 고려된 노출 주기',
      'cost': 2000,
      'product_id': 'corp_ad_C',
    },
    {
      'name': '🔥 핫스팟 광고(7일)',
      'icon': Icons.search,
      'desc':
          '"바로 이 업종의 핵심 인재와 연결"\n\n🔹 검색 페이지 최상단 노출\n🔹 업종별 타겟팅 최적화\n🔹 메인 대비 50% 특가\n🔹 지원 직결 유입 극대화',
      'cost': 3500,
      'product_id': 'corp_ad_search_a',
    },
    {
      'name': '💡 노멀 스팟 광고(7일)',
      'icon': Icons.search,
      'desc':
          '"필요한 사람에게 정확히 도달하세요"\n\n🔹 검색 페이지 2번째 노출\n🔹 안정적인 지원자 유입\n🔹 메인 대비 50% 특가\n🔹 효율형 광고의 정석',
      'cost': 2000,
      'product_id': 'corp_ad_search_b',
    },
    {
      'name': '🌱 라이트 스팟 광고(7일)',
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
    _scrollController.addListener(_handleScroll);
    debugPrint('[00] initState 호출');
    userCoin = widget.initialCoin ?? 0;
    _loadPurchaseStatus();
    _initPage();
    _checkGlobalLocks(); // ← 다른 기업 사용 여부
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
      setState(() {
        isAPurchased = resultA;
        isBPurchased = resultB;
        isCPurchased = resultC;
        isSearchPurchased = resultSearch;
        isSearchAPurchased = resultSearchA;
        isSearchBPurchased = resultSearchB;
        isSearchCPurchased = resultSearchC;
      });
    } catch (e) {
      print("❌ 광고 구매 여부 로딩 실패: $e");
    }
  }

  Future<bool> checkSearchPurchased(String corpId) async {
    final res = await http.get(Uri.parse(
      'https://api.itlab.io.kr/purchase/corp/check_purchase?corp_id=$corpId&usage_type=검색 열기',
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
      'https://api.itlab.io.kr/purchase/corp/check_purchase?corp_id=$corpId&usage_type=$usageType',
    ));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<void> _initPage() async {
    await _loadCorpId(); // 반드시 먼저 corpId 가져오기
    await _fetchUserCoin(); // 그 다음 → corpId가 있으니 씨앗 불러오기

    _prepareIAP(); // 인앱결제 준비는 마지막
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
          'https://api.itlab.io.kr/purchase/corp/total_balance?corp_id=$_corpId');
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
      final url = Uri.parse('https://api.itlab.io.kr/ads/active?ad_type=$type');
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
      _exists('SEARCH_A'),
      _exists('SEARCH_B'),
      _exists('SEARCH_C'),
    ]);
    if (!mounted) return;
    setState(() {
      isALocked = results[0];
      isBLocked = results[1];
      isCLocked = results[2];
      isSearchALocked = results[3];
      isSearchBLocked = results[4];
      isSearchCLocked = results[5];
    });
  }

  /// 상품 구매 처리 (씨앗 차감)
  Future<void> _buyItem(Map<String, dynamic> item) async {
    final String productId = item['product_id'];

    // 🔐 중복 클릭 방지: 이미 처리 중이면 무시
    if (_processingItemId != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('처리 중입니다. 잠시만 기다려주세요...')),
      );
      return;
    }

    // ✅ 중복 구매 방지: 이미 구매했거나 잠긴 광고인지 확인
    final bool isAlreadyPurchasedOrLocked =
        (productId == 'search_unlock' && isSearchPurchased) ||
            (productId == 'corp_ad_A' && (isAPurchased || isALocked)) ||
            (productId == 'corp_ad_B' && (isBPurchased || isBLocked)) ||
            (productId == 'corp_ad_C' && (isCPurchased || isCLocked)) ||
            (productId == 'corp_ad_search_a' &&
                (isSearchAPurchased || isSearchALocked)) ||
            (productId == 'corp_ad_search_b' &&
                (isSearchBPurchased || isSearchBLocked)) ||
            (productId == 'corp_ad_search_c' &&
                (isSearchCPurchased || isSearchCLocked));

    if (isAlreadyPurchasedOrLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('이미 구매했거나 다른 기업이 사용 중인 광고입니다.')));
      return;
    }

    final cost = item['cost'] as int;
    if (userCoin < cost) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('씨앗이 부족합니다.')));
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null) return;

    // 🔐 처리 시작 - 중복 클릭 차단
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
        Uri.parse('https://api.itlab.io.kr/purchase/corp/use'),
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
              Uri.parse('https://api.itlab.io.kr/ads/activate'),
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

        setState(() {
          userCoin -= cost;
          if (item['product_id'] == 'corp_ad_A') isAPurchased = true;
          if (item['product_id'] == 'corp_ad_B') isBPurchased = true;
          if (item['product_id'] == 'corp_ad_C') isCPurchased = true;
          if (item['product_id'] == 'corp_ad_search_a')
            isSearchAPurchased = true;
          if (item['product_id'] == 'corp_ad_search_b')
            isSearchBPurchased = true;
          if (item['product_id'] == 'corp_ad_search_c')
            isSearchCPurchased = true;
        });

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
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('${item['name']} 구매 완료')));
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

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message), duration: Duration(seconds: 3)),
          );
        }

        // 실패 시 즉시 상태 갱신하여 UI 동기화
        await _checkGlobalLocks();
        await _loadPurchaseStatus();
      }
    } on Exception catch (e) {
      debugPrint('네트워크 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().contains('시간이 초과')
                ? '네트워크가 불안정합니다. 다시 시도해주세요.'
                : '네트워크 연결을 확인해주세요.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      debugPrint('서버 요청 실패: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('서버 요청 실패. 잠시 후 다시 시도해주세요.'),
            duration: Duration(seconds: 3),
          ),
        );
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
    debugPrint('🎯 [IAP] _onPurchaseUpdated 호출됨, 구매 건수: ${details.length}');

    for (final p in details) {
      debugPrint('🎯 [IAP] 구매 상태: ${p.status}, 상품ID: ${p.productID}');

      if (p.status == PurchaseStatus.error) {
        debugPrint('❌ [IAP] 구매 실패: ${p.error?.message}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('구매 실패: ${p.error?.message}')),
          );
        }
        if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        continue;
      }

      if (p.status == PurchaseStatus.pending) {
        debugPrint('⏳ [IAP] 구매 대기 중...');
        continue;
      }

      if (p.status != PurchaseStatus.purchased) continue;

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

      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
      // ✅ 소모성 상품만 consume (예: coin 계열)
      if (Platform.isAndroid &&
          p is GooglePlayPurchaseDetails &&
          _isConsumable(p.productID)) {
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

  // ✅ 소모성 판별: 씨앗류만 소모 처리 (필요시 목록 확장)
  bool _isConsumable(String productId) {
    return productId.startsWith('coin_');
  }

  // ───────────────────────────────────────────── A광고 후처리 ───────────────
  Future<void> _handleAdPurchase(String corpId) async {
    try {
      // ① 서버에 A광고 활성화 요청
      await http.post(
        Uri.parse('https://api.itlab.io.kr/ads/activate'),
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
        ? 'https://api.itlab.io.kr/purchase/corp'
        : 'https://api.itlab.io.kr/purchase/user';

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

  // ───────────────────────── 서버 POST ────────────────────────────────────────
  Future<void> _sendPurchase(String uid, PurchaseDetails p) async {
    final orderId =
        p.purchaseID ?? p.transactionDate ?? DateTime.now().toIso8601String();
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    final isCorp = corpId != null && corpId.isNotEmpty;

    // 🔥 상품 ID → 씨앗 수량 가져오기
    final coinAmount = productCoinMap[p.productID] ?? 1;

    final body = {
      if (isCorp) 'corp_id': corpId else 'user_id': uid,
      'product_id': p.productID,
      'order_id': orderId,
      'receipt': p.verificationData.serverVerificationData,
      'quantity': coinAmount, // 씨앗 수량 적용
    };

    final url = isCorp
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

  Future<bool> checkAPurchased(String corpId) async {
    final response = await http.get(Uri.parse(
        'https://api.itlab.io.kr/purchase/corp/check_purchase?corp_id=$corpId&usage_type=A광고'));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['purchased'] == true;
    } else {
      throw Exception("A상품 구매 여부 확인 실패");
    }
  }

  Future<bool> checkBPurchased(String corpId) async {
    final res = await http.get(Uri.parse(
        'https://api.itlab.io.kr/purchase/corp/check_purchase?corp_id=$corpId&usage_type=B광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkCPurchased(String corpId) async {
    final res = await http.get(Uri.parse(
        'https://api.itlab.io.kr/purchase/corp/check_purchase?corp_id=$corpId&usage_type=C광고'));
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

          // 비활성화 조건
          final bool isDisabled = (productId == 'search_unlock' &&
                  isSearchPurchased) ||
              // 일반 광고: 다른 일반 광고가 활성화되어 있으면 비활성화
              (isMainAd &&
                  (isThisLocked || (hasActiveMainAd && !isThisPurchased))) ||
              // 검색 광고: 다른 검색 광고가 활성화되어 있으면 비활성화
              (isSearchAd &&
                  (isThisLocked || (hasActiveSearchAd && !isThisPurchased)));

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
                      item['desc'],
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
