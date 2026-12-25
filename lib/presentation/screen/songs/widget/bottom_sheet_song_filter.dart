import 'dart:async';
import 'package:icoc/presentation/widget/language_filter_sheet.dart';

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
    allLanguages = Map.of(songsUserLanguagesHandler.languages);
    primaryLang = songsUserLanguagesHandler.primaryLang;
    orderByTitle =
        getIt<LocalCache>().getBool(StorageKeys.orderByTitle) ?? true;

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active =
        allLanguages.keys.where((code) => allLanguages[code] == true).toList();
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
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
        const Divider(height: 24),
        Text('primary_hint'.tr(), style: theme.textTheme.bodySmall),
        const LanguageNotificationHint(),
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
        RadioGroup<String>(
          groupValue: primaryLang,
          onChanged: (lang) {
            if (lang == null) return;
            setState(() => primaryLang = lang);
            _saveAndRefresh();
          },
          child: Column(children: [
            for (final lang in allLanguages.keys)
              Row(children: [
                Expanded(
                    child: CheckboxListTile(
                  key: ValueKey(lang),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: active.contains(lang),
                  title: Text(LanguageDisplayHelper.translatedDisplayName(lang),
                      style: theme.textTheme.bodyLarge),
                  onChanged: active.length == 1 && active.contains(lang)
                      ? null
                      : (value) {
                          setState(() {
                            allLanguages = {
                              ...allLanguages,
                              lang: value == true
                            };
                            if (allLanguages[primaryLang] != true) {
                              primaryLang = allLanguages.keys.firstWhere(
                                  (code) => allLanguages[code] == true);
                            }
                          });
                          _saveAndRefresh();
                        },
                )),
                if (active.contains(lang))
                  Semantics(
                      label:
                          '${'Primary'.tr()} · ${LanguageDisplayHelper.translatedDisplayName(lang)}',
                      child: Radio<String>(value: lang)),
              ]),
          ]),
        ),
      ],
    );
  }

  Future<void> _saveAndRefresh() async {
    await songsUserLanguagesHandler.saveAllLanguages(allLanguages);
    await songsUserLanguagesHandler.updatePrimaryLanguage(primaryLang);
    unawaited(getIt<PushNotificationService>()
        .syncTopicLangSubscriptionsFor('songbook', allLanguages));
    getIt<SongsBloc>().add(const SongsEvent.songsRequested());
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
            setState(() => orderByTitle = byTitle);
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
