import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SubscriptionPage extends StatefulWidget {
  final String userId; // 로그인한 유저 ID
  const SubscriptionPage({required this.userId, Key? key}) : super(key: key);

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  final InAppPurchase _iap = InAppPurchase.instance;
  List<ProductDetails> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _iap.purchaseStream.listen(_onPurchaseUpdated);
    _initStoreInfo();
  }

  Future<void> _initStoreInfo() async {
    final available = await _iap.isAvailable();
    if (!available) return;

    final response = await _iap.queryProductDetails({'basic_plan', 'pro_plan'});
    setState(() {
      _products = response.productDetails;
      _loading = false;
    });

    _iap.purchaseStream.listen(_onPurchaseUpdated);
  }

  void _onPurchaseUpdated(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.purchased) {
        await _sendPurchaseToServer(widget.userId, purchase.productID);
        // 구매 상태 저장
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('hasSubscription', true);
        await prefs.setString('subscriptionType', purchase.productID);

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('구독이 완료되었습니다: ${purchase.productID}'),
        ));

        Navigator.pop(context); // 구독 완료 후 뒤로
      }
    }
  }

  Future<void> _sendPurchaseToServer(String userId, String productId) async {
    final url = Uri.parse('https://43.203.226.194:3000/purchase');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'user_id': userId, 'product_id': productId}),
    );
    print('[SERVER] 결제 정보 전송 결과: ${response.statusCode}');
  }

  void _buy(ProductDetails product) {
    final purchaseParam = PurchaseParam(productDetails: product);
    _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(title: const Text('구독 상품')),
      body: ListView(
        children: _products.map((product) {
          return Card(
            margin: const EdgeInsets.all(12),
            child: ListTile(
              title: Text(product.title),
              subtitle: Text(product.description),
              trailing: Text(product.price),
              onTap: () => _buy(product),
            ),
          );
        }).toList(),
      ),
    );
  }
}
