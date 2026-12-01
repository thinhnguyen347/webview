@TestOn('browser')
library widget_web_test;

import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;
import 'package:webview/main.dart';

void main() {
  testWidgets('Ứng dụng hiển thị trong trình duyệt', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Embedded Web'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final surface = tester.widget<PlatformViewSurface>(
      find.descendant(
        of: find.byType(HtmlElementView),
        matching: find.byType(PlatformViewSurface),
      ),
    );
    final frame = ui_web.platformViewRegistry.getViewById(
      surface.controller.viewId,
    ) as web.HTMLIFrameElement;
    expect(frame.tagName, equalsIgnoringCase('iframe'));
    expect(frame.src, 'https://dev-angular-emb.vietlottsms.vn/');

    frame.dispatchEvent(web.Event('load'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    frame.dispatchEvent(web.Event('load'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
