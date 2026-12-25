import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:icoc/core/constants.dart';

class TermsOfUseAndPolicy extends StatefulWidget {
  const TermsOfUseAndPolicy({super.key});

  @override
  State<TermsOfUseAndPolicy> createState() => _TermsOfUseAndPolicyState();
}

class _TermsOfUseAndPolicyState extends State<TermsOfUseAndPolicy> {
  final _terms = TapGestureRecognizer()
    ..onTap = () => launchUrl(Uri.parse(YOUTUBE_TERMS_OF_SERVISES));
  final _privacy = TapGestureRecognizer()
    ..onTap = () => launchUrl(Uri.parse(YOUTUBE_PRIVACY_POLICIES));

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final link = TextStyle(
      color: theme.colorScheme.primary,
      decoration: TextDecoration.underline,
      decorationColor: theme.colorScheme.primary,
    );
    final body = theme.textTheme.bodyLarge?.copyWith(height: 1.5);
    return Scaffold(
      appBar: AppBar(
        title: Text('Terms of Use'.tr(),
            textAlign: TextAlign.center,
            maxLines: 4,
            style: theme.textTheme.titleMedium
                ?.copyWith(height: 1.15, fontWeight: FontWeight.w600)),
        centerTitle: true,
        titleSpacing: 8,
        toolbarHeight: MediaQuery.textScalerOf(context).scale(16) * 4.8,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'terms of use part1'.tr()),
                  TextSpan(
                      text: 'terms of use part2'.tr(),
                      style: link,
                      recognizer: _terms),
                  TextSpan(text: 'terms of use part3'.tr()),
                ]),
                style: body),
            const SizedBox(height: 24),
            Text('Privacy policy1'.tr().trim(),
                style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'Privacy policy2'.tr()),
                  TextSpan(
                      text: 'Privacy policy3'.tr(),
                      style: link,
                      recognizer: _privacy),
                ]),
                style: body),
            const SizedBox(height: 12),
            Text('Privacy policy4'.tr(), style: body),
          ],
        ),
      ),
    );
  }
}
