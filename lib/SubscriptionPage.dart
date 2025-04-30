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

  // ────────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    debugPrint('[00] initState 호출');
    _loadCorpId();
    _prepareIAP();
  }

  Future<void> _loadCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    _corpId = prefs.getString('corpId');
    debugPrint("✅ corpId 불러옴: $_corpId");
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

    final ids = {'coin_1000'};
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
    final body = {
      'corp_id': _corpId,
      'product_id': p.productID,
      'order_id': orderId,
      'receipt': p.verificationData.serverVerificationData,
      'quantity': 1, // 소모품은 일반적으로 1건 단위 구매
    };

    debugPrint('[11] 서버 전송 시작 → $body');
    try {
      final res = await http.post(
        Uri.parse('http://43.203.226.194:3000/purchase/corp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      debugPrint('[11-OK] 응답 ${res.statusCode} ${res.body}');
    } catch (e) {
      debugPrint('[11-E] 서버 전송 실패 → $e');
    }
  }

  // ───────────────────────── UI ───────────────────────────────────────────────
  @override
  Widget build(BuildContext ctx) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FixedBar(),
            const TopNavigationBarNomalForm(title: '결제'),
            Expanded(
              child: _products.isEmpty
                  ? const Center(
                      child: Text(
                        '스토어를 사용할 수 없습니다.\n(시뮬레이터 또는 설정 확인)',
                        style: TextStyle(color: Colors.black),
                      ),
                    )
                  : ListView(
                      children: _products
                          .map(
                            (pd) => ListTile(
                              title: Text(pd.title),
                              subtitle: Text(pd.description),
                              trailing: Text(pd.price),
                              onTap: () => _buy(pd),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavigationBarWidget(
        selectedMenu: '결제',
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
