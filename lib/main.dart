import 'package:flutter/material.dart';

import 'embedded_page_native.dart'
    if (dart.library.js_interop) 'embedded_page_web.dart';

void main() {
  runApp(
    const MyApp(),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Embedded-web',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const Home(),
    );
  }
}

class Home extends StatelessWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: const Text('Embedded Web')),
        body: const EmbeddedPage(
          url: 'https://dev-angular-emb.vietlottsms.vn/',
        ),
      ),
    );
  }
}
