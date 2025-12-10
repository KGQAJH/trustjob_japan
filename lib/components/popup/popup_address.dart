import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

// 주소 검색은 다음 우편번호 API를 사용하므로 항상 라이브 서버 사용
const String _postcodeUrl = 'https://api.itlab.io.kr/postcode.html';

Future<String?> showPopupAddressSearch(BuildContext context) async {
  final result = await Navigator.push(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const AddressWebViewPage(),
    ),
  );
  return result as String?;
}

class AddressWebViewPage extends StatelessWidget {
  const AddressWebViewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'onAddressSelected',
        onMessageReceived: (msg) {
          if (context.mounted) {
            Navigator.pop(context, msg.message);
          }
        },
      )
      ..loadRequest(Uri.parse(_postcodeUrl));

    return Scaffold(
      appBar: AppBar(title: const Text("주소")),
      body: WebViewWidget(controller: controller),
    );
  }
}
