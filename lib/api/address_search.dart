import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class AddressSearchScreen extends StatelessWidget {
  final Function(String) onAddressSelected;

  const AddressSearchScreen({required this.onAddressSelected, super.key});

  @override
  Widget build(BuildContext context) {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'onAddressSelected',
        onMessageReceived: (message) {
          onAddressSelected(message.message);
          Navigator.pop(context); // 검색 화면 닫기
        },
      )
      ..loadRequest(Uri.parse('http://43.203.226.194:3000/postcode.html'));

    return Scaffold(
      appBar: AppBar(title: const Text('주소 검색')),
      body: WebViewWidget(controller: controller),
    );
  }
}
