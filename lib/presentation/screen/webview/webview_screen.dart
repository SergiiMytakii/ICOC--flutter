import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:icoc/core/constants.dart' show churchContactsUrl;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:url_launcher/url_launcher.dart';

class WebViewScreen extends StatefulWidget {
  final String url;
  final String? titleKey;
  const WebViewScreen({super.key, required this.url, this.titleKey});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: _handleNavigation,
        onPageStarted: (_) {
          if (mounted) setState(() => _loading = true);
        },
        onPageFinished: (url) async {
          if (!mounted) return;
          setState(() => _loading = false);
          if (url == churchContactsUrl) {
            // The app bar already accounts for the status bar above the map.
            await _controller.runJavaScript('''
              {
                const header = document.querySelector('.app > header.header');
                if (header) header.style.paddingTop = getComputedStyle(header).paddingBottom;
              }
            ''');
          }
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  Future<NavigationDecision> _handleNavigation(NavigationRequest request) async {
    final uri = Uri.tryParse(request.url);
    if (uri == null || (uri.scheme != 'tel' && uri.scheme != 'mailto')) {
      return NavigationDecision.navigate;
    }
    if (request.isMainFrame) {
      var opened = false;
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } on PlatformException {
        // Some platforms throw when no compatible app is installed.
      }
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Oops.. something went wrong..'.tr())),
        );
      }
    }
    return NavigationDecision.prevent;
  }

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(widget.url);
    final title = widget.titleKey?.tr(context: context) ??
        (uri?.host.isNotEmpty == true ? uri!.host : 'Open Link'.tr());
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        titleSpacing: widget.url == churchContactsUrl ? 4 : null,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            onPressed: () async {
              final u = Uri.parse(widget.url);
              if (await canLaunchUrl(u)) {
                await launchUrl(u, mode: LaunchMode.externalApplication);
              }
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading)
            const LinearProgressIndicator(minHeight: 2),
        ],
      ),
    );
  }
}
