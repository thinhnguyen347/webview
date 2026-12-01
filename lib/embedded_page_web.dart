import 'dart:async';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

class EmbeddedPage extends StatefulWidget {
  const EmbeddedPage({super.key, required this.url});

  final String url;

  @override
  State<EmbeddedPage> createState() => _EmbeddedPageState();
}

class _EmbeddedPageState extends State<EmbeddedPage> {
  StreamSubscription<web.Event>? _loadSubscription;
  bool _isPageLoaded = false;

  void _configureFrame(Object element) {
    if (!mounted) return;

    final frame = element as web.HTMLIFrameElement;
    frame.style
      ..width = '100%'
      ..height = '100%'
      ..border = '0';
    _loadSubscription = frame.onLoad.listen((_) {
      if (!mounted || _isPageLoaded) return;
      setState(() => _isPageLoaded = true);
    });
    frame.src = widget.url;
  }

  @override
  void dispose() {
    _loadSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        HtmlElementView.fromTagName(
          tagName: 'iframe',
          onElementCreated: _configureFrame,
        ),
        if (!_isPageLoaded)
          const Center(
            child: SizedBox(
              height: 40,
              width: 40,
              child: CircularProgressIndicator(),
            ),
          ),
      ],
    );
  }
}
