@TestOn('vm')
library widget_test;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/link.dart' show LinkDelegate;
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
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
  late _TestUrlLauncher launcher;
  late UrlLauncherPlatform originalLauncher;

  setUp(() {
    platform = _TestWebViewPlatform();
    WebViewPlatform.instance = platform;
    originalLauncher = UrlLauncherPlatform.instance;
    launcher = _TestUrlLauncher();
    UrlLauncherPlatform.instance = launcher;
  });

  tearDown(() {
    UrlLauncherPlatform.instance = originalLauncher;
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

  testWidgets('Giữ AppBar và WebView trong vùng an toàn', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 600);
    tester.view.padding =
        const FakeViewPadding(left: 12, top: 24, right: 20, bottom: 32);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MyApp());
    platform.controller.navigationDelegate?.onPageFinished
        ?.call(_embeddedUrl.toString());
    await tester.pump();

    final appBar = tester.getRect(find.byType(AppBar));
    expect(appBar.topLeft, const Offset(12, 24));
    expect(appBar.right, 780);
    expect(
      tester.getRect(find.byType(WebViewWidget)),
      Rect.fromLTRB(12, appBar.bottom, 780, 568),
    );
  });

  testWidgets('Chuyển liên kết gọi tổng đài ra khỏi WebView', (tester) async {
    await tester.pumpWidget(const MyApp());

    const url = 'tel:1900599822';
    final decision =
        await platform.controller.navigationDelegate!.navigate(url);

    expect(decision, NavigationDecision.prevent);
    expect(launcher.launches, [
      {url: PreferredLaunchMode.externalApplication}
    ]);
  });

  testWidgets('Giữ dấu cộng của số gọi quốc tế', (tester) async {
    await tester.pumpWidget(const MyApp());
    final delegate = platform.controller.navigationDelegate!;

    expect(
      await delegate.navigate('tel:%2B84901234567'),
      NavigationDecision.prevent,
    );
    expect(launcher.launches, [
      {'tel:+84901234567': PreferredLaunchMode.externalApplication}
    ]);
  });

  testWidgets('Mở tin nhắn đến đầu số 9959 và tiếp tục dùng WebView', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    final delegate = platform.controller.navigationDelegate!;
    delegate.onPageFinished!.call(_embeddedUrl.toString());
    await tester.pump();
    final webView = tester.widget<WebViewWidget>(find.byType(WebViewWidget));

    expect(await delegate.navigate('sms:9959'), NavigationDecision.prevent);
    expect(launcher.launches, [
      {'sms:9959': PreferredLaunchMode.externalApplication}
    ]);
    await tester.pump();
    expect(find.byWidget(webView), findsOneWidget);
    expect(
      await delegate.navigate(_embeddedUrl.resolve('trang-khac').toString()),
      NavigationDecision.navigate,
    );
  });

  testWidgets('Giữ nội dung SMS có khoảng trắng, tiếng Việt và dấu cộng', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    final delegate = platform.controller.navigationDelegate!;

    expect(
      await delegate.navigate('sms:9959?body=Ti%E1%BA%BFng+Vi%E1%BB%87t+%2B'),
      NavigationDecision.prevent,
    );
    expect(launcher.launches, [
      {
        'sms:9959?body=Ti%E1%BA%BFng%20Vi%E1%BB%87t%20%2B':
            PreferredLaunchMode.externalApplication,
      }
    ]);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Mở Tin nhắn trên iOS bằng số người nhận', (tester) async {
    await tester.pumpWidget(const MyApp());
    final delegate = platform.controller.navigationDelegate!;

    expect(
      await delegate.navigate('sms:9959?body=Vietlott'),
      NavigationDecision.prevent,
    );
    expect(launcher.launches, [
      {'sms:9959': PreferredLaunchMode.externalApplication}
    ]);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  for (final scheme in ['http', 'https']) {
    testWidgets('Chuyển liên kết Facebook $scheme ra khỏi WebView', (
      tester,
    ) async {
      await tester.pumpWidget(const MyApp());

      final url = '$scheme://www.facebook.com/vietlottsms';
      final decision =
          await platform.controller.navigationDelegate!.navigate(url);

      expect(decision, NavigationDecision.prevent);
      expect(launcher.launches, [
        {url: PreferredLaunchMode.externalApplication}
      ]);
    });
  }

  group('Liên kết Zalo', () {
    const channel = MethodChannel('com.example.webview/external_browser');
    const android = TargetPlatformVariant({TargetPlatform.android});
    const url = 'https://zalo.me/12345?a=%2f#gioi-thieu';
    late List<MethodCall> browserCalls;

    setUp(() {
      browserCalls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        browserCalls.add(call);
        return true;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    testWidgets('Mở nguyên URL bằng trình duyệt Android', (tester) async {
      await tester.pumpWidget(const MyApp());
      final delegate = platform.controller.navigationDelegate!;

      expect(await delegate.navigate(url), NavigationDecision.prevent);
      expect(browserCalls, hasLength(1));
      expect(browserCalls.single.method, 'openInBrowser');
      expect(browserCalls.single.arguments, url);
      expect(launcher.launches, isEmpty);
    }, variant: android);

    testWidgets('Giữ URL ngoài phạm vi và khung phụ trong WebView', (
      tester,
    ) async {
      await tester.pumpWidget(const MyApp());
      final delegate = platform.controller.navigationDelegate!;

      for (final otherUrl in [
        'https://zalo.me.example.org/',
        'https://zalo.me@example.org/',
        'https://user@zalo.me/',
        'https://zalo.me:8443/',
        'http://zalo.me/',
      ]) {
        expect(await delegate.navigate(otherUrl), NavigationDecision.navigate,
            reason: otherUrl);
      }
      expect(await delegate.navigate(url, isMainFrame: false),
          NavigationDecision.navigate);
      expect(browserCalls, isEmpty);
      expect(launcher.launches, isEmpty);
    }, variant: android);

    testWidgets('Giữ liên kết Zalo trong WebView trên iOS', (tester) async {
      await tester.pumpWidget(const MyApp());
      final delegate = platform.controller.navigationDelegate!;

      expect(await delegate.navigate(url), NavigationDecision.navigate);
      expect(browserCalls, isEmpty);
      expect(launcher.launches, isEmpty);
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
  });

  testWidgets('Giữ các điều hướng khác trong WebView', (tester) async {
    await tester.pumpWidget(const MyApp());
    final delegate = platform.controller.navigationDelegate!;

    for (final url in [
      'https://dev-angular-emb.vietlottsms.vn/trang-khac',
      'https://www.facebook.com.example.org/',
      'https://example.org/?url=https://www.facebook.com/',
      'ftp://www.facebook.com/',
      'tel:',
      'sms:?body=Vietlott',
      'sms://9959',
      'sms:9959?body=%FF',
      'http://[',
    ]) {
      expect(await delegate.navigate(url), NavigationDecision.navigate,
          reason: url);
    }
    expect(launcher.launches, isEmpty);
  });

  testWidgets('Giữ điều hướng khung phụ trong WebView', (tester) async {
    await tester.pumpWidget(const MyApp());
    final delegate = platform.controller.navigationDelegate!;

    expect(
      await delegate.navigate('https://www.facebook.com/', isMainFrame: false),
      NavigationDecision.navigate,
    );
    expect(
      await delegate.navigate('sms:9959', isMainFrame: false),
      NavigationDecision.navigate,
    );
    expect(launcher.launches, isEmpty);
  });

  testWidgets('Giữ quyết định chặn khi hệ điều hành từ chối mở',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    launcher.launchResult = () async => false;

    const url = 'tel:1900599822';
    final decision =
        await platform.controller.navigationDelegate!.navigate(url);

    expect(decision, NavigationDecision.prevent);
    expect(launcher.launches, [
      {url: PreferredLaunchMode.externalApplication}
    ]);
  });

  testWidgets('Giữ quyết định chặn khi trình mở báo lỗi nền tảng',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    launcher.launchResult = () async => throw PlatformException(code: 'test');

    const url = 'https://www.facebook.com/vietlottsms';
    final decision =
        await platform.controller.navigationDelegate!.navigate(url);

    expect(decision, NavigationDecision.prevent);
    expect(launcher.launches, [
      {url: PreferredLaunchMode.externalApplication}
    ]);
  });
}

class _TestUrlLauncher extends UrlLauncherPlatform {
  final launches = <Map<String, PreferredLaunchMode>>[];
  Future<bool> Function() launchResult = () async => true;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) {
    launches.add({url: options.mode});
    return launchResult();
  }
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
  NavigationRequestCallback? onNavigationRequest;

  Future<NavigationDecision> navigate(String url,
      {bool isMainFrame = true}) async {
    return await onNavigationRequest?.call(
          NavigationRequest(url: url, isMainFrame: isMainFrame),
        ) ??
        NavigationDecision.navigate;
  }

  @override
  Future<void> setOnNavigationRequest(
      NavigationRequestCallback callback) async {
    onNavigationRequest = callback;
  }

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
