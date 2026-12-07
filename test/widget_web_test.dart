@TestOn('browser')
library widget_web_test;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview/embedded_page_web.dart';
import 'package:webview/main.dart';

void main() {
  testWidgets('Mở trang nhúng ngay khi khởi động bản Web', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(tester.takeException(), isNull);
    expect(find.text('Embedded Web'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final embeddedPage = tester.widget<EmbeddedPage>(
      find.byType(EmbeddedPage),
    );
    expect(embeddedPage.url, 'https://dev-angular-emb.vietlottsms.vn/');
    final frame = tester.widget<HtmlElementView>(find.byType(HtmlElementView));
    expect(frame.creationParams, {'tagName': 'iframe'});
  });
}
