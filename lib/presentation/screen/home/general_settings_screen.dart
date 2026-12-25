import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:country_flags/country_flags.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:icoc/core/constants.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/core/notifications/push_notification_service.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/widget/language_filter_sheet.dart';
import 'package:icoc/presentation/widget/section_title.dart';

class GeneralSettingsScreen extends StatefulWidget {
  const GeneralSettingsScreen({super.key});

  @override
  State<GeneralSettingsScreen> createState() => _GeneralSettingsScreenState();
}

class _GeneralSettingsScreenState extends State<GeneralSettingsScreen> {
  @override
  void initState() {
    FirebaseAnalytics.instance
        .logScreenView(screenName: 'General setings screen');
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final theme = AdaptiveTheme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: SectionTitle('app_bar_settings'.tr()),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            ListTile(
              leading: const Icon(Icons.notifications_none_rounded),
              title: Text('Notifications'.tr()),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/$NOTIFICATION_SETTINGS'),
            ),
            const Divider(height: 1, indent: 56, endIndent: 16),
            ValueListenableBuilder<AdaptiveThemeMode>(
              valueListenable: theme.modeChangeNotifier,
              builder: (context, mode, _) => ListTile(
                leading: const Icon(Icons.brightness_6_outlined),
                title: Text('theme_title'.tr()),
                subtitle: Text('theme_${mode.name}'.tr()),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final result = await showModalBottomSheet<AdaptiveThemeMode>(
                    context: context,
                    showDragHandle: true,
                    builder: (context) => SafeArea(
                      top: false,
                      child: ListView(shrinkWrap: true, children: [
                        Text('theme_title'.tr(),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium),
                        for (final option in const [
                          AdaptiveThemeMode.system,
                          AdaptiveThemeMode.light,
                          AdaptiveThemeMode.dark
                        ])
                          ListTile(
                            title: Text('theme_${option.name}'.tr()),
                            selected: mode == option,
                            trailing: mode == option
                                ? const Icon(Icons.check_rounded)
                                : null,
                            onTap: () => Navigator.pop(context, option),
                          ),
                      ]),
                    ),
                  );
                  if (result != null && context.mounted)
                    theme.setThemeMode(result);
                },
              ),
            ),
            const Divider(height: 1, indent: 56, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text('App language'.tr()),
              subtitle: Row(children: [
                _flag(language),
                const SizedBox(width: 8),
                Expanded(child: Text(language.tr())),
              ]),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  showLanguageFilter(context, _LanguageList(current: language)),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _flag(String code) => CountryFlag.fromCountryCode(
      switch (code) { 'uk' => 'ua', 'en' => 'us', _ => code },
      theme: const ImageTheme(width: 20, height: 15),
    );

class _LanguageList extends StatelessWidget {
  const _LanguageList({required this.current});
  final String current;

  Future<void> _select(BuildContext context, String language) async {
    await context.setLocale(Locale(language));
    getIt<LocalCache>().saveString(StorageKeys.locale, language);
    // Update FCM language topic subscriptions
    await getIt<PushNotificationService>().updateLanguageSubscription(language);
    FirebaseAnalytics.instance
        .logEvent(name: 'change language', parameters: {'language': language});
    if (context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        Text('App language'.tr(),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        for (final code in languagesCodes.keys)
          ListTile(
            selected: current == code,
            leading: _flag(code),
            title: Text(code.tr()),
            trailing: current == code ? const Icon(Icons.check_rounded) : null,
            onTap: () => _select(context, code),
          ),
      ],
    );
  }
}
