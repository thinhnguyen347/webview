@TestOn('vm')
library widget_test;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview/main.dart';
import 'package:webview_flutter/webview_flutter.dart';
// Các lớp này chỉ dùng để giả lập phần WebView chạy trên nền tảng gốc.
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart'
    show
        LoadRequestParams,
        PlatformNavigationDelegate,
        PlatformWebViewController,
        PlatformWebViewWidget;

final _embeddedUrl = Uri.parse('https://dev-angular-emb.vietlottsms.vn/');

void main() {
  late _TestWebViewPlatform platform;

  setUp(() {
    platform = _TestWebViewPlatform();
    WebViewPlatform.instance = platform;
  });

  testWidgets('WebView tải đúng URL với JavaScript được bật', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(platform.controller.requestedUri, _embeddedUrl);
    expect(platform.controller.javaScriptMode, JavaScriptMode.unrestricted);
  });

  testWidgets('Hiển thị WebView khi tải trang hoàn tất', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(WebViewWidget), findsNothing);

    platform.controller.navigationDelegate?.onPageFinished
        ?.call(_embeddedUrl.toString());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(WebViewWidget), findsOneWidget);
  });
}

class _TestWebViewPlatform extends WebViewPlatform {
  late _TestWebViewController controller;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    return controller = _TestWebViewController(params);
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) {
    return _TestNavigationDelegate(params);
  }

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) {
    return _TestWebViewWidget(params);
  }
}

class _TestWebViewController extends PlatformWebViewController {
  _TestWebViewController(super.params) : super.implementation();

  Uri? requestedUri;
  JavaScriptMode? javaScriptMode;
  _TestNavigationDelegate? navigationDelegate;

  @override
  Future<void> loadRequest(LoadRequestParams params) async {
    requestedUri = params.uri;
  }

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {
    javaScriptMode = mode;
  }

  @override
  Future<void> setPlatformNavigationDelegate(
    covariant _TestNavigationDelegate delegate,
  ) async {
    navigationDelegate = delegate;
  }
}

class _TestNavigationDelegate extends PlatformNavigationDelegate {
  _TestNavigationDelegate(super.params) : super.implementation();

  PageEventCallback? onPageFinished;

  @override
  Future<void> setOnPageStarted(PageEventCallback callback) async {}

  @override
  Future<void> setOnProgress(ProgressCallback callback) async {}

  @override
  Future<void> setOnPageFinished(PageEventCallback callback) async {
    onPageFinished = callback;
  }
}

class _TestWebViewWidget extends PlatformWebViewWidget {
  _TestWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
