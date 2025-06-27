import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart';

// ───────────────────────────────────────────────────────────────────────────────
class SubscriptionPageUser extends StatefulWidget {
  final String userId;
  final String corpId;
  final String currentUserType;

  const SubscriptionPageUser({
    super.key,
    required this.userId,
    required this.corpId,
    required this.currentUserType,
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

  // 🔒 이미 다른 기업이 사용 중인지
  bool isALocked = false;
  bool isBLocked = false;
  bool isCLocked = false;
  bool isDLocked = false;
  bool isELocked = false;
  bool isFLocked = false;

  int userCoin = 0; // 보유 코인 (서버에서 가져옴)
  final userId = "123"; // 예제 user_id

  final coinProducts = [
    {'name': '2000코인', 'productId': 'coin_2000'},
    {'name': '4000코인', 'productId': 'coin_4000'},
    {'name': '6000코인', 'productId': 'coin_6000'},
    {'name': '10000코인', 'productId': 'coin_10000'},
    {'name': '30000코인', 'productId': 'coin_30000'},
    {'name': '60000코인', 'productId': 'coin_60000'},
  ];
  final purchasableItems = [
    {
      'name': 'A광고',
      'icon': Icons.star,
      'desc': '개인 광고 등록하기',
      'cost': 200,
      'product_id': 'user_ad_A',
    },
    {
      'name': 'B광고',
      'icon': Icons.star,
      'desc': '기업 광고 등록하기2',
      'cost': 200,
      'product_id': 'user_ad_B',
    },
    {
      'name': 'C광고',
      'icon': Icons.star,
      'desc': '기업 광고 등록하기3',
      'cost': 150,
      'product_id': 'user_ad_C',
    },
    {
      'name': 'D광고',
      'icon': Icons.star,
      'desc': '기업 광고 등록하기3',
      'cost': 150,
      'product_id': 'user_ad_D',
    },
    {
      'name': 'E광고',
      'icon': Icons.star,
      'desc': '기업 광고 등록하기3',
      'cost': 150,
      'product_id': 'user_ad_E',
    },
    {
      'name': 'F광고',
      'icon': Icons.star,
      'desc': '기업 광고 등록하기3',
      'cost': 150,
      'product_id': 'user_ad_F',
    },
  ];

  final Map<String, int> productCoinMap = {
    'coin_2000': 2000,
    'coin_4000': 4000,
    'coin_6000': 6000,
    'coin_10000': 10000,
    'coin_20000': 20000,
    'coin_30000': 30000,
    'coin_60000': 60000,
  };

  // ────────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    debugPrint('[00] initState 호출');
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
      final resultB = await checkBPurchased(userId); // ★ 추가
      final resultC = await checkCPurchased(userId); // ★ 추가
      final resultD = await checkDPurchased(userId); // ★ 추가
      final resultE = await checkEPurchased(userId); // ★ 추가
      final resultF = await checkFPurchased(userId); // ★ 추가
      setState(() {
        isAPurchased = resultA;
        isBPurchased = resultB; // ★ 추가
        isCPurchased = resultC; // ★ 추가
        isDPurchased = resultD; // ★ 추가
        isEPurchased = resultE; // ★ 추가
        isFPurchased = resultF; // ★ 추가
      });
    } catch (e) {
      print("❌ 광고 구매 여부 로딩 실패: $e");
    }
  }

  Future<void> _initPage() async {
    await _loadUserId(); // 반드시 먼저 userId 가져오기
    await _fetchUserCoin(); // 그 다음 → corpId가 있으니 코인 불러오기
    _prepareIAP(); // 인앱결제 준비는 userId
  }

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('userId');
    debugPrint("✅ userId 불러옴: $_userId");
  }

  /// 서버에서 보유 코인 가져오기
  Future<void> _fetchUserCoin() async {
    if (_userId == null) return; // 회사 ID 없으면 실행 안함

    try {
      final url = Uri.parse(
          'http://43.203.226.194:3000/purchase/user/total_balance?user_id=$_userId');
      final res = await http.get(url);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          userCoin = int.tryParse(data['balance'].toString()) ??
              0; // ← 여기서 문자열을 int로 변환
        });
      } else {
        debugPrint("보유 코인 가져오기 실패 ${res.statusCode}");
      }
    } catch (e) {
      debugPrint("보유 코인 가져오기 오류 $e");
    }
  }

  // ───────── 다른 기업이 활성화한 광고 존재 여부 ─────────
  Future<void> _checkGlobalLocks() async {
    Future<bool> _exists(String type) async {
      final url =
          Uri.parse('http://43.203.226.194:3000/ads_user/active?ad_type=$type');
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
    ]);
    if (!mounted) return;
    setState(() {
      isALocked = results[0];
      isBLocked = results[1];
      isCLocked = results[2];
      isDLocked = results[3];
      isELocked = results[4];
      isFLocked = results[5];
    });
  }

  /// 상품 구매 처리 (코인 차감)
  Future<void> _buyItem(Map<String, dynamic> item) async {
    final cost = item['cost'] as int;
    if (userCoin < cost) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('코인이 부족합니다.')));
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) return;

    final orderId = DateTime.now().millisecondsSinceEpoch.toString();
    /* ad_type·usage_type 매핑 ------------------------------ */
    const adMap = {
      'user_ad_A': 'A',
      'user_ad_B': 'B',
      'user_ad_C': 'C',
      'user_ad_D': 'D',
      'user_ad_E': 'E',
      'user_ad_F': 'F',
    };
    final String adType = adMap[item['product_id']] ?? '';

    final body = {
      'user_id': userId,
      'product_id': item['product_id'],
      'use_quantity': cost,
      'usage_type': '$adType광고', // A광고 ~ F광고
      'order_id': orderId,
      'receipt': 'manual-$orderId',
    };

    try {
      final res = await http.post(
        Uri.parse('http://43.203.226.194:3000/purchase/user/use'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        // 광고 활성화 요청 (A/B 둘 다)
        await http.post(
          Uri.parse('http://43.203.226.194:3000/ads_user/activate'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'user_id': userId,
            'ad_type': adType, // ★ A~F 자동 지정
          }),
        );

        setState(() {
          userCoin -= cost;
          if (item['product_id'] == 'user_ad_A') isAPurchased = true;
          if (item['product_id'] == 'user_ad_B') isBPurchased = true; // ★
          if (item['product_id'] == 'user_ad_C') isCPurchased = true; // ★
          if (item['product_id'] == 'user_ad_D') isDPurchased = true; // ★
          if (item['product_id'] == 'user_ad_E') isEPurchased = true; // ★
          if (item['product_id'] == 'user_ad_F') isFPurchased = true; // ★
        });

        // 2️⃣ 서버 기준 최신 잔액 동기화
        await _fetchUserCoin();

        // 3️⃣ A광고 구매 후처리
        if (item['product_id'] == 'user_ad_A') {
          await _handleAdPurchase(userId);
        }

        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${item['name']} 구매 완료')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('구매 실패: ${data['message']}')),
        );
      }
    } catch (e) {
      debugPrint('서버 요청 실패: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('서버 요청 실패')));
    }
  }

  @override
  void dispose() {
    debugPrint('[99] dispose – purchaseStream 구독 해제');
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
    debugPrint('[05] _loadProducts 호출');

    final ids = {'coin_2000'};
    final response = await _iap.queryProductDetails(ids);

    debugPrint('[06] queryProductDetails 결과'
        ' found=${response.productDetails.map((e) => e.id).toList()}'
        ' notFound=${response.notFoundIDs.toList()}');

    setState(() {
      _products = response.productDetails;
      _loading = false;
    });
  }

  void _buy(ProductDetails pd) {
    debugPrint('[07] _buy → ${pd.id}');
    final param = PurchaseParam(productDetails: pd);
    _iap.buyConsumable(purchaseParam: param, autoConsume: false);
  }

  // ───────────────────────── 구매 콜백 ─────────────────────────────────────────
  Future<void> _onPurchaseUpdated(List<PurchaseDetails> details) async {
    for (final p in details) {
      if (p.status != PurchaseStatus.purchased) continue;

      // 서버 기록
      await _sendPurchaseToServer(widget.userId, p);

      // 최신 코인 잔액 반영
      await _fetchUserCoin();

      // 플랫폼별 소비 처리
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
      if (Platform.isAndroid && p is GooglePlayPurchaseDetails) {
        final androidAdd =
            _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
        await androidAdd.consumePurchase(p);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${p.productID} 구매 완료')),
        );
      }
    }
  }

  // ───────────────────────────────────────────── A광고 후처리 ───────────────
  Future<void> _handleAdPurchase(String userId) async {
    try {
      // ① 서버에 A광고 활성화 요청
      await http.post(
        Uri.parse('http://43.203.226.194:3000/ads_user/activate'),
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

    // 상품별 지급 코인 수량 (productCoinMap은 클래스 상단에 이미 존재)
    final coinAmount = productCoinMap[p.productID] ?? 1;

    final body = {
      if (isUser) 'user_id': userId else 'user_id': uid,
      'product_id': p.productID,
      'order_id': orderId,
      'receipt': p.verificationData.serverVerificationData,
      'quantity': coinAmount,
    };

    final url = isUser
        ? 'http://43.203.226.194:3000/purchase/corp'
        : 'http://43.203.226.194:3000/purchase/user';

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

    // 🔥 상품 ID → 코인 수량 가져오기
    final coinAmount = productCoinMap[p.productID] ?? 1;

    final body = {
      if (isUser) 'user_id': userId else 'user_id': uid,
      'product_id': p.productID,
      'order_id': orderId,
      'receipt': p.verificationData.serverVerificationData,
      'quantity': coinAmount, // 코인 수량 적용
    };

    final url = isUser
        ? 'http://43.203.226.194:3000/purchase/corp'
        : 'http://43.203.226.194:3000/purchase/user';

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
        'http://43.203.226.194:3000/purchase/user/check_purchase?user_id=$userId&usage_type=A광고'));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['purchased'] == true;
    } else {
      throw Exception("A상품 구매 여부 확인 실패");
    }
  }

  Future<bool> checkBPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        'http://43.203.226.194:3000/purchase/user/check_purchase?user_id=$userId&usage_type=B광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkCPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        'http://43.203.226.194:3000/purchase/user/check_purchase?user_id=$userId&usage_type=C광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkDPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        'http://43.203.226.194:3000/purchase/user/check_purchase?user_id=$userId&usage_type=D광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkEPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        'http://43.203.226.194:3000/purchase/user/check_purchase?user_id=$userId&usage_type=E광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  Future<bool> checkFPurchased(String userId) async {
    final res = await http.get(Uri.parse(
        'http://43.203.226.194:3000/purchase/user/check_purchase?user_id=$userId&usage_type=F광고'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['purchased'] == true;
    }
    return false;
  }

  // ───────────────────────── UI ───────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // 🔥 네비게이션바를 AppBar → Custom Bar로 교체
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "코인 결제"),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _buildCoinStatus(),
                  const SizedBox(height: 20),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '코인 상품',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  _buildGridCoinButtons(coinProducts),
                  const Divider(height: 40, thickness: 2),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '코인으로 구매 가능한 상품',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
    );
  }

  Widget _buildGridCoinButtons(List<Map<String, String>> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.5,
        children: items.map((item) {
          final matched = _products.where((p) => p.id == item['productId']);
          final pd = matched.isNotEmpty ? matched.first : null;

          return ElevatedButton(
            onPressed: pd != null ? () => _buy(pd!) : null, // 없으면 비활성화
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueGrey[50],
              foregroundColor: Colors.black,
            ),
            child: Text(item['name'] ?? ''),
          );
        }).toList(),
      ),
    );
  }

  /// 보유 코인 표시
  Widget _buildCoinStatus() {
    return Center(
      child: Column(
        children: [
          const Text(
            "보유 코인",
            style: TextStyle(fontSize: 16),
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

  /// 코인 구매 버튼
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

  /// 상품 구매 버튼 + 아이콘 + 설명 + 가격
  Widget _buildItemGridButtons(
      List<Map<String, dynamic>> items, Function(Map<String, dynamic>) onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.9,
        children: items
            .map(
              (item) => ElevatedButton(
                onPressed: (
                        // A광고 (이미 구매 or 다른 기업이 사용 중)
                        (item['product_id'] == 'user_ad_A' &&
                                (isAPurchased || isALocked)) ||
                            // B광고
                            (item['product_id'] == 'user_ad_B' &&
                                (isBPurchased || isBLocked)) ||
                            // C광고
                            (item['product_id'] == 'user_ad_C' &&
                                (isCPurchased || isCLocked)) ||
                            // D광고
                            (item['product_id'] == 'user_ad_D' &&
                                (isDPurchased || isDLocked)) ||
                            // E광고
                            (item['product_id'] == 'user_ad_E' &&
                                (isEPurchased || isELocked)) ||
                            // F광고
                            (item['product_id'] == 'user_ad_F' &&
                                (isFPurchased || isFLocked)))
                    ? null // 🔒 비활성화
                    : () => _buyItem(item), // ✅ 구매 가능
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal[50],
                  foregroundColor: Colors.black,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item['icon'], size: 32),
                    const SizedBox(height: 8),
                    Text(item['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(item['desc'],
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 8),
                    Text("${item['cost']} 코인",
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

/// 상단 고정 바 위젯 정의
class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
