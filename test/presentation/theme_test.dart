import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/domain/model/notifications/notifications_model.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/screen/home/widget/notification_card.dart';
import 'package:icoc/presentation/widget/animated_filter_button.dart';
import 'package:icoc/presentation/widget/custom_button.dart';
import 'package:icoc/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_translations.dart';

class _FilterCache extends Fake implements LocalCache {
  final values = <String, bool>{};

  @override
  bool? getBool(String key) => values[key];

  @override
  void saveBool(String key, bool value) {
    values[key] = value;
  }
}

void main() {
  for (final (theme, background, accent, ink) in [
    (
      myLightTheme,
      const Color(0xFFF8F9FC),
      const Color(0xFF1765AD),
      Colors.white
    ),
    (
      myDarkTheme,
      const Color(0xFF0B1428),
      const Color(0xFF83C5FF),
      const Color(0xFF0B1428)
    ),
  ]) {
    testWidgets('Page and primary action in ${theme.brightness}',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: Scaffold(
          appBar: AppBar(title: const Text('Page')),
          body:
              CustomButton(onPressed: () => taps++, child: const Text('Save')),
        ),
      ));

      Material materialInside(Type type) => tester.widget<Material>(
            find
                .descendant(
                    of: find.byType(type), matching: find.byType(Material))
                .first,
          );
      expect(materialInside(Scaffold).color, background);
      expect(materialInside(AppBar).color, background);
      expect(materialInside(CustomButton).color, accent);
      expect(theme.colorScheme.secondary, accent);
      expect(DefaultTextStyle.of(tester.element(find.text('Save'))).style.color,
          ink);
      final press =
          await tester.startGesture(tester.getCenter(find.text('Save')));
      await tester.pump(const Duration(milliseconds: 150));
      expect(taps, 0);
      await press.up();
      expect(taps, 1);

      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: AlertDialog(actions: [
            FilledButton(onPressed: null, child: Text('Unavailable')),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
      expect(materialInside(AlertDialog).color,
          theme.colorScheme.surfaceContainer);
      expect(materialInside(FilledButton).color, isNot(accent));
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
          isFalse);
    });

    testWidgets('Plain notifications stay legible in ${theme.brightness}',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await EasyLocalization.ensureInitialized();
      String? tapped;
      await tester.pumpWidget(EasyLocalization(
          supportedLocales: const [Locale('ru')],
          startLocale: const Locale('ru'),
          path: 'assets/translations',
          assetLoader: TestTranslations(),
          child: Builder(
              builder: (context) => MaterialApp(
                    locale: context.locale,
                    supportedLocales: context.supportedLocales,
                    localizationsDelegates: context.localizationDelegates,
                    theme: theme,
                    home: Scaffold(
                      body: Column(children: [
                        for (final read in [true, false])
                          NotificationCard(
                            notification: NotificationsModel(
                              id: '$read',
                              isRead: read,
                              notifications: [
                                NotificationVersion(
                                  id: '1',
                                  lang: 'en',
                                  title: 'Update',
                                  text: read ? 'Read' : 'Unread',
                                ),
                              ],
                            ),
                            onMarkAsRead: (id) => tapped = id,
                          ),
                      ]),
                    ),
                  ))));
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<Icon>(find.byIcon(Icons.mark_email_unread_outlined))
              .semanticLabel,
          'Не прочитано');
      expect(
          tester.widget<Icon>(find.byIcon(Icons.drafts_outlined)).semanticLabel,
          'Прочитано');
      await tester.tap(find.text('Unread'));
      expect(tapped, 'false');
      final titles = tester.widgetList<Text>(find.text('Update')).toList();
      expect(titles, hasLength(2));
      for (final title in titles) {
        expect(title.style!.color, theme.colorScheme.onSurface);
      }
      expect(titles.last.style!.fontWeight!.index,
          greaterThan(titles.first.style!.fontWeight!.index));
      for (final body in ['Read', 'Unread']) {
        final ink = tester.widget<Text>(find.text(body)).style!.color!;
        final text = Color.alphaBlend(ink, background).computeLuminance();
        final page = background.computeLuminance();
        final ratio = (text + 0.05) / (page + 0.05);
        expect(ratio > 1 ? ratio : 1 / ratio, greaterThanOrEqualTo(4.5),
            reason: body);
      }
    });

    testWidgets('Filter hint and language in ${theme.brightness}',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await EasyLocalization.ensureInitialized();
      final cache = _FilterCache();
      getIt.registerSingleton<LocalCache>(cache);
      addTearDown(() => getIt.unregister<LocalCache>());
      var opens = 0;
      Future<void> openFilter({bool force = false}) async {
        await tester.pumpWidget(EasyLocalization(
          supportedLocales: const [Locale('ru')],
          startLocale: const Locale('ru'),
          path: 'assets/translations',
          assetLoader: TestTranslations(),
          child: Builder(
              builder: (context) => MaterialApp(
                    theme: theme,
                    locale: context.locale,
                    supportedLocales: context.supportedLocales,
                    localizationsDelegates: context.localizationDelegates,
                    home: Scaffold(
                      appBar: AppBar(actions: [
                        AnimatedFilterIconButton(
                          shouldAnimate: 'hint',
                          shouldAnimateForever: force,
                          primaryLanguage: 'ru',
                          onTap: () => opens++,
                        ),
                      ]),
                    ),
                  )),
        ));
        await tester.pump();
        await tester.pump();
      }

      Color? tint() =>
          tester.widget<Icon>(find.byIcon(Icons.filter_alt_outlined)).color;
      await openFilter();
      expect(
          find.byTooltip('Языки песен и приоритет их показа'), findsOneWidget);
      expect(tint(), accent);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tint(), isNot(accent));
      expect(tester.widget<Text>(find.text('ru')).style?.color, tint());
      await tester.tap(find.text('ru'));
      await tester.pumpAndSettle();
      expect(opens, 1);
      expect(cache.getBool('hint'), isFalse);
      expect(tint(), accent);
      await tester.pumpWidget(const SizedBox.shrink());
      await openFilter();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tint(), accent);
      await tester.pumpWidget(const SizedBox.shrink());
      await openFilter(force: true);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tint(), isNot(accent));
    });
  }
}
