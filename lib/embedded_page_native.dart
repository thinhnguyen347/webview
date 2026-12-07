import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class EmbeddedPage extends StatefulWidget {
  const EmbeddedPage({super.key, required this.url});

  final String url;

  @override
  State<EmbeddedPage> createState() => _EmbeddedPageState();
}

class _EmbeddedPageState extends State<EmbeddedPage> {
  static const _externalBrowser =
      MethodChannel('com.example.webview/external_browser');

  bool isPageLoaded = false;
  late WebViewController controller;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _handleNavigationRequest,
          onProgress: (int progress) {},
          onPageStarted: (String url) {},
          onPageFinished: (_) {
            setState(() {
              isPageLoaded = true;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  Future<NavigationDecision> _handleNavigationRequest(
    NavigationRequest request,
  ) async {
    if (!request.isMainFrame) return NavigationDecision.navigate;

    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.navigate;

    if (defaultTargetPlatform == TargetPlatform.android &&
        request.url.startsWith('https://zalo.me/')) {
      await _openInAndroidBrowser(request.url);
      return NavigationDecision.prevent;
    }

    final isPhoneLink = (uri.scheme == 'tel' || uri.scheme == 'sms') &&
        !uri.hasAuthority &&
        uri.path.isNotEmpty;
    if (isPhoneLink) {
      try {
        final number = Uri.decodeComponent(uri.path);
        if (uri.scheme == 'sms') {
          await openSms(number, body: uri.queryParameters['body']);
        } else {
          await openTel(number);
        }
      } on FormatException {
        return NavigationDecision.navigate;
      }
      return NavigationDecision.prevent;
    }

    final isFacebookLink = (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host == 'www.facebook.com';
    if (!isFacebookLink) return NavigationDecision.navigate;

    await _openExternalUrl(uri);
    return NavigationDecision.prevent;
  }

  Future<void> _openInAndroidBrowser(String url) async {
    try {
      final opened = await _externalBrowser.invokeMethod<bool>(
        'openInBrowser',
        url,
      );
      if (opened != true) {
        debugPrint('Không tìm thấy trình duyệt có thể mở liên kết Zalo.');
      }
    } on PlatformException {
      debugPrint('Xảy ra lỗi nền tảng khi mở liên kết Zalo.');
    }
  }

  Future<void> openSms(String number, {String? body}) {
    // URL mở ứng dụng Tin nhắn trên iOS chỉ hỗ trợ số người nhận.
    final query = body != null && defaultTargetPlatform != TargetPlatform.iOS
        ? 'body=${Uri.encodeComponent(body)}'
        : null;
    return _openExternalUrl(Uri(scheme: 'sms', path: number, query: query));
  }

  Future<void> openTel(String number) {
    return _openExternalUrl(Uri(scheme: 'tel', path: number));
  }

  Future<void> _openExternalUrl(Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        debugPrint('Hệ điều hành không mở được liên kết bên ngoài.');
      }
    } on PlatformException {
      debugPrint('Xảy ra lỗi nền tảng khi mở liên kết bên ngoài.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return isPageLoaded
        ? WebViewWidget(controller: controller)
        : const Center(
            child: SizedBox(
              height: 40,
              width: 40,
              child: CircularProgressIndicator(),
            ),
          );
  }
}
