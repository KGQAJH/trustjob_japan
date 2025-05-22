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
import 'package:trustjob/components/bottom_navigation_bar_corp.dart'; // ✅ 하단 바 추가

// ───────────────────────────────────────────────────────────────────────────────
class SubscriptionPage extends StatefulWidget {
  final String userId;
  const SubscriptionPage({Key? key, required this.userId}) : super(key: key);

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
      'name': 'A상품',
      'icon': Icons.star,
      'desc': '프리미엄 혜택',
      'cost': 300,
      'product_id': 'coin_2000',
    },
    {'name': 'B상품', 'icon': Icons.lock_open, 'desc': '잠긴 콘텐츠 열기', 'cost': 200},
    {'name': 'C상품', 'icon': Icons.coffee, 'desc': '커피 쿠폰', 'cost': 400},
    {
      'name': 'D상품',
      'icon': Icons.videogame_asset,
      'desc': '게임 아이템',
      'cost': 500
    },
    {'name': 'E상품', 'icon': Icons.local_offer, 'desc': '할인 쿠폰', 'cost': 600},
    {'name': 'F상품', 'icon': Icons.card_giftcard, 'desc': '선물하기', 'cost': 1000},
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
  }

  Future<void> _loadPurchaseStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null) return;

    try {
      final result = await checkAPurchased(corpId);
      setState(() {
        isAPurchased = result;
      });
    } catch (e) {
      print("❌ A상품 구매 여부 로딩 실패: $e");
    }
  }

  Future<void> _initPage() async {
    await _loadCorpId(); // 반드시 먼저 corpId 가져오기
    await _fetchUserCoin(); // 그 다음 → corpId가 있으니 코인 불러오기
    _prepareIAP(); // 인앱결제 준비는 마지막
  }

  Future<void> _loadCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    _corpId = prefs.getString('corpId');
    debugPrint("✅ corpId 불러옴: $_corpId");
  }

  /// 서버에서 보유 코인 가져오기
  Future<void> _fetchUserCoin() async {
    if (_corpId == null) return; // 회사 ID 없으면 실행 안함

    try {
      final url = Uri.parse(
          'http://43.203.226.194:3000/purchase/corp/total_balance?corp_id=$_corpId');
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

  /// 상품 구매 처리 (코인 차감)
  Future<void> _buyItem(Map<String, dynamic> item) async {
    final cost = item['cost'] as int;

    if (userCoin < cost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("코인이 부족합니다.")),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      debugPrint("❌ corpId 없음");
      return;
    }

    // ✅ cost에 따라 product_id 자동 매핑
    final productId = 'coin_$cost';

    final orderId = DateTime.now().millisecondsSinceEpoch.toString();
    final body = {
      'corp_id': corpId,
      'product_id': item['product_id'], // ✅ 정확한 값
      'use_quantity': item['cost'],
      'usage_type': item['name'], // 예: 'A상품'
      'order_id': orderId,
      'receipt': 'manual-$orderId',
    };

    try {
      final res = await http.post(
        Uri.parse('http://43.203.226.194:3000/purchase/corp/use'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(res.body); // ← 먼저 json 파싱

      if (res.statusCode == 200 && data['success'] == true) {
        setState(() {
          userCoin -= cost;

          // 🔧 A상품 구매 시 즉시 비활성화 처리
          if (item['name'] == 'A상품') {
            isAPurchased = true;
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("${item['name']} 구매 완료")),
        );
      } else {
        debugPrint("❌ 서버 응답 오류: ${res.statusCode} ${res.body}");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("구매 실패: ${data['message']}")),
        );
      }
    } catch (e) {
      debugPrint("❌ 서버 요청 실패: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("서버 요청 실패")),
      );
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
  Future<void> _onPurchaseUpdated(List<PurchaseDetails> list) async {
    debugPrint('[08] 구매 콜백 리스트 수신: ${list.length}');
    for (final p in list) {
      debugPrint('  └─ status=${p.status} id=${p.productID}');
      if (p.status != PurchaseStatus.purchased) continue;

      await _sendPurchase(widget.userId, p);
      await _fetchUserCoin(); // ← 구매 후 코인 다시 불러와서 UI 갱신

      if (p.pendingCompletePurchase) {
        debugPrint('[09] completePurchase 호출');
        await _iap.completePurchase(p);
      }

      if (Platform.isAndroid && p is GooglePlayPurchaseDetails) {
        final androidAdd =
            _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
        debugPrint('[10] consumePurchase 호출(Android)');
        await androidAdd.consumePurchase(p);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${p.productID} 구매 완료')),
        );
      }
    }
  }

  // ───────────────────────── 서버 POST ────────────────────────────────────────
  Future<void> _sendPurchase(String uid, PurchaseDetails p) async {
    final orderId =
        p.purchaseID ?? p.transactionDate ?? DateTime.now().toIso8601String();
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    final isCorp = corpId != null && corpId.isNotEmpty;

    // 🔥 상품 ID → 코인 수량 가져오기
    final coinAmount = productCoinMap[p.productID] ?? 1;

    final body = {
      if (isCorp) 'corp_id': corpId else 'user_id': uid,
      'product_id': p.productID,
      'order_id': orderId,
      'receipt': p.verificationData.serverVerificationData,
      'quantity': coinAmount, // 코인 수량 적용
    };

    final url = isCorp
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

  Future<bool> checkAPurchased(String corpId) async {
    final response = await http.get(Uri.parse(
        'http://43.203.226.194:3000/purchase/corp/check_purchase?corp_id=$corpId&usage_type=A상품'));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['purchased'] == true;
    } else {
      throw Exception("A상품 구매 여부 확인 실패");
    }
  }

  // ───────────────────────── UI ───────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const BottomNavigationBarWidget(selectedMenu: '결제'),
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
                onPressed: (item['name'] == 'A상품' && isAPurchased)
                    ? null // ✅ 비활성화 처리
                    : () => _buyItem(item),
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
