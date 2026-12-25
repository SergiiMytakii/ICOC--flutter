import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'package:icoc/core/constants.dart';
import 'package:icoc/presentation/widget/section_title.dart';

class ShareAppScreen extends StatefulWidget {
  const ShareAppScreen({super.key});

  @override
  State<ShareAppScreen> createState() => _ShareAppScreenState();
}

class _ShareAppScreenState extends State<ShareAppScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(screenName: 'Share app screen');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: SectionTitle('Share this app'.tr(), compact: true),
        centerTitle: true,
      ),
      body: const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(children: [
            _StoreLink(
                name: 'Google Play',
                url: appUrlPlayMarket,
                image: 'assets/images/logo-google-play.svg'),
            Divider(height: 40),
            _StoreLink(
                name: 'App Store',
                url: appUrlAppStore,
                image: 'assets/images/appStoreIcon.svg'),
          ]),
        ),
      ),
    );
  }
}

class _StoreLink extends StatefulWidget {
  const _StoreLink(
      {required this.name, required this.url, required this.image});
  final String name;
  final String url;
  final String image;
  @override
  State<_StoreLink> createState() => _StoreLinkState();
}

class _StoreLinkState extends State<_StoreLink> {
  bool _showCode = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              height: 64,
              width: 64,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: SvgPicture.asset(widget.image),
            ),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.name,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                TextButton.icon(
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: widget.url));
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Copied to clipboard'.tr())));
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text('copy_link'.tr()),
                ),
              ],
            )),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () =>
              SharePlus.instance.share(ShareParams(text: widget.url)),
          icon: const Icon(Icons.share_outlined, size: 20),
          label: Text('Share link'.tr(), textAlign: TextAlign.center),
        ),
        Semantics(
          expanded: _showCode,
          child: TextButton.icon(
            onPressed: () => setState(() => _showCode = !_showCode),
            icon: const Icon(Icons.qr_code_rounded),
            label: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: Text('QR code'.tr())),
              Icon(_showCode ? Icons.expand_less : Icons.expand_more),
            ]),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: _showCode
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280),
                    child: QrImageView(
                      data: widget.url,
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.all(24),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
