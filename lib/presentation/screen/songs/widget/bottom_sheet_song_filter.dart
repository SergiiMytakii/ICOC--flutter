import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:icoc/core/helpers/language_display_helper.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/presentation/bloc/songs_bloc/songs_bloc.dart';
import 'package:icoc/core/notifications/push_notification_service.dart';

class BottomSheetSongsFilter extends StatefulWidget {
  const BottomSheetSongsFilter({super.key});

  @override
  State<BottomSheetSongsFilter> createState() => _BottomSheetSongsFilterState();
}

class _BottomSheetSongsFilterState extends State<BottomSheetSongsFilter> {
  bool orderByTitle = true;
  Map<String, dynamic> allLanguages = {};
  String primaryLang = '';

  final songsUserLanguagesHandler = getIt<SongsUserLanguagesHandler>();
  @override
  void initState() {
    allLanguages = songsUserLanguagesHandler.languages;
    primaryLang = songsUserLanguagesHandler.primaryLang;
    orderByTitle =
        getIt<LocalCache>().getBool(StorageKeys.orderByTitle) ?? true;

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height / 1.4 -
            20 -
            MediaQuery.viewPaddingOf(context).bottom,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Center(
                child: Text(
                  'Sort by'.tr(),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
            Row(
              children: [
                _sortButton('By number'.tr(), byTitle: false),
                const SizedBox(width: 8),
                _sortButton('By title'.tr(), byTitle: true),
              ],
            ),
            const Divider(height: 32),
            DefaultTextStyle(
              style: theme.textTheme.labelMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              child: Row(children: [
                const SizedBox(width: 48),
                Expanded(child: Text('Language'.tr())),
                Expanded(child: Text('Primary'.tr(), textAlign: TextAlign.end)),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                  itemCount: allLanguages.length,
                  itemBuilder: (context, index) {
                    final lang = allLanguages.keys.toList()[index];
                    final isActive = allLanguages.values.toList()[index];
                    final isPrimary = primaryLang == lang;
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      secondary: isActive ? _primaryLangSwitch(lang) : null,
                      title: Text(
                        LanguageDisplayHelper.translatedDisplayName(lang),
                        style: theme.textTheme.bodyLarge,
                      ),
                      value: isActive,
                      key: ValueKey('$index'),
                      onChanged: (val) {
                        allLanguages[lang] = val ?? false;
                        if (val! && songsUserLanguagesHandler.isOneActiveLang) {
                          primaryLang = lang;
                        }
                        if (!val && isPrimary) {
                          primaryLang = songsUserLanguagesHandler.primaryLang;
                        }

                        _saveAndRefresh();
                      },
                    );
                  }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _primaryLangSwitch(String label) {
    return Switch.adaptive(
        activeTrackColor: Theme.of(context).colorScheme.primary,
        value: primaryLang == label,
        onChanged: (val) {
          setState(() {
            if (val) {
              primaryLang = label;
            } else {
              primaryLang = songsUserLanguagesHandler.primaryLang;
            }
            _saveAndRefresh();
          });
        });
  }

  Future<void> _saveAndRefresh() async {
    await songsUserLanguagesHandler.saveAllLanguages(allLanguages);
    await songsUserLanguagesHandler.updatePrimaryLanguage(primaryLang);
    unawaited(getIt<PushNotificationService>()
        .syncTopicLangSubscriptionsFor('songbook', allLanguages));
    getIt<SongsBloc>().add(const SongsEvent.songsRequested());
    setState(() {});
  }

  Widget _sortButton(String title, {required bool byTitle}) {
    final colors = Theme.of(context).colorScheme;
    final active = byTitle == orderByTitle;
    return Expanded(
      child: Semantics(
        selected: active,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            foregroundColor: active ? colors.onPrimary : colors.onSurface,
            backgroundColor: active ? colors.primary : colors.surfaceContainer,
            side: BorderSide(color: active ? colors.primary : colors.outline),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            setState(() => orderByTitle = !orderByTitle);
            _orderSongs(orderByTitle);
          },
          child: Text(title, textAlign: TextAlign.center),
        ),
      ),
    );
  }

  void _orderSongs(bool orderByTitle) async {
    await getIt<LocalCache>().saveBool(StorageKeys.orderByTitle, orderByTitle);
    getIt<SongsBloc>().add(const SongsEvent.songsRequested());
  }
}
