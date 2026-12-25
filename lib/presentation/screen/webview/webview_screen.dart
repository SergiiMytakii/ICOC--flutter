import 'dart:convert';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:icoc/core/constants.dart' show churchContactsUrl, comicsHost;
import 'package:url_launcher/url_launcher.dart';
import 'package:icoc/presentation/widget/content_notice.dart';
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
  bool _failed = false;
  Uri? _lastPage;

  Uri? _webPage(String? url) {
    final uri = Uri.tryParse(url ?? '');
    if (uri == null ||
        uri.host.isEmpty ||
        !(uri.isScheme('https') || uri.isScheme('http'))) return null;
    return uri;
  }

  void _showFailure() {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = true;
    });
  }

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
        onPageStarted: (url) {
          if (mounted)
            setState(() {
              _loading = true;
              _failed = false;
              _lastPage = _webPage(url) ?? _lastPage;
            });
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame == true) _showFailure();
        },
        onHttpError: (error) {
          if (error.request?.uri == (_lastPage ?? uri)) _showFailure();
        },
        onPageFinished: (url) async {
          if (!mounted || _failed) return;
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
      const controls = document.querySelector('.map-controls');
      const tools = controls?.querySelector('.maptools');
      if (tools && !tools.querySelector('.icoc-tools')) {
        const toggle = document.createElement('button');
        toggle.className = 'icoc-tools';
        toggle.type = 'button';
        toggle.setAttribute('aria-label', ${jsonEncode('map_tools'.tr())});
        toggle.setAttribute('aria-expanded', 'false');
        toggle.textContent = '•••';
        const expand = open => {
          toggle.setAttribute('aria-expanded', String(open));
          tools.classList.toggle('icoc-expanded', open);
          toggle.textContent = open ? '×' : '•••';
        };
        toggle.onclick = () => expand(!tools.classList.contains('icoc-expanded'));
        tools.addEventListener('click', event => {
          if (event.target !== toggle) expand(false);
        });
        document.addEventListener('pointerdown', event => {
          if (!tools.contains(event.target)) expand(false);
        });
        const style = document.createElement('style');
        style.textContent = `
          .map-controls .maptools .icoc-tools {display:none!important}
          @media (max-width:700px) {
            .app:not(.map-focus) .map-controls {top:10px!important}
            .map-controls .maptools .icoc-tools::after {display:none!important}
            .app:not(.map-focus) .map-controls .maptools .icoc-tools {
              display:grid!important;grid-column:1/-1;justify-self:end;font-size:19px;
            }
            .app:not(.map-focus) .map-controls .maptools:not(.icoc-expanded) > button:not(.icoc-tools) {
              display:none!important
            }
            .app:not(.map-focus) .map-controls .maptools:not(.icoc-expanded) {grid-template-columns:46px}
            .app:not(.map-focus) .map-controls .searcharea {position:relative!important}
            .app:not(.map-focus) .map-controls .searcharea .near {
              position:absolute;right:53px;top:calc(100% + 7px);
            }
          }
        `;
        tools.prepend(toggle);
        document.head.append(style);
      }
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

  Future<void> _openInBrowser() async {
    try {
      final current = _webPage(await _controller.currentUrl());
      final target = current ?? _lastPage ?? Uri.parse(widget.url);
      if (await launchUrl(target, mode: LaunchMode.externalApplication)) return;
    } on PlatformException {
      // The WebView or external browser may be unavailable.
    }
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('page_failure'.tr())));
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
    final background = _failed
        ? theme.scaffoldBackgroundColor
        : _pageColor ?? theme.scaffoldBackgroundColor;
    final foreground = _failed || _pageColor == null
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
            onPressed: _openInBrowser,
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_preparingMap)
            Positioned.fill(child: ColoredBox(color: background)),
          if (_failed)
            Positioned.fill(
                child: ColoredBox(
                    color: background,
                    child: ContentNotice(
                      title: 'page_failure'.tr(),
                      icon: Icons.cloud_off_outlined,
                      actionLabel: 'comments_retry'.tr(),
                      onAction: () => _controller.reload(),
                    ))),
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
