import 'dart:convert';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:icoc/core/constants.dart' show churchContactsUrl, comicsHost;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebViewScreen extends StatefulWidget {
  final String url;
  final String? titleKey;
  final String? initialLanguage;
  const WebViewScreen(
      {super.key, required this.url, this.titleKey, this.initialLanguage});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  late bool _preparingMap;
  Color? _pageColor;

  @override
  void initState() {
    super.initState();
    final uri = Uri.parse(widget.url);
    final mapOrigin = Uri.parse(churchContactsUrl).origin;
    final isMap =
        uri.isScheme('https') && uri.host.isNotEmpty && uri.origin == mapOrigin;
    _preparingMap = isMap && widget.initialLanguage != null;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: _handleNavigation,
        onPageStarted: (_) {
          if (mounted) setState(() => _loading = true);
        },
        onWebResourceError: (error) {
          if (mounted && error.isForMainFrame == true) _finishLoading();
        },
        onPageFinished: (url) async {
          if (!mounted) return;
          final page = Uri.tryParse(url);
          if (isMap &&
              page?.scheme == 'https' &&
              page?.host == uri.host &&
              page?.port == uri.port) {
            try {
              await _prepareMap(_preparingMap ? widget.initialLanguage : null);
            } on PlatformException {
              // Keep the site's own language picker usable if its script fails.
            } finally {
              if (mounted) _finishLoading();
            }
            return;
          }
          _finishLoading();
          if (uri.host == comicsHost && Uri.tryParse(url)?.host == comicsHost) {
            await _controller.runJavaScript('''
              {
                const header = document.querySelector('body > header.masthead');
                if (header) header.style.paddingBlockStart = '0px';
                const theme = document.querySelector('meta[name="theme-color"]');
                if (theme && !window.icocThemeObserver) {
                  const sync = () => window.ComicsTheme.postMessage(theme.content);
                  window.icocThemeObserver = new MutationObserver(sync);
                  window.icocThemeObserver.observe(theme, {attributeFilter: ['content']});
                  sync();
                }
              }
            ''');
          }
        },
      ));
    _loadPage(uri);
  }

  void _finishLoading() {
    setState(() {
      _loading = false;
      _preparingMap = false;
    });
  }

  // ICOCMAP uses its own saved language. Select an available translation
  // once per opening, leaving subsequent manual choices to the site.
  Future<void> _prepareMap(String? language) => _controller.runJavaScript('''
    (() => {
      const header = document.querySelector('.app > header.header');
      if (header) header.style.paddingTop = getComputedStyle(header).paddingBottom;
      const language = ${jsonEncode(language)};
      if (!language) return;
      const options = document.querySelectorAll('#languageDialog .globe-options button[data-code]');
      const option = Array.from(options).find(button => button.dataset.code === language);
      if (option) option.click();
    })();
  ''');

  Future<void> _loadPage(Uri uri) async {
    if (uri.host == comicsHost) {
      await _controller.addJavaScriptChannel(
        'ComicsTheme',
        onMessageReceived: _updatePageColor,
      );
    }
    if (!mounted) return;
    final language = widget.initialLanguage;
    await _controller.loadRequest(uri, headers: {
      if (language != null) 'Accept-Language': language,
    });
  }

  void _updatePageColor(JavaScriptMessage message) {
    final hex = message.message;
    if (!mounted || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)) return;
    final color = Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
    if (color != _pageColor) setState(() => _pageColor = color);
  }

  Future<NavigationDecision> _handleNavigation(
      NavigationRequest request) async {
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
    final theme = Theme.of(context);
    final background = _pageColor ?? theme.scaffoldBackgroundColor;
    final foreground = _pageColor == null
        ? theme.colorScheme.onSurface
        : ThemeData.estimateBrightnessForColor(background) == Brightness.dark
            ? Colors.white
            : Colors.black;
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: foreground,
        title: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: kToolbarHeight - 8),
          child: AutoSizeText(
            title,
            maxLines: widget.titleKey == null ? 1 : 2,
            textAlign: TextAlign.center,
            softWrap: true,
            wrapWords: false,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(height: 1.15, fontWeight: FontWeight.w600),
          ),
        ),
        titleSpacing: 4,
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Open in browser'.tr(),
            icon: const Icon(Icons.open_in_new_rounded),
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
          if (_preparingMap)
            Positioned.fill(child: ColoredBox(color: background)),
          if (_loading)
            LinearProgressIndicator(
              minHeight: 3,
              color: theme.colorScheme.primary,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
        ],
      ),
    );
  }
}
