import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';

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
      ..loadRequest(Uri.parse('http://15.165.253.125:3000/postcode.html'));

    return Scaffold(
      appBar: AppBar(title: const Text("주소")),
      body: WebViewWidget(controller: controller),
    );
  }
}
