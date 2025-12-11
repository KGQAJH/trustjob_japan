import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class AddressSearchScreen extends StatefulWidget {
  final Function(String) onAddressSelected;

  const AddressSearchScreen({required this.onAddressSelected, super.key});

  @override
  State<AddressSearchScreen> createState() => _AddressSearchScreenState();
}

class _AddressSearchScreenState extends State<AddressSearchScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();

    // 주소 검색은 다음 우편번호 API를 사용하므로 항상 라이브 서버 사용
    const postcodeUrl = 'https://api.itlab.io.kr/postcode.html';

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'onAddressSelected',
        onMessageReceived: (message) {
          widget.onAddressSelected(message.message);
          Navigator.pop(context);
        },
      )
      ..loadRequest(Uri.parse(postcodeUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('주소 검색')),
      body: WebViewWidget(controller: _controller),
    );
  }
}
