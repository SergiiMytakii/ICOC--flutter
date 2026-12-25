import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:icoc/core/constants.dart';
import 'package:icoc/core/helpers/app_toast.dart';
import 'package:icoc/presentation/widget/section_title.dart';

class AboutAppScreen extends StatefulWidget {
  const AboutAppScreen({super.key});

  @override
  State<AboutAppScreen> createState() => _AboutAppScreenState();
}

class _AboutAppScreenState extends State<AboutAppScreen> {
  @override
  void initState() {
    FirebaseAnalytics.instance.logScreenView(screenName: 'About App Screen');
    super.initState();
  }

  Future launchEmail(BuildContext context) async {
    final uri = Uri(scheme: 'mailto', path: email, query: 'subject=ICOC app');
    try {
      final canOpen = await canLaunchUrl(uri);
      if (!canOpen) {
        final launched =
            await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!launched) {
          if (context.mounted) {
            AppToast.show(context,
                title: 'Error'.tr(), body: 'Can\'t open Email app'.tr());
          }
        }
      } else {
        final launched =
            await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!launched) {
          if (context.mounted) {
            AppToast.show(context,
                title: 'Error'.tr(), body: 'Can\'t open Email app'.tr());
          }
        }
      }
    } catch (_) {
      if (context.mounted) {
        AppToast.show(context,
            title: 'Error'.tr(), body: 'Can\'t open Email app'.tr());
      }
    }
  }

  Future<void> _copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      AppToast.show(context,
          title: 'Clipboard'.tr(), body: 'Copied to clipboard'.tr());
    }
  }

  bool _showSupport = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: SectionTitle('About this app'.tr()),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('ICOC',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Church of Christ'.tr(),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 24),
            Text('Created by:'.tr(),
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (final name in [
              'Sergii Mytakii',
              'Sergii Gaponov',
              'Anatoliy Mishin'
            ])
              Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(name.tr(), style: theme.textTheme.bodyLarge)),
            const Divider(height: 32),
            Text('Wishes and suggestions: '.tr(),
                style: theme.textTheme.titleMedium),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: const Icon(Icons.email_outlined, size: 20),
                label: const Text(email),
                onPressed: () => launchEmail(context),
              ),
            ),
            const Divider(height: 32),
            Text(
                'If you like this app and want it to be constantly improved and developed - you can support the project!'
                    .tr(),
                style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            Semantics(
              expanded: _showSupport,
              child: FilledButton.icon(
                icon:
                    Icon(_showSupport ? Icons.expand_less : Icons.expand_more),
                iconAlignment: IconAlignment.end,
                label:
                    Text('Support ptoject'.tr(), textAlign: TextAlign.center),
                onPressed: () {
                  FirebaseAnalytics.instance
                      .logPurchase(currency: 'support project clicked');
                  setState(() => _showSupport = !_showSupport);
                },
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              child: _showSupport
                  ? Column(children: [
                      _supportMethod(context, 'In Ukraine:', 'MonoBank card:',
                          monoBankCard),
                      _supportMethod(context, 'Out from Ukraine:', 'PayPal:',
                          payPalAccount),
                      _supportMethod(context, 'From everywhere:', 'USDT TRC20:',
                          usdtWallet),
                    ])
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _supportMethod(
      BuildContext context, String location, String method, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(location.tr(), style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(method.tr(),
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          Text(value, style: theme.textTheme.bodyMedium),
        ])),
        IconButton(
          tooltip: MaterialLocalizations.of(context).copyButtonLabel,
          onPressed: () => _copyToClipboard(value),
          icon: const Icon(Icons.copy_outlined),
        ),
      ]),
    );
  }
}
