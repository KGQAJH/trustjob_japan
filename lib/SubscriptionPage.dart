import 'dart:async';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:shared_preferences/shared_preferences.dart';

// ───────────────────────────────────────────────────────────────────────────────
// ① 클래스/State 선언
class SubscriptionPage extends StatefulWidget {
  final String userId;
  const SubscriptionPage({Key? key, required this.userId}) : super(key: key);

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  final _iap = InAppPurchase.instance;
  late final StreamSubscription<List<PurchaseDetails>> _sub;

  List<ProductDetails> _products = [];
  bool _loading = true;

  // ────────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _sub = _iap.purchaseStream.listen(_onPurchaseUpdated);
    _loadProducts();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  // ────────────────────────────────────────────────────────────────────────────
  Future<void> _loadProducts() async {
    final available = await _iap.isAvailable();
    if (!available) return setState(() => _loading = false);

    final response = await _iap.queryProductDetails({'coin_100', 'ticket_1'});
    setState(() {
      _products = response.productDetails;
      _loading = false;
    });
  }

  void _buy(ProductDetails pd) {
    final param = PurchaseParam(productDetails: pd);
    _iap.buyConsumable(purchaseParam: param, autoConsume: false);
  }

  // ───────────────────────── 구매 콜백 ─────────────────────────────────────────
  Future<void> _onPurchaseUpdated(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.status != PurchaseStatus.purchased) continue;

      await _sendPurchase(widget.userId, p); // 1) 서버 전송
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);

      // 2) Android 소모(consume) — 캐스팅 안전하게
      if (Platform.isAndroid && p is GooglePlayPurchaseDetails) {
        final android =
            _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
        await android.consumePurchase(p);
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
    final body = {
      'user_id': uid,
      'product_id': p.productID,
      'order_id': orderId,
      'receipt': p.verificationData.serverVerificationData,
    };

    try {
      final res = await http.post(
        Uri.parse('http://43.203.226.194:3000/purchase'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      debugPrint('[PURCHASE] ▶ ${res.statusCode} ${res.body}');
    } catch (e) {
      debugPrint('[PURCHASE] ⚠️ $e');
    }
  }

  // ───────────────────────── UI 빌드 ───────────────────────────────────────────
  @override
  Widget build(BuildContext ctx) {
    if (_loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_products.isEmpty) {
      return const Scaffold(body: Center(child: Text('표시할 상품이 없습니다')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('소모품 구매')),
      body: ListView(
        children: _products
            .map((pd) => ListTile(
                  title: Text(pd.title),
                  subtitle: Text(pd.description),
                  trailing: Text(pd.price),
                  onTap: () => _buy(pd),
                ))
            .toList(),
      ),
    );
  }
}
