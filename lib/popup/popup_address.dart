import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

Future<String?> showPopupAddressSearch({
  required BuildContext context,
  String title = '주소 검색',
}) async {
  return await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    builder: (_) => const _PopupAddressWebView(),
  );
}

class _PopupAddressWebView extends StatelessWidget {
  const _PopupAddressWebView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'onAddressSelected',
        onMessageReceived: (msg) {
          Navigator.pop(context, msg.message); // 주소 선택 시 팝업 닫고 반환
        },
      )
      ..loadRequest(Uri.parse('http://43.203.226.194:3000/postcode.html'));

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: WebViewWidget(controller: controller),
    );
  }
}
